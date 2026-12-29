#!/usr/bin/env python3
"""Discover Bitaxe Gamma miners on the local LAN without requiring their IP.

Uses only Python's standard library. It probes HTTP AxeOS API endpoints on
the selected IPv4 subnet and reports devices that identify as Gamma/BM1370.
Discovery is read-only: it never changes pools, firmware, frequency, or voltage.

Examples:
  python3 ASHLYNN_DISCOVER_BITAXE_GAMMA.py
  python3 ASHLYNN_DISCOVER_BITAXE_GAMMA.py --network 192.168.1.0/24
  python3 ASHLYNN_DISCOVER_BITAXE_GAMMA.py --network 192.168.1.0/24 --timeout 0.8
"""
import argparse
import concurrent.futures
import ipaddress
import json
import socket
import urllib.error
import urllib.request


def local_ipv4():
    """Find the source IPv4 address used for the default route; no packet sent."""
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("192.0.2.1", 80))
        return s.getsockname()[0]
    finally:
        s.close()


def default_network():
    ip = ipaddress.ip_address(local_ipv4())
    # Common home-LAN assumption. Require explicit --network for other masks.
    return ipaddress.ip_network(f"{ip}/24", strict=False)


def get_json(ip, endpoint, timeout):
    url = f"http://{ip}{endpoint}"
    req = urllib.request.Request(url, headers={"Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as response:
        if response.status != 200:
            raise RuntimeError(f"HTTP {response.status}")
        return json.loads(response.read().decode("utf-8"))


def probe(ip, timeout):
    host = str(ip)
    try:
        asic = get_json(host, "/api/system/asic", timeout)
        model = str(asic.get("ASICModel", "")).upper()
        board = str(asic.get("deviceModel", "")).lower()
        if model != "BM1370" or "gamma" not in board:
            return None
        try:
            info = get_json(host, "/api/system/info", timeout)
        except Exception as exc:
            info = {"telemetry_error": str(exc)}
        keys = (
            "version", "axeOSVersion", "boardVersion", "hashRate",
            "hashRate_1m", "hashRate_10m", "hashRate_1h",
            "sharesAccepted", "sharesRejected", "temp", "temp2",
            "vrTemp", "power", "voltage", "current", "fanrpm",
            "stratumURL", "stratumPort", "stratumUser"
        )
        return {
            "ip": host,
            "model": asic.get("deviceModel"),
            "ASICModel": asic.get("ASICModel"),
            "asic": asic,
            "telemetry": {k: info.get(k) for k in keys if k in info},
        }
    except (OSError, ValueError, urllib.error.URLError, TimeoutError):
        return None
    except Exception:
        return None


def main():
    p = argparse.ArgumentParser(description="Read-only Bitaxe Gamma LAN discovery")
    p.add_argument("--network", help="IPv4 CIDR, e.g. 192.168.1.0/24; default assumes local /24")
    p.add_argument("--timeout", type=float, default=0.6, help="per-device HTTP timeout")
    p.add_argument("--workers", type=int, default=64, help="parallel probes (default 64)")
    args = p.parse_args()

    if not 0.1 <= args.timeout <= 5:
        p.error("--timeout must be between 0.1 and 5 seconds")
    if not 1 <= args.workers <= 128:
        p.error("--workers must be between 1 and 128")

    network = ipaddress.ip_network(args.network, strict=False) if args.network else default_network()
    if network.version != 4:
        p.error("--network must be IPv4")
    if network.num_addresses > 1024:
        p.error("Refusing to probe more than 1024 addresses; specify a smaller subnet")

    hosts = list(network.hosts())
    print(f"Scanning {network} for read-only AxeOS Gamma/BM1370 identity...")
    found = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
        futures = [pool.submit(probe, ip, args.timeout) for ip in hosts]
        for future in concurrent.futures.as_completed(futures):
            result = future.result()
            if result:
                found.append(result)

    found.sort(key=lambda x: ipaddress.ip_address(x["ip"]))
    if not found:
        print("No Gamma/BM1370 found. Check that the miner and this computer share a LAN,")
        print("that AxeOS HTTP is reachable, and that --network matches your subnet.")
        print("You can also try the device hostname, e.g. bitaxe.local.")
        return 1

    print(f"Found {len(found)} Gamma device(s):")
    print(json.dumps(found, indent=2, sort_keys=True))
    print("\nNext: run ASHLYNN_ASIC_BRIDGE.py with the discovered --device IP.")
    print("Discovery did not alter any miner settings.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
