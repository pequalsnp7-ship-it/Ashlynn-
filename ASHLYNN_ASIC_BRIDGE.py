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
    p.add_argument("--password", help="AxeOS admin password, if configured")
    p.add_argument("--pool-host", required=True, help="CKPool LAN IP/hostname; this must be the CKPool machine, not 127.0.0.1 on the miner")
    p.add_argument("--pool-port", type=int, default=3333)
    p.add_argument("--btc-address", help="Bitcoin payout address; required with --apply")
    p.add_argument("--worker", default="ashlynn-01", help="worker suffix")
    p.add_argument("--slot", type=int, default=0, choices=(0, 1, 2))
    p.add_argument("--apply", action="store_true", help="actually change the Bitaxe pool; default is read-only")
    args = p.parse_args()

    base = "http://" + args.device.strip().rstrip("/")
    info = request(base + "/api/system/info", password=args.password)
    print("DEVICE:")
    print(json.dumps(info, indent=2, sort_keys=True))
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
    print(json.dumps(request(base + "/api/system/info", password=args.password), indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
