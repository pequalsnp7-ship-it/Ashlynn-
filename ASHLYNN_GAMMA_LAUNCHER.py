#!/usr/bin/env python3
"""One-command, read-only-first Bitaxe Gamma discovery and telemetry launcher.

Pool changes require explicit --apply, --pool-host, and --btc-address.
This script never installs software, changes firewall rules, starts Core/CKPool,
flashes firmware, or alters ASIC frequency/voltage.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
DISCOVERY = HERE / "ASHLYNN_DISCOVER_BITAXE_GAMMA.py"
BRIDGE = HERE / "ASHLYNN_ASIC_BRIDGE.py"
REFERENCE_MINER = HERE / "ASHLYNN_NSIS_M311_SOLO_BITCOIN.py"


def run(command: list[str], timeout: int = 180) -> subprocess.CompletedProcess[str]:
    print("\n>>> " + " ".join(command), flush=True)
    return subprocess.run(command, cwd=str(HERE), text=True,
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          timeout=timeout, check=False)


def extract_devices(output: str) -> list[dict]:
    pos = output.find("Found ")
    if pos < 0:
        return []
    start = output.find("[", pos)
    if start < 0:
        return []
    try:
        value, _ = json.JSONDecoder().raw_decode(output[start:])
        return value if isinstance(value, list) else []
    except json.JSONDecodeError:
        return []


def main() -> int:
    p = argparse.ArgumentParser(description="Ashlynn Bitaxe Gamma launcher")
    p.add_argument("--network", help="IPv4 CIDR; default assumes local /24")
    p.add_argument("--timeout", type=float, default=0.6)
    p.add_argument("--workers", type=int, default=64)
    p.add_argument("--pool-host", help="CKPool machine LAN IP/hostname")
    p.add_argument("--pool-port", type=int, default=3333)
    p.add_argument("--btc-address", help="solo payout address")
    p.add_argument("--worker", default="ashlynn-gamma-01")
    p.add_argument("--slot", type=int, default=0, choices=range(8))
    p.add_argument("--password-env", default="BITAXE_PASSWORD")
    p.add_argument("--apply", action="store_true", help="explicitly configure the pool")
    args = p.parse_args()

    if sys.version_info < (3, 9):
        p.error("Python 3.9 or newer is required.")
    for path in (DISCOVERY, BRIDGE, REFERENCE_MINER):
        if not path.is_file():
            p.error(f"Required companion file missing: {path.name}")
    if args.apply and not (args.pool_host and args.btc_address):
        p.error("--apply requires --pool-host and --btc-address.")
    if args.apply and args.pool_host in ("127.0.0.1", "localhost", "::1"):
        p.error("--pool-host must be the CKPool machine LAN address, not loopback.")
    if not 1 <= args.pool_port <= 65535:
        p.error("--pool-port must be 1..65535.")

    mode = "POOL CONFIGURATION" if args.apply else "READ-ONLY DISCOVERY + TELEMETRY"
    print(f"ASHLYNN NSIS — BITAXE GAMMA LAUNCHER ({mode})")
    print("No firmware, frequency, voltage, or firewall changes.")
    selftest = run([sys.executable, str(REFERENCE_MINER), "--self-test"], timeout=60)
    print(selftest.stdout)
    if selftest.returncode:
        print("Reference SHA-256d/Boolean codec self-test failed; refusing hardware setup.")
        return selftest.returncode
    print("Reference SHA-256d and chunked Boolean codec self-test passed.")
    command = [sys.executable, str(DISCOVERY), "--timeout", str(args.timeout),
               "--workers", str(args.workers)]
    if args.network:
        command += ["--network", args.network]
    discovery = run(command, timeout=240)
    print(discovery.stdout)
    if discovery.returncode:
        print("No confirmed Gamma/BM1370 found; no settings changed.")
        return discovery.returncode

    devices = extract_devices(discovery.stdout)
    if not devices:
        print("Could not parse discovery output; refusing to configure.")
        return 2

    failures = 0
    for device in devices:
        ip = device.get("ip")
        if not ip:
            failures += 1
            continue
        bridge_cmd = [sys.executable, str(BRIDGE), "--device", str(ip),
                      "--password-env", args.password_env]
        if args.apply:
            bridge_cmd += ["--pool-host", args.pool_host,
                           "--pool-port", str(args.pool_port),
                           "--btc-address", args.btc_address,
                           "--worker", args.worker, "--slot", str(args.slot),
                           "--apply"]
        result = run(bridge_cmd, timeout=60)
        print(result.stdout)
        if result.returncode:
            failures += 1

    print("\nSUMMARY")
    print(f"Confirmed Gamma/BM1370 devices: {len(devices)}")
    print(f"Bridge failures: {failures}")
    if args.apply:
        print("Verify pool read-back and CKPool accepted-share logs.")
        print("A configured endpoint is not proof of a found block.")
    else:
        print("Read-only mode; no miner settings changed.")
    return 1 if failures else 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except KeyboardInterrupt:
        print("\nStopped by user.")
        raise SystemExit(130)
    except subprocess.TimeoutExpired as exc:
        print(f"Timed out running {exc.cmd}; inspect device and retry.")
        raise SystemExit(124)
