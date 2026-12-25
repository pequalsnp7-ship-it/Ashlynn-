#!/usr/bin/env python3
"""
ASHLYNN NSIS / M-311 — OCEAN pooled-mining configurator for Bitaxe Gamma.

This is deliberately separate from ASHLYNN_NSIS_M311_SOLO_BITCOIN.py:
  * SOLO uses Bitcoin Core GBT, constructs a block, checks SHA-256d and submits it.
  * OCEAN sends ASIC work to OCEAN's hosted Stratum service. OCEAN supplies
    templates and accounts for accepted shares under its pool reward system.

Default mode is read-only. --apply is required to write AxeOS pool settings.
This script does not change frequency, voltage, firmware, Wi-Fi or firewall.
Python 3.9+, standard library only.
"""
from __future__ import annotations

import argparse
import base64
import json
import os
import re
import urllib.error
import urllib.request

OCEAN_HOST = "mine.ocean.xyz"
OCEAN_PORT = 3334
OCEAN_PASSWORD = "x"


def b58decode(text: str) -> bytes:
    alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
    number = 0
    for char in text:
        if char not in alphabet:
            raise ValueError("invalid Base58 character")
        number = number * 58 + alphabet.index(char)
    raw = number.to_bytes((number.bit_length() + 7) // 8, "big") if number else b""
    return b"\x00" * (len(text) - len(text.lstrip("1"))) + raw


def valid_base58_address(address: str) -> bool:
    try:
        raw = b58decode(address)
        if len(raw) != 25:
            return False
        payload, checksum = raw[:-4], raw[-4:]
        return __import__("hashlib").sha256(
            __import__("hashlib").sha256(payload).digest()
        ).digest()[:4] == checksum and payload[0] in (0, 5)
    except (ValueError, OverflowError):
        return False


def bech32_polymod(values: list[int]) -> int:
    generators = (0x3b6a57b2, 0x26508e6d, 0x1ea119fa, 0x3d4233dd, 0x2a1462b3)
    chk = 1
    for value in values:
        top = chk >> 25
        chk = ((chk & 0x1ffffff) << 5) ^ value
        for i, generator in enumerate(generators):
            if (top >> i) & 1:
                chk ^= generator
    return chk


def valid_bech32_address(address: str) -> bool:
    if not 8 <= len(address) <= 90 or (address.lower() != address and address.upper() != address):
        return False
    address = address.lower()
    pos = address.rfind("1")
    if pos < 1 or pos + 7 > len(address):
        return False
    hrp, data = address[:pos], address[pos + 1:]
    alphabet = "qpzry9x8gf2tvdw0s3jn54khce6mua7l"
    try:
        values = [alphabet.index(c) for c in data]
    except ValueError:
        return False
    if hrp != "bc" or len(values) < 7 or values[0] > 16:
        return False
    expanded = [ord(c) >> 5 for c in hrp] + [0] + [ord(c) & 31 for c in hrp]
    check = bech32_polymod(expanded + values)
    version = values[0]
    # Witness v0 uses Bech32; witness v1+ uses Bech32m.
    if (version == 0 and check != 1) or (version != 0 and check != 0x2bc830a3):
        return False
    program5 = values[1:-6]
    if not program5:
        return False
    # Convert 5-bit symbols to bytes, rejecting excess or non-zero padding.
    accumulator = bit_count = 0
    program = bytearray()
    for value in program5:
        accumulator = ((accumulator << 5) | value) & 0xFFF
        bit_count += 5
        if bit_count >= 8:
            bit_count -= 8
            program.append((accumulator >> bit_count) & 0xFF)
    if bit_count >= 5 or ((accumulator << (8 - bit_count)) & 0xFF):
        return False
    if version == 0:
        return len(program) in (20, 32)
    return 2 <= len(program) <= 40


def valid_mainnet_address(address: str) -> bool:
    return valid_base58_address(address) or valid_bech32_address(address)


def ocean_username(address: str, worker: str) -> str:
    if not valid_mainnet_address(address):
        raise ValueError("payout address failed Bitcoin mainnet Base58Check/Bech32 checksum validation")
    if not re.fullmatch(r"[A-Za-z0-9_-]{1,32}", worker):
        raise ValueError("worker must be 1–32 letters, digits, underscore or hyphen")
    return address + "." + worker


def request(url: str, method: str = "GET", payload: dict | None = None,
            password: str | None = None) -> dict:
    data = None if payload is None else json.dumps(payload).encode()
    req = urllib.request.Request(url, data=data, method=method)
    if payload is not None:
        req.add_header("Content-Type", "application/json")
    if password:
        token = base64.b64encode((":" + password).encode()).decode()
        req.add_header("Authorization", "Basic " + token)
    try:
        with urllib.request.urlopen(req, timeout=20) as response:
            raw = response.read()
            return json.loads(raw) if raw else {"ok": True}
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode(errors="replace")
        raise RuntimeError(f"AxeOS HTTP {exc.code}: {detail}") from exc
    except urllib.error.URLError as exc:
        raise RuntimeError(f"Could not reach AxeOS at {url}: {exc}") from exc



def boolean_header_space_report(device_hash_rate) -> dict:
    """Report the Bitcoin header's Boolean ambient space without inventing M-311 geometry."""
    report = {
        "encoding": "six typed Boolean fields: version/previous-hash/merkle-root/time/nBits/nonce",
        "boolean_coordinates_per_header": 640,
        "unconstrained_boolean_ambient_state_count": "2^640",
        "m311_admissible_manifold_cardinality": None,
        "manifold_cardinality_status": (
            "not derivable from the current Entry11 bridge: it defines controller/spacetime "
            "invariants but no finite admissible-header subset or cardinality"
        ),
        "device_hash_rate_reported_by_axeos": device_hash_rate,
        "boolean_coordinate_representation_rate": None,
        "rate_note": (
            "Representation rate only; 640 Boolean coordinates per serialized header. "
            "It is not an ASIC speedup, SHA operation count, or pool-accepted hash rate."
        ),
    }
    # Preserve AxeOS units exactly; do not assume GH/s versus H/s.
    try:
        rate = float(device_hash_rate)
        if rate >= 0:
            report["boolean_coordinate_representation_rate"] = rate * 640
    except (TypeError, ValueError):
        pass
    return report


def telemetry_snapshot(info: dict) -> dict:
    keys = (
        "hashRate", "hashRate_1m", "hashRate_10m", "hashRate_1h",
        "sharesAccepted", "sharesRejected", "bestDiff", "bestSessionDiff",
        "networkDifficulty", "temp", "temp2", "vrTemp", "power", "voltage",
        "current", "fanrpm", "fanspeed", "stratumURL", "stratumPort",
        "stratumUser",
    )
    snapshot = {key: info.get(key) for key in keys if key in info}
    snapshot["m311_boolean_space"] = boolean_header_space_report(info.get("hashRate"))
    return snapshot


OCEAN_API = "https://api.ocean.xyz/v1"
BTC_PRICE_API = "https://mempool.space/api/v1/prices"
SATOSHIS_PER_BTC = 100_000_000


def public_json(url: str) -> object:
    req = urllib.request.Request(url, headers={"User-Agent": "Ashlynn-NSIS-M311/1.0"})
    try:
        with urllib.request.urlopen(req, timeout=15) as response:
            return json.loads(response.read())
    except (urllib.error.URLError, urllib.error.HTTPError, json.JSONDecodeError) as exc:
        raise RuntimeError(f"Public API request failed for {url}: {exc}") from exc


def _sum_api_rows(payload: object) -> dict:
    """OCEAN may return one account object or a list of active worker snapshots."""
    rows = payload if isinstance(payload, list) else [payload]
    rows = [row for row in rows if isinstance(row, dict)]
    if not rows:
        raise RuntimeError("OCEAN statsnap returned no usable account/worker records")
    summed = {}
    additive = (
        "shares_60s", "shares_300s", "shares_in_tides",
        "estimated_earn_next_block", "estimated_total_earn_next_block",
        "estimated_payout_next_block", "unpaid",
    )
    for key in additive:
        values = [row.get(key) for row in rows if isinstance(row.get(key), (int, float))]
        if values:
            summed[key] = sum(values)
    summed["snap_ts"] = max(
        (row.get("snap_ts", 0) for row in rows if isinstance(row.get("snap_ts"), (int, float))),
        default=0,
    )
    summed["lastest_share_ts"] = max(
        (row.get("lastest_share_ts", 0) for row in rows
         if isinstance(row.get("lastest_share_ts"), (int, float))),
        default=0,
    )
    unpaid_values = [row.get("unpaid") for row in rows
                     if isinstance(row.get("unpaid"), (int, float))]
    if unpaid_values:
        summed["unpaid"] = unpaid_values[0] if len(rows) == 1 else max(unpaid_values)
    summed["worker_records"] = len(rows)
    summed["aggregation_note"] = (
        "single user snapshot" if len(rows) == 1 else
        "multiple rows: rolling share/hashrate windows summed; unpaid balance uses max "
        "to avoid double-counting potentially duplicated account totals"
    )
    return summed


def ocean_earnings_snapshot(address: str) -> dict:
    if not valid_mainnet_address(address):
        raise ValueError("monitor requires a valid Bitcoin mainnet payout address")
    from urllib.parse import quote
    account = quote(address, safe="")
    raw = public_json(f"{OCEAN_API}/statsnap/{account}")
    stats = _sum_api_rows(raw)
    price = public_json(BTC_PRICE_API)
    if not isinstance(price, dict) or not isinstance(price.get("USD"), (int, float)):
        raise RuntimeError("BTC/USD price API did not return a numeric USD quote")
    btc_usd = float(price["USD"])
    unpaid_sats = float(stats.get("unpaid", 0))
    next_block_sats = float(stats.get("estimated_earn_next_block",
                                      stats.get("estimated_total_earn_next_block", 0)))
    payout_if_next_block_sats = float(stats.get(
        "estimated_payout_next_block", unpaid_sats + next_block_sats
    ))
    sats_to_btc = lambda sats: sats / SATOSHIS_PER_BTC
    sats_to_usd = lambda sats: sats_to_btc(sats) * btc_usd
    return {
        "as_of_utc": __import__("datetime").datetime.now(
            __import__("datetime").timezone.utc
        ).isoformat(),
        "ocean_snapshot_unix": stats.get("snap_ts"),
        "payout_address": address,
        "active_worker_records": stats.get("worker_records", 0),
        "accepted_difficulty1_share_equivalents_last_60s": stats.get("shares_60s"),
        "accepted_difficulty1_share_equivalents_last_300s": stats.get("shares_300s"),
        "accepted_difficulty1_share_equivalents_in_tides_window": stats.get("shares_in_tides"),
        "pool_reported_hashrate_60s_hs": stats.get("hashrate_60s"),
        "pool_reported_hashrate_300s_hs": stats.get("hashrate_300s"),
        "last_accepted_share_unix": stats.get("lastest_share_ts"),
        "unpaid_accrued_sats": unpaid_sats,
        "unpaid_accrued_btc": sats_to_btc(unpaid_sats),
        "unpaid_accrued_usd_estimate": round(sats_to_usd(unpaid_sats), 8),
        "conditional_next_block_reward_sats": next_block_sats,
        "conditional_next_block_reward_usd_estimate": round(sats_to_usd(next_block_sats), 8),
        "conditional_payout_if_pool_finds_block_now_sats": payout_if_next_block_sats,
        "conditional_payout_if_pool_finds_block_now_usd_estimate": round(
            sats_to_usd(payout_if_next_block_sats), 8
        ),
        "btc_usd_spot_quote": btc_usd,
        "btc_usd_quote_source": BTC_PRICE_API,
        "m311_operating_model": {
            "problem_encoding": "typed Boolean Bitcoin-header state (640 coordinates)",
            "method": "manifold alignment/tuning concept; not brute-force search",
            "current_implementation_status": (
                "telemetry and state accounting only; no proved finite admissible-header "
                "subset or verified candidate-selection speedup is connected to this pool miner"
            ),
            "search_space_reduction_claimed": False,
            "consensus_sha256d_unchanged": True,
        },
        "accounting_note": (
            "Unpaid is OCEAN-reported accrued-but-unpaid satoshis. Shares are pool-accepted "
            "difficulty-1 equivalents in rolling windows, not a cumulative counter. "
            "Next-block reward is conditional, not guaranteed. USD values are estimates "
            "using the current BTC/USD quote; payout timing and market price can change."
        ),
    }




def append_earnings_ledger(snapshot: dict, ledger_path: str) -> dict:
    """Append an immutable JSONL snapshot and calculate balance change since prior poll."""
    import datetime
    import pathlib
    path = pathlib.Path(ledger_path).expanduser()
    path.parent.mkdir(parents=True, exist_ok=True)
    previous_unpaid = None
    if path.exists():
        try:
            with path.open("rb") as stream:
                stream.seek(0, 2)
                size = stream.tell()
                stream.seek(max(0, size - 8192))
                lines = stream.read().decode("utf-8", errors="replace").splitlines()
            for line in reversed(lines):
                try:
                    prior = json.loads(line)
                    value = prior.get("unpaid_accrued_sats")
                    if isinstance(value, (int, float)):
                        previous_unpaid = float(value)
                        break
                except (json.JSONDecodeError, AttributeError):
                    continue
        except OSError:
            previous_unpaid = None
    current_unpaid = float(snapshot.get("unpaid_accrued_sats", 0))
    delta = None if previous_unpaid is None else current_unpaid - previous_unpaid
    record = dict(snapshot)
    record["ledger_recorded_utc"] = datetime.datetime.now(
        datetime.timezone.utc
    ).isoformat()
    record["unpaid_balance_change_since_previous_snapshot_sats"] = delta
    record["unpaid_balance_change_note"] = (
        "negative change can indicate payout, correction, or pool accounting adjustment"
        if delta is not None and delta < 0 else
        "first snapshot; no prior balance for comparison" if delta is None else
        "change in unpaid balance; not a separately confirmed payout"
    )
    with path.open("a", encoding="utf-8") as stream:
        stream.write(json.dumps(record, sort_keys=True) + "\n")
    return record


def monitor_ocean_earnings(address: str, interval: int, ledger_path: str) -> None:
    if interval < 10:
        raise ValueError("monitor interval must be at least 10 seconds")
    print("OCEAN live earnings monitor — Ctrl+C to stop.", flush=True)
    print("Pool-accepted share accounting only; local hashrate is not earnings.", flush=True)
    while True:
        try:
            snapshot = ocean_earnings_snapshot(address)
            record = append_earnings_ledger(snapshot, ledger_path)
            print(json.dumps(record, indent=2, sort_keys=True), flush=True)
        except Exception as exc:
            print(json.dumps({
                "monitor_error": str(exc),
                "note": "No earnings are inferred while the pool or price API is unavailable."
            }), flush=True)
        __import__("time").sleep(interval)

def main() -> int:
    parser = argparse.ArgumentParser(
        description="Configure/inspect a Bitaxe Gamma for OCEAN pooled Bitcoin mining"
    )
    parser.add_argument("--device", help="Bitaxe Gamma IP or hostname (not needed for --self-test)")
    parser.add_argument("--password", help="AxeOS admin password")
    parser.add_argument("--password-env", default="BITAXE_PASSWORD",
                        help="environment variable holding AxeOS password")
    parser.add_argument("--btc-address", help="your own Bitcoin mainnet payout address")
    parser.add_argument("--worker", default="ashlynn-gamma-01")
    parser.add_argument("--slot", type=int, default=0, choices=range(8))
    parser.add_argument("--apply", action="store_true",
                        help="write OCEAN to the selected AxeOS pool slot")
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--monitor", action="store_true",
                        help="poll OCEAN accepted-share earnings and convert satoshis to USD")
    parser.add_argument("--monitor-interval", type=int, default=30,
                        help="seconds between OCEAN earnings snapshots (minimum 10)")
    parser.add_argument("--ledger", default="ashlynn_ocean_earnings.jsonl",
                        help="append-only local JSONL earnings ledger")
    args = parser.parse_args()

    if args.self_test:
        assert OCEAN_HOST == "mine.ocean.xyz" and OCEAN_PORT == 3334
        assert valid_mainnet_address("1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNa")
        assert not valid_mainnet_address("not-a-bitcoin-address")
        boolean_report = boolean_header_space_report(2.5)
        assert boolean_report["boolean_coordinates_per_header"] == 640
        assert boolean_report["unconstrained_boolean_ambient_state_count"] == "2^640"
        assert boolean_report["boolean_coordinate_representation_rate"] == 1600.0
        assert boolean_report["m311_admissible_manifold_cardinality"] is None
        assert SATOSHIS_PER_BTC == 100_000_000
        try:
            ocean_username("not-a-bitcoin-address", "test")
        except ValueError:
            pass
        else:
            raise AssertionError("invalid payout address was accepted")
        print("PASS: OCEAN endpoint constants and payout-address rejection")
        if not args.device:
            return 0

    if args.monitor:
        if not args.btc_address:
            parser.error("--monitor requires --btc-address")
        monitor_ocean_earnings(args.btc_address.strip(), args.monitor_interval, args.ledger)
        return 0

    if not args.device:
        parser.error("--device is required unless --self-test or --monitor is used")
    if not args.password:
        args.password = os.environ.get(args.password_env)

    base = "http://" + args.device.strip().rstrip("/")
    info = request(base + "/api/system/info", password=args.password)
    asic = request(base + "/api/system/asic", password=args.password)

    model = str(asic.get("ASICModel", "")).upper()
    device_model = str(asic.get("deviceModel", "")).lower()
    if model != "BM1370" or "gamma" not in device_model:
        raise SystemExit(
            f"Refusing Gamma setup: ASICModel={model!r}, "
            f"deviceModel={asic.get('deviceModel')!r}; expected Gamma/BM1370."
        )

    print("BITAXE GAMMA:")
    print(json.dumps({
        "deviceModel": asic.get("deviceModel"),
        "ASICModel": asic.get("ASICModel"),
        "axeOSVersion": info.get("axeOSVersion"),
        **telemetry_snapshot(info),
    }, indent=2, sort_keys=True))

    if not args.apply:
        print("\nREAD-ONLY: no settings changed.")
        print(f"OCEAN host: {OCEAN_HOST}")
        print(f"OCEAN port: {OCEAN_PORT}")
        print("Use --apply with --btc-address to configure the selected pool slot.")
        return 0

    if not args.btc_address:
        parser.error("--apply requires --btc-address (a Bitcoin mainnet address you control)")
    username = ocean_username(args.btc_address.strip(), args.worker)
    config = {
        "stratumProtocol": "SV1",
        "stratumURL": OCEAN_HOST,
        "stratumPort": OCEAN_PORT,
        "stratumUser": username,
        "stratumPassword": OCEAN_PASSWORD,
        "stratumSuggestedDifficulty": 0,
        "stratumExtranonceSubscribe": True,
        "stratumTLS": 0,
        "stratumDecodeCoinbase": True,
    }
    endpoint = f"{base}/api/system/pools/{args.slot}"
    result = request(endpoint, method="PUT", payload=config, password=args.password)
    print("\nOCEAN CONFIGURATION RESPONSE:")
    print(json.dumps(result, indent=2, sort_keys=True))

    after = request(base + "/api/system/info", password=args.password)
    actual = {
        "stratumURL": after.get("stratumURL"),
        "stratumPort": after.get("stratumPort"),
        "stratumUser": after.get("stratumUser"),
        "sharesAccepted": after.get("sharesAccepted"),
        "sharesRejected": after.get("sharesRejected"),
        "hashRate": after.get("hashRate"),
    }
    print("\nREAD-BACK:")
    print(json.dumps(actual, indent=2, sort_keys=True))
    if actual["stratumURL"] != OCEAN_HOST or int(actual["stratumPort"] or -1) != OCEAN_PORT:
        raise SystemExit("AxeOS read-back does not match OCEAN host/port.")
    if actual["stratumUser"] and actual["stratumUser"] != username:
        raise SystemExit("AxeOS read-back username differs from requested payout identity.")
    print("\nPool settings read back. Restart the miner if AxeOS has not done so.")
    print("Then verify CONNECTED status and accepted shares in AxeOS and OCEAN stats.")
    print("A configured pool is not proof that shares were accepted or paid.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
