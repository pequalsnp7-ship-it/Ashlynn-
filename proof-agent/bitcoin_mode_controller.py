"""Ashlynn1 mainnet mode controller.

M-311 state evolution is hardware-independent. This module is only the
mainnet boundary: mutually exclusive Ocean Pool / Solo preflight, with
truthful evidence labels. It does not claim to hash or submit blocks.
"""
from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
import os
import socket
import ssl
from urllib.parse import urlparse
from typing import Any


class BitcoinMode(str, Enum):
    OCEAN_POOL = "OCEAN_POOL"
    SOLO = "SOLO"


@dataclass(frozen=True)
class Preflight:
    mode: str
    status: str
    checks: dict[str, str]
    blockers: tuple[str, ...]


class MainnetModeController:
    """Exclusive mode selector; never runs Ocean Pool and Solo together."""

    def __init__(self, environ: dict[str, str] | None = None):
        self.environ = os.environ if environ is None else environ
        self.mode: BitcoinMode | None = None
        self.status = "STOPPED"
        self.last_preflight: Preflight | None = None
        self.generation = 0

    def stop(self) -> dict[str, Any]:
        previous = self.mode.value if self.mode else None
        self.status = "STOPPED"
        self.mode = None
        self.last_preflight = None
        self.generation += 1
        return {"accepted": True, "status": self.status,
                "previous_mode": previous, "mode": None}

    def select(self, mode: str) -> dict[str, Any]:
        try:
            selected = BitcoinMode(mode)
        except ValueError:
            raise ValueError("mode must be OCEAN_POOL or SOLO") from None
        # A mode switch always tears down the previous selection first.
        if self.mode is not None and self.mode is not selected:
            self.stop()
        self.last_preflight = None
        self.mode = selected
        self.status = "SELECTED_NOT_RUNNING"
        self.generation += 1
        return self.snapshot()

    def preflight(self, mode: str | None = None, *, timeout: float = 5.0) -> Preflight:
        if mode is not None:
            self.select(mode)
        if self.mode is None:
            raise ValueError("select OCEAN_POOL or SOLO before preflight")
        checks: dict[str, str] = {"network": "UNKNOWN", "worker": "UNKNOWN"}
        blockers: list[str] = []
        if self.mode is BitcoinMode.OCEAN_POOL:
            endpoint = self.environ.get("ASHLYNN_OCEAN_STRATUM_URL", "")
            address = self.environ.get("ASHLYNN_BTC_ADDRESS", "")
            try:
                parsed = urlparse(endpoint)
                valid_endpoint = (parsed.scheme in ("stratum+tcp", "stratum+ssl")
                                  and bool(parsed.hostname) and parsed.port is not None
                                  and 1 <= parsed.port <= 65535)
            except ValueError:
                parsed = urlparse("")
                valid_endpoint = False
            if not valid_endpoint:
                checks["pool_endpoint"] = "MISSING_OR_INVALID"
                blockers.append("Set ASHLYNN_OCEAN_STRATUM_URL to the official Ocean Stratum endpoint.")
            else:
                checks["pool_endpoint"] = "CONFIGURED"
                try:
                    if parsed.scheme == "stratum+ssl":
                        context = ssl.create_default_context()
                        with socket.create_connection((parsed.hostname, parsed.port), timeout=timeout) as raw:
                            with context.wrap_socket(raw, server_hostname=parsed.hostname):
                                pass
                    else:
                        with socket.create_connection((parsed.hostname, parsed.port), timeout=timeout):
                            pass
                    checks["pool_tcp"] = "REACHABLE"
                except OSError:
                    checks["pool_tcp"] = "UNREACHABLE"
                    blockers.append("Ocean Stratum endpoint is not reachable from this host.")
            checks["payout_address"] = "CONFIGURED" if address else "MISSING"
            if not address:
                blockers.append("Set ASHLYNN_BTC_ADDRESS to the payout address.")
            checks["stratum_authentication"] = "NOT_TESTED"
            checks["asic_worker"] = "NOT_CONNECTED"
            blockers.append("ASIC Stratum authentication and accepted-share telemetry are not connected to this controller.")
        else:
            endpoint = self.environ.get("ASHLYNN_BTC_RPC_URL", "")
            checks["rpc_endpoint"] = "CONFIGURED" if endpoint.startswith("https://") else "MISSING_OR_INVALID"
            if not endpoint.startswith("https://"):
                blockers.append("Set ASHLYNN_BTC_RPC_URL to an HTTPS Bitcoin Core mainnet RPC endpoint.")
            checks["payout_address"] = "CONFIGURED" if self.environ.get("ASHLYNN_BTC_ADDRESS") else "MISSING"
            if checks["payout_address"] == "MISSING":
                blockers.append("Set ASHLYNN_BTC_ADDRESS to the payout address.")
            checks["node_chain"] = "NOT_CHECKED"
            checks["block_template"] = "NOT_CHECKED"
            checks["external_hash_worker"] = "NOT_CONNECTED"
            blockers.append("A Solo ASIC/block-template work bridge is not connected; RPC availability alone does not mine.")
        status = "PREFLIGHT_BLOCKED" if blockers else "PREFLIGHT_READY"
        result = Preflight(self.mode.value, status, checks, tuple(blockers))
        self.last_preflight = result
        self.status = status
        return result

    def snapshot(self) -> dict[str, Any]:
        preflight = self.last_preflight
        return {
            "worker": "Ashlynn1",
            "mode": self.mode.value if self.mode else None,
            "status": self.status,
            "running": False,
            "generation": self.generation,
            "modes_mutually_exclusive": True,
            "m311_model_hardware_independent": True,
            "bm1370_limits_in_m311_model": False,
            "asic_frequency_or_voltage_changed": False,
            "hashing_claimed": False,
            "block_submission_claimed": False,
            "preflight": None if preflight is None else {
                "mode": preflight.mode, "status": preflight.status,
                "checks": dict(preflight.checks), "blockers": list(preflight.blockers),
            },
            "note": "Preflight is not mining. Start is withheld until a real worker bridge reports live connection and work telemetry.",
        }


controller = MainnetModeController()
