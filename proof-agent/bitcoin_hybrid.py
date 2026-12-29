#!/usr/bin/env python3
"""Ashlynn1 hybrid Bitcoin controller.

Chainstack Bitcoin RPC is the independent mainnet template/consensus observer.
HashSolo Stratum is the ASIC job/share path. These are intentionally separate
job streams: this controller does not inject Chainstack GBT jobs into HashSolo,
does not proxy Stratum, and does not claim a share is a found block.
"""
from __future__ import annotations

import argparse
import json
import os
import socket
import time
import urllib.error
import urllib.request
from dataclasses import dataclass
from typing import Any

POOL_HOST = "stratum.goover.dev"
POOL_PORT = 3333


@dataclass(frozen=True)
class Governor:
    tier: int
    name: str
    poll_seconds: int
    cpu_workers: int
    asic_enabled: bool


GOVERNORS = {
    1: Governor(1, "MONITOR", 30, 1, False),
    2: Governor(2, "PREPARE", 10, 1, True),
    3: Governor(3, "ACTIVE", 2, 2, True),
}


def governor(tier: int) -> Governor:
    try:
        return GOVERNORS[tier]
    except KeyError:
        raise ValueError("tier must be 1 (MONITOR), 2 (PREPARE), or 3 (ACTIVE)") from None


def asic_config(address: str, worker: str = "Ashlynn1") -> dict[str, str]:
    if not address or any(c.isspace() for c in address):
        raise ValueError("Set ASHLYNN_BTC_ADDRESS to the payout address you control")
    if not worker or any(c.isspace() for c in worker):
        raise ValueError("worker name must be non-empty and contain no whitespace")
    return {
        "url": f"stratum+tcp://{POOL_HOST}:{POOL_PORT}",
        "username": f"{address}.{worker}",
        "password": "x",
        "protocol": "Stratum V1",
    }


class ChainstackObserver:
    """Read-only GBT observer. Never prints or returns the credential-bearing URL."""

    def __init__(self, endpoint: str | None = None, timeout: int = 20):
        self.endpoint = endpoint or os.environ.get("ASHLYNN_BTC_RPC_URL", "")
        if not self.endpoint.startswith("https://"):
            raise ValueError("Set ASHLYNN_BTC_RPC_URL to the HTTPS Bitcoin mainnet RPC endpoint")
        self.timeout = timeout
        self.request_id = 0

    def get_template(self) -> dict[str, Any]:
        self.request_id += 1
        body = json.dumps({
            "jsonrpc": "1.0", "id": self.request_id,
            "method": "getblocktemplate",
            "params": [{"mode": "template", "capabilities": [
                "coinbasetxn", "workid", "coinbase/append"
            ], "rules": ["segwit"]}],
        }).encode()
        req = urllib.request.Request(
            self.endpoint, data=body,
            headers={"Content-Type": "application/json"}, method="POST"
        )
        try:
            with urllib.request.urlopen(req, timeout=self.timeout) as response:
                payload = json.loads(response.read().decode())
        except urllib.error.HTTPError as exc:
            raise RuntimeError(f"Chainstack RPC HTTP status {exc.code}") from None
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as exc:
            raise RuntimeError(f"Chainstack RPC failure: {type(exc).__name__}") from None
        if payload.get("error") is not None:
            err = payload["error"]
            raise RuntimeError(
                f"Chainstack RPC error code={err.get('code')} message={err.get('message', 'unknown')}"
            )
        template = payload.get("result")
        if not isinstance(template, dict):
            raise RuntimeError("getblocktemplate returned no template")
        required = ("height", "previousblockhash", "bits", "curtime", "transactions")
        missing = [k for k in required if k not in template]
        if missing:
            raise RuntimeError("GBT response missing: " + ", ".join(missing))
        return template


def pool_tcp_probe(host: str = POOL_HOST, port: int = POOL_PORT, timeout: float = 5) -> bool:
    """Only verifies TCP reachability; it does not authenticate or prove pool health."""
    try:
        with socket.create_connection((host, port), timeout=timeout):
            return True
    except OSError:
        return False


def telemetry(template: dict[str, Any], tier: int, pool_reachable: bool) -> dict[str, Any]:
    g = governor(tier)
    return {
        "worker": "Ashlynn1",
        "mode": "HYBRID",
        "governor": {"tier": g.tier, "state": g.name,
                     "poll_seconds": g.poll_seconds, "asic_enabled": g.asic_enabled},
        "chainstack_rpc": {
            "template_available": True,
            "height": int(template["height"]),
            "previous_block_hash": str(template["previousblockhash"]),
            "nBits": str(template["bits"]),
            "transaction_count": len(template["transactions"]),
        },
        "hashsolo_stratum": {
            "host": POOL_HOST, "port": POOL_PORT,
            "tcp_reachable": bool(pool_reachable),
            "authenticated": False,
            "accepted_shares": None,
            "rejected_shares": None,
        },
        "interpretation": (
            "GBT and Stratum are independent job streams. TCP reachability is not "
            "Stratum authentication. Pool shares are not block acceptance."
        ),
    }


def main() -> None:
    ap = argparse.ArgumentParser(description="Ashlynn1 hybrid Chainstack + HashSolo supervisor")
    ap.add_argument("--tier", type=int, default=2, choices=(1, 2, 3))
    ap.add_argument("--once", action="store_true", help="one telemetry cycle")
    ap.add_argument("--print-asic-config", action="store_true")
    args = ap.parse_args()

    if args.print_asic_config:
        address = os.environ.get("ASHLYNN_BTC_ADDRESS", "")
        print(json.dumps(asic_config(address), indent=2))
        return

    observer = ChainstackObserver()
    while True:
        g = governor(args.tier)
        template = observer.get_template()
        pool_ok = pool_tcp_probe()
        print(json.dumps(telemetry(template, args.tier, pool_ok), indent=2), flush=True)
        if args.once:
            return
        time.sleep(g.poll_seconds)


if __name__ == "__main__":
    main()
