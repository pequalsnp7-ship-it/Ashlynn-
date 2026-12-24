#!/usr/bin/env python3
"""Ashlynn NSIS ASIC bridge: configure and inspect Bitaxe ESP-Miner over AxeOS.

This does NOT implement Stratum or SHA-256 mining. Run CKPool in local solo mode
against Bitcoin Core, then point Bitaxe/Antminer devices at CKPool's Stratum port.
"""
import argparse
import base64
import json
import urllib.error
import urllib.request


def request(url, method="GET", payload=None, password=None):
    data = None if payload is None else json.dumps(payload).encode()
    req = urllib.request.Request(url, data=data, method=method)
    if payload is not None:
        req.add_header("Content-Type", "application/json")
    if password:
        token = base64.b64encode((":" + password).encode()).decode()
        req.add_header("Authorization", "Basic " + token)
    try:
        with urllib.request.urlopen(req, timeout=15) as response:
            raw = response.read()
            return json.loads(raw) if raw else {"ok": True}
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode(errors="replace")
        raise RuntimeError(f"AxeOS HTTP {exc.code}: {detail}") from exc


def main():
    p = argparse.ArgumentParser(description="Configure/read Bitaxe AxeOS for a local solo CKPool")
    p.add_argument("--device", required=True, help="Bitaxe IP or hostname, e.g. bitaxe.local")
    p.add_argument("--password", help="AxeOS admin password, if configured")\n    p.add_argument("--password-env", default="BITAXE_PASSWORD", help="environment variable holding AxeOS password")
    p.add_argument("--pool-host", help="CKPool LAN IP/hostname; required with --apply")
    p.add_argument("--pool-port", type=int, default=3333)
    p.add_argument("--btc-address", help="Bitcoin payout address; required with --apply")
    p.add_argument("--worker", default="ashlynn-01", help="worker suffix")
    p.add_argument("--slot", type=int, default=0, choices=range(0, 8))
    p.add_argument("--apply", action="store_true", help="actually change the Bitaxe pool; default is read-only")
    args = p.parse_args()

    base = "http://" + args.device.strip().rstrip("/")
    info = request(base + "/api/system/info", password=args.password)
    asic = request(base + "/api/system/asic", password=args.password)
    print("DEVICE:")
    print(json.dumps(info, indent=2, sort_keys=True))
    print("ASIC:")
    print(json.dumps(asic, indent=2, sort_keys=True))
    model = str(asic.get("ASICModel", "")).upper()
    device_model = str(asic.get("deviceModel", "")).lower()
    if model != "BM1370" or "gamma" not in device_model:
        raise SystemExit(
            f"Refusing Gamma-specific setup: detected ASICModel={model!r}, "
            f"deviceModel={asic.get('deviceModel')!r}; expected Gamma / BM1370."
        )
    telemetry = {k: info.get(k) for k in (
        "version", "axeOSVersion", "boardVersion", "ASICModel", "hashRate",
        "hashRate_1m", "hashRate_10m", "hashRate_1h", "sharesAccepted",
        "sharesRejected", "bestDiff", "bestSessionDiff", "temp", "temp2",
        "vrTemp", "power", "voltage", "current", "fanrpm", "fanspeed",
        "wifiStatus", "wifiRSSI", "stratumURL", "stratumPort", "stratumUser",
        "isUsingFallbackStratum", "blockHeight", "networkDifficulty"
    )}
    print("GAMMA TELEMETRY:")
    print(json.dumps(telemetry, indent=2, sort_keys=True))
    if not args.apply:
        print("\nRead-only inspection only. Re-run with --apply to change the pool.")
        return
    if not args.btc_address:
        p.error("--btc-address is required with --apply")
    if not (1 <= args.pool_port <= 65535):
        p.error("--pool-port must be 1..65535")
    user = args.btc_address + (("." + args.worker) if args.worker else "")
    config = {
        "stratumProtocol": "SV1",
        "stratumURL": args.pool_host,
        "stratumPort": args.pool_port,
        "stratumUser": user,
        "stratumPassword": "x",
        "stratumSuggestedDifficulty": 0,
        "stratumExtranonceSubscribe": True,
        "stratumTLS": 0,
        "stratumDecodeCoinbase": True
    }
    endpoint = f"{base}/api/system/pools/{args.slot}"
    result = request(endpoint, method="PUT", payload=config, password=args.password)
    print("\nPOOL CONFIGURATION RESPONSE:")
    print(json.dumps(result, indent=2, sort_keys=True))
    print("\nRead back device state:")
    after = request(base + "/api/system/info", password=args.password)
    check = {k: after.get(k) for k in (
        "ASICModel", "stratumURL", "stratumPort", "stratumUser",
        "sharesAccepted", "sharesRejected", "hashRate", "temp", "power"
    )}
    print(json.dumps(check, indent=2, sort_keys=True))
    if after.get("stratumURL") != args.pool_host or int(after.get("stratumPort", -1)) != args.pool_port:
        raise SystemExit("Pool read-back does not match requested CKPool endpoint.")
    print("Pool endpoint read-back matches. Confirm accepted shares in CKPool before declaring mining operational.")


if __name__ == "__main__":
    main()
