"""Opt-in, disclosed host provenance for Ashlynn execution receipts.

Local MAC and private IP are collected only when ASHLYNN_PROVENANCE_ENABLED=1.
Public IP and approximate IP geolocation require the separate
ASHLYNN_PUBLIC_IP_GEO_ENABLED=1 opt-in. No GPS, interface scans, or neighbor
MAC collection is performed.
"""
from __future__ import annotations

import os
import socket
import urllib.request
import uuid


def _local_ip() -> str | None:
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        # UDP connect selects the outbound interface; it sends no application payload.
        sock.connect(("198.51.100.1", 9))
        return sock.getsockname()[0]
    except OSError:
        return None
    finally:
        sock.close()


def _mac_address() -> str | None:
    node = uuid.getnode()
    # uuid.getnode() may synthesize a random MAC when no hardware address is available.
    # The multicast bit indicates that the returned value is not a globally unique unicast MAC.
    if node >> 40 & 1:
        return None
    return ":".join(f"{(node >> shift) & 0xff:02x}" for shift in range(40, -1, -8))


def _public_ip_geolocation() -> dict[str, str] | None:
    # This request reveals the machine's public source IP to the configured provider.
    endpoint = os.environ.get("ASHLYNN_IP_GEO_ENDPOINT", "https://ipinfo.io/json")
    request = urllib.request.Request(endpoint, headers={"User-Agent": "Ashlynn-NSIS-execution-receipt/1"})
    try:
        with urllib.request.urlopen(request, timeout=5) as response:
            import json
            data = json.loads(response.read(16_384).decode("utf-8"))
        allowed = ("ip", "city", "region", "country", "timezone")
        return {key: str(data[key]) for key in allowed if data.get(key) is not None}
    except (OSError, ValueError, KeyError):
        return None


def collect_host_provenance() -> dict[str, object]:
    """Return explicitly enabled host provenance; disabled by default."""
    if os.environ.get("ASHLYNN_PROVENANCE_ENABLED") != "1":
        return {"collection": "disabled"}
    result: dict[str, object] = {
        "collection": "enabled",
        "mac_address": _mac_address(),
        "local_ip": _local_ip(),
        "mac_note": "uuid.getnode result; may be unavailable and is not proof of identity",
    }
    if os.environ.get("ASHLYNN_PUBLIC_IP_GEO_ENABLED") == "1":
        result["public_ip_geolocation"] = _public_ip_geolocation()
        result["geolocation_note"] = "Approximate IP-derived location; external provider receives the public source IP"
    else:
        result["public_ip_geolocation"] = "disabled"
    return result
