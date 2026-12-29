#!/usr/bin/env python3
"""ASHLYNN NSIS / M-311 dual-lane ASIC controller.

Runs POOL and SOLO concurrently on two independent Stratum ASICs.
The ASICs do the SHA-256d work. This controller does not CPU-scan nonces,
invent a Newton Rotor recurrence, or claim M-311 improves hash probability.

Read-only by default. With --apply, device 1 is assigned to POOL and device 2
to SOLO using AxeOS pool slot 0. Both devices must be confirmed Gamma/BM1370.
Set the ASHLYNN_* environment variables described by --help.
"""
from __future__ import annotations

import argparse
import base64
import concurrent.futures
import ipaddress
import json
import os
import socket
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone

APP = "Ashlynn-M311-DualLane/1.0"
TIMEOUT = 4.0


def local_network() -> ipaddress.IPv4Network:
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("192.0.2.1", 80))
        ip = s.getsockname()[0]
    finally:
        s.close()
    return ipaddress.ip_network(ip + "/24", strict=False)


def http_json(ip: str, path: str, method: str = "GET",
              payload: dict | None = None, password: str | None = None):
    data = None if payload is None else json.dumps(payload).encode()
    req = urllib.request.Request("http://" + ip + path, data=data, method=method)
    req.add_header("Accept", "application/json")
    req.add_header("User-Agent", APP)
    if data is not None:
        req.add_header("Content-Type", "application/json")
    if password:
        token = base64.b64encode((":" + password).encode()).decode()
        req.add_header("Authorization", "Basic " + token)
    with urllib.request.urlopen(req, timeout=TIMEOUT) as response:
        raw = response.read()
        return json.loads(raw) if raw else {}


def probe(ip: str, password: str | None):
    try:
        asic = http_json(ip, "/api/system/asic", password=password)
        info = http_json(ip, "/api/system/info", password=password)
        if str(asic.get("ASICModel", "")).upper() != "BM1370":
            return None
        if "gamma" not in str(asic.get("deviceModel", "")).lower():
            return None
        return {"ip": ip, "asic": asic, "info": info}
    except Exception:
        return None


def discover(network: ipaddress.IPv4Network, password: str | None):
    if network.num_addresses > 1024:
        raise ValueError("Refusing to scan more than 1024 LAN addresses.")
    with concurrent.futures.ThreadPoolExecutor(max_workers=64) as pool:
        found = [x for x in pool.map(
            lambda ip: probe(str(ip), password), network.hosts()) if x]
    found.sort(key=lambda x: ipaddress.ip_address(x["ip"]))
    return found


def env_required(name: str) -> str:
    value = os.getenv(name, "").strip()
    if not value:
        raise SystemExit("Missing environment variable " + name)
    return value


def pool_config(host: str, port: int, username: str, password: str):
    if not 1 <= port <= 65535:
        raise ValueError("Stratum port must be 1..65535")
    if not host or host in ("127.0.0.1", "localhost", "::1"):
        raise ValueError("ASIC needs the Stratum server's LAN/reachable host, not loopback")
    if not username:
        raise ValueError("Stratum worker/user must not be empty")
    return {
        "stratumProtocol": "SV1",
        "stratumURL": host,
        "stratumPort": port,
        "stratumUser": username,
        "stratumPassword": password,
        "stratumSuggestedDifficulty": 0,
        "stratumExtranonceSubscribe": True,
        "stratumTLS": 0,
        "stratumDecodeCoinbase": True,
    }


def configure(device, lane, cfg, password):
    ip = device["ip"]
    http_json(ip, "/api/system/pools/0", method="PUT",
              payload=cfg, password=password)
    verify = http_json(ip, "/api/system/info", password=password)
    if (verify.get("stratumURL") != cfg["stratumURL"]
            or int(verify.get("stratumPort", -1)) != cfg["stratumPort"]
            or verify.get("stratumUser") != cfg["stratumUser"]):
        raise RuntimeError(lane + " pool configuration read-back mismatch on " + ip)
    return verify


def metric(info, *keys):
    for key in keys:
        if key in info and info[key] is not None:
            return info[key]
    return None


def lane_snapshot(lane, device, password):
    info = http_json(device["ip"], "/api/system/info", password=password)
    return {
        "lane": lane,
        "device_ip": device["ip"],
        "device_model": device["asic"].get("deviceModel"),
        "asic": device["asic"].get("ASICModel"),
        "stratum_host": metric(info, "stratumURL"),
        "stratum_port": metric(info, "stratumPort"),
        "worker": metric(info, "stratumUser"),
        "hashrate": metric(info, "hashRate"),
        "hashrate_1m": metric(info, "hashRate_1m"),
        "hashrate_10m": metric(info, "hashRate_10m"),
        "hashrate_1h": metric(info, "hashRate_1h"),
        "shares_accepted": metric(info, "sharesAccepted"),
        "shares_rejected": metric(info, "sharesRejected"),
        "best_share_difficulty": metric(info, "bestDiff", "bestSessionDiff"),
        "temperature_c": metric(info, "temp"),
        "vr_temperature_c": metric(info, "vrTemp"),
        "power_w": metric(info, "power"),
        "voltage": metric(info, "voltage"),
        "current": metric(info, "current"),
        "fan_rpm": metric(info, "fanrpm"),
        "block_height": metric(info, "blockHeight"),
        "network_difficulty": metric(info, "networkDifficulty"),
    }


def main():
    p = argparse.ArgumentParser(description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--network", help="LAN CIDR; default is detected local IPv4 /24")
    p.add_argument("--interval", type=float, default=10.0,
                   help="shared telemetry sampling interval in seconds (default 10)")
    p.add_argument("--apply", action="store_true",
                   help="explicitly configure device 1=POOL and device 2=SOLO")
    p.add_argument("--once", action="store_true", help="emit one telemetry sample and exit")
    p.add_argument("--self-test", action="store_true", help="offline protocol/configuration checks; no network access")
    p.add_argument("--password-env", default="BITAXE_PASSWORD",
                   help="environment variable for AxeOS HTTP Basic password")
    p.add_argument("--show-help-env", action="store_true",
                   help="print required environment variable names")
    args = p.parse_args()
    if args.show_help_env:
        print("POOL: ASHLYNN_POOL_HOST, ASHLYNN_POOL_PORT, ASHLYNN_POOL_USER, ASHLYNN_POOL_PASSWORD")
        print("SOLO: ASHLYNN_SOLO_HOST, ASHLYNN_SOLO_PORT, ASHLYNN_SOLO_USER, ASHLYNN_SOLO_PASSWORD")
        print("Optional AxeOS password: " + args.password_env)
        return 0
    if args.self_test:
        pool_test = pool_config("pool.example", 3333, "pool.worker", "x")
        solo_test = pool_config("solo.example", 3333, "solo.worker", "x")
        assert pool_test["stratumProtocol"] == solo_test["stratumProtocol"] == "SV1"
        assert pool_test["stratumUser"] != solo_test["stratumUser"]
        assert pool_test["stratumURL"] != solo_test["stratumURL"]
        print("PASS: separate POOL/SOLO lane configuration; shared Stratum V1 schema; no network or mining performed.")
        return 0
    if args.interval < 2:
        p.error("--interval must be at least 2 seconds")
    password = os.getenv(args.password_env) or None
    network = ipaddress.ip_network(args.network, strict=False) if args.network else local_network()
    if network.version != 4:
        p.error("--network must be IPv4")
    print("ASHLYNN NSIS / M-311 — DUAL-LANE ASIC CONTROLLER", flush=True)
    print("Discovering Gamma/BM1370 devices on " + str(network), flush=True)
    devices = discover(network, password)
    if len(devices) < 2:
        raise SystemExit(
            "DUAL-LANE BLOCKED: found " + str(len(devices)) +
            " confirmed Gamma/BM1370 device(s); two independent ASICs are required "
            "for simultaneous POOL and SOLO hashing. No settings were changed."
        )
    pool_device, solo_device = devices[0], devices[1]
    print("POOL device: " + pool_device["ip"] + " | SOLO device: " + solo_device["ip"], flush=True)

    if args.apply:
        pool_cfg = pool_config(
            env_required("ASHLYNN_POOL_HOST"),
            int(env_required("ASHLYNN_POOL_PORT")),
            env_required("ASHLYNN_POOL_USER"),
            os.getenv("ASHLYNN_POOL_PASSWORD", "x"))
        solo_cfg = pool_config(
            env_required("ASHLYNN_SOLO_HOST"),
            int(env_required("ASHLYNN_SOLO_PORT")),
            env_required("ASHLYNN_SOLO_USER"),
            os.getenv("ASHLYNN_SOLO_PASSWORD", "x"))
        configure(pool_device, "POOL", pool_cfg, password)
        configure(solo_device, "SOLO", solo_cfg, password)
        print("Both pool-slot writes passed endpoint/worker read-back.", flush=True)
    else:
        print("READ-ONLY mode: no ASIC settings changed. Use --apply only after setting both lane endpoints.", flush=True)

    print("Telemetry uses identical fields and the same sampling instant for both lanes.", flush=True)
    while True:
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pollers:
            pool_future = pollers.submit(lane_snapshot, "POOL", pool_device, password)
            solo_future = pollers.submit(lane_snapshot, "SOLO", solo_device, password)
            pool_data = pool_future.result()
            solo_data = solo_future.result()
        stamp = datetime.now(timezone.utc).isoformat()
        def number(obj, key):
            try:
                return float(obj[key])
            except (TypeError, ValueError, KeyError):
                return None
        p_hash, s_hash = number(pool_data, "hashrate"), number(solo_data, "hashrate")
        p_acc, s_acc = number(pool_data, "shares_accepted"), number(solo_data, "shares_accepted")
        p_rej, s_rej = number(pool_data, "shares_rejected"), number(solo_data, "shares_rejected")
        report = {
            "timestamp_utc": stamp,
            "interval_seconds": args.interval,
            "pool": pool_data,
            "solo": solo_data,
            "combined": {
                "hashrate": p_hash + s_hash if p_hash is not None and s_hash is not None else None,
                "shares_accepted": p_acc + s_acc if p_acc is not None and s_acc is not None else None,
                "shares_rejected": p_rej + s_rej if p_rej is not None and s_rej is not None else None,
                "note": "Combined hashrate is the sum of two independent ASIC telemetry readings; shares remain lane-attributed."
            },
            "status": "telemetry_only_not_block_acceptance",
        }
        print(json.dumps(report, sort_keys=True), flush=True)
        if args.once:
            return 0
        time.sleep(args.interval)


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except KeyboardInterrupt:
        print("\nStopped; no further device changes.", flush=True)
        raise SystemExit(130)
