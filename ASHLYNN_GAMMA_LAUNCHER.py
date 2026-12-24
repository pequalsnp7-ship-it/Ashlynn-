#!/usr/bin/env python3
"""Ashlynn one-command Bitaxe Gamma setup and telemetry launcher.

Default behavior is read-only:
  1. Run local Gamma/BM1370 discovery.
  2. Run the existing AxeOS bridge against each discovered device.
  3. Print a concise operational report.

Pool changes are opt-in and require --apply plus an explicit CKPool host and
Bitcoin payout address. This script does not install software, change firewall
rules, start Bitcoin Core/CKPool, flash firmware, or alter ASIC frequency/voltage.
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
from pathlib import Path


HERE = Path(__file__).resolve().parent
DISCOVERY = HERE / "ASHLYNN_DISCOVER_BITAXE_GAMMA.py"
BRIDGE = HERE / "ASHLYNN_ASIC_BRIDGE.py"


def run(command: list[str], timeout: int = 180) -> subprocess.CompletedProcess[str]:
    print("\n>>> " + " ".join(command), flush=True)
    return subprocess.run(
        command,
        cwd=str(HERE),
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        timeout=timeout,
        check=False,
    )


def extract_devices(output: str) -> list[dict]:
    marker = "Found "
    pos = output.find(marker)
    if pos < 0:
        return []
    start = output.find("[", pos)
    if start < 0:
        return []
    decoder = json.JSONDecoder()
    try:
        value, _ = decoder.raw_decode(output[start:])
        return value if isinstance(value, list) else []
    except json.JSONDecodeError:
        return []


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Discover and inspect/configure Ashlynn's Bitaxe Gamma"
    )
    parser.add_argument("--network", help="IPv4 CIDR; default uses local /24")
    parser.add_argument("--timeout", type=float, default=0.6)
    parser.add_argument("--workers", type=int, default=64)
    parser.add_argument("--pool-host", help="LAN IP/hostname of local CKPool")
    parser.add_argument("--pool-port", type=int, default=3333)
    parser.add_argument("--btc-address", help="solo-mining payout address")
    parser.add_argument("--worker", default="ashlynn-gamma-01")
    parser.add_argument("--slot", type=int, default=0, choices=range(8))
    parser.add_argument("--password-env", default="BITAXE_PASSWORD",
                        help="environment variable holding AxeOS password")
    parser.add_argument("--apply", action="store_true",
                        help="explicitly write the selected Stratum pool settings")
    args = parser.parse_args()

    if sys.version_info < (3, 9):
        parser.error("Python 3.9 or newer is required.")
    for path in (DISCOVERY, BRIDGE):
        if not path.is_file():
            parser.error(f"Required companion file is missing: {path.name}")
    if args.apply and not (args.pool_host and args.btc_address):
        parser.error("--apply requires both --pool-host and --btc-address.")
    if args.apply and args.pool_host in ("127.0.0.1", "localhost", "::1"):
        parser.error("The Bitaxe needs the CKPool machine's LAN address, not loopback.")
    if not 1 <= args.pool_port <= 65535:
        parser.error("--pool-port must be 1..65535")

    print("ASHLYNN NSIS — BITAXE GAMMA LAUNCHER")
    print("Mode: " + ("POOL CONFIGURATION (explicitly requested)" if args.apply else "READ-ONLY DISCOVERY + TELEMETRY"))
    print("No firmware, frequency, voltage, or firewall changes will be made.")

    command = [sys.executable, str(DISCOVERY), "--timeout", str(args.timeout),
               "--workers", str(args.workers)]
    if args.network:
        command += ["--network", args.network]
    discovery = run(command, timeout=240)
    print(discovery.stdout)
    if discovery.returncode != 0:
        print("\nDiscovery did not find a confirmed Gamma/BM1370. No settings changed.")
        return discovery.returncode

    devices = extract_devices(discovery.stdout)
    if not devices:
        print("Could not parse discovery output; refusing to configure any device.")
        return 2

    password = os.environ.get(args.password_env)
    failures = 0
    for device in devices:
        ip = device.get("ip")
        if not ip:
            failures += 1
            continue
        bridge_cmd = [sys.executable, str(BRIDGE),
                      "--device", str(ip),
                      "--pool-host", args.pool_host or "127.0.0.1",
                      "--pool-port", str(args.pool_port),
                      "--worker", args.worker,
                      "--slot", str(args.slot)]
        if password:
            bridge_cmd += ["--password", password]
        if args.apply:
            bridge_cmd += ["--btc-address", args.btc_address, "--apply"]
        result = run(bridge_cmd, timeout=60)
        print(result.stdout)
        if result.returncode:
            failures += 1

    print("\nSUMMARY")
    print(f"Confirmed Gamma/BM1370 devices discovered: {len(devices)}")
    print(f"Bridge failures: {failures}")
    if args.apply:
        print("Pool settings were requested; verify the bridge read-back and CKPool logs.")
        print("A configured endpoint is not proof of accepted shares or a found block.")
    else:
        print("Read-only mode: no miner settings were changed.")
        print("To configure later, rerun with --pool-host, --btc-address, and --apply.")
    return 1 if failures else 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except KeyboardInterrupt:
        print("\nStopped by user; no additional actions will be started.")
        raise SystemExit(130)
    except subprocess.TimeoutExpired as exc:
        print(f"Timed out running {exc.cmd}; inspect the device and retry.")
        raise SystemExit(124)
