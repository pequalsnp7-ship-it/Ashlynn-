"""Bitcoin mainnet RPC adapter for Ashlynn1.

The RPC URL is supplied only through ASHLYNN_BTC_RPC_URL. Never print it:
Chainstack-style URLs may contain bearer credentials. This module obtains
getblocktemplate work and submits a fully serialized candidate block supplied
by an external hash worker. It does not pretend that an RPC endpoint performs
hashing, assemble coinbase transactions, or validate every consensus rule.
"""
from __future__ import annotations

import json
import os
import urllib.error
import urllib.request
from dataclasses import dataclass
from typing import Any

from bitcoin_consensus import BitcoinHeader, decode_compact_target, valid_proof_of_work
from solo_governor import SoloEvidence, SoloGovernor
from bitcoin_broadcast import full_broadcast_report


GBT_PARAMS = [{
    "mode": "template",
    "capabilities": ["coinbasetxn", "workid", "coinbase/append"],
    "rules": ["segwit"],
}]


class BitcoinRPCError(RuntimeError):
    pass


@dataclass(frozen=True)
class GovernorState:
    tier: int
    label: str
    max_parallel_workers: int
    poll_seconds: int
    max_logical_agents: int
    hashing_permitted: bool
    submission_permitted: bool


class BitcoinMainnetRPC:
    """Small JSON-RPC client; endpoint credentials remain outside the repo."""

    def __init__(self, endpoint: str | None = None, timeout: int = 20):
        self.endpoint = endpoint or os.environ.get("ASHLYNN_BTC_RPC_URL", "")
        if not self.endpoint.startswith("https://"):
            raise ValueError("ASHLYNN_BTC_RPC_URL must be a configured HTTPS endpoint")
        self.timeout = timeout
        self._request_id = 0

    def call(self, method: str, params: list[Any] | None = None) -> Any:
        self._request_id += 1
        body = json.dumps({
            "jsonrpc": "1.0", "id": self._request_id,
            "method": method, "params": params or [],
        }).encode("utf-8")
        request = urllib.request.Request(
            self.endpoint, data=body,
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        try:
            with urllib.request.urlopen(request, timeout=self.timeout) as response:
                payload = json.loads(response.read().decode("utf-8"))
        except urllib.error.HTTPError as exc:
            # Do not include request URL: it may contain an access token.
            raise BitcoinRPCError(f"Bitcoin RPC HTTP status {exc.code}") from None
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as exc:
            raise BitcoinRPCError(f"Bitcoin RPC transport/JSON failure: {type(exc).__name__}") from None
        if payload.get("error") is not None:
            err = payload["error"]
            raise BitcoinRPCError(
                f"Bitcoin RPC error code={err.get('code')} message={err.get('message', 'unknown')}"
            )
        if "result" not in payload:
            raise BitcoinRPCError("Bitcoin RPC response omitted result")
        return payload["result"]

    def get_block_template(self) -> dict[str, Any]:
        result = self.call("getblocktemplate", GBT_PARAMS)
        required = ("previousblockhash", "bits", "curtime", "height", "transactions")
        missing = [key for key in required if key not in result]
        if missing:
            raise BitcoinRPCError("GBT response missing required fields: " + ", ".join(missing))
        if "segwit" not in result.get("rules", []):
            raise BitcoinRPCError("GBT response did not negotiate SegWit")
        return result

    def submit_block_guarded(
        self,
        block_hex: str,
        *,
        governor: SoloGovernor,
        evidence: SoloEvidence,
        workid: str | None = None,
    ) -> Any:
        """Solo-only submission path; fail closed unless the tier-3 gate passes.

        Evidence must be candidate-specific and independently obtained. The
        normal submit_block method remains a low-level RPC primitive; Solo
        orchestration should call this guarded entry point.
        """
        if not isinstance(governor, SoloGovernor):
            raise TypeError("governor must be a SoloGovernor")
        if not isinstance(evidence, SoloEvidence):
            raise TypeError("evidence must be SoloEvidence")
        if not isinstance(block_hex, str):
            raise TypeError("block_hex must be a hexadecimal full block")
        try:
            raw_block = bytes.fromhex(block_hex)
        except ValueError:
            raise ValueError("block_hex contains non-hexadecimal characters") from None
        if len(raw_block) <= 81:
            raise BitcoinRPCError("Solo submission requires a full block, not an 80-byte header")
        if not governor.submission_authorized(evidence):
            raise BitcoinRPCError(
                "Solo block submission blocked: governor is not ACTIVE or "
                "mainnet/template/worker/full-block/PoW/node-consensus evidence is incomplete"
            )
        return self.submit_block(block_hex, workid)

    def submit_block_report(
        self,
        block_hex: str,
        *,
        payout_address: str,
        workid: str | None = None,
    ) -> dict[str, Any]:
        """Submit a full block and return a lossless report plus chain check."""
        if not isinstance(block_hex, str) or len(block_hex) % 2:
            raise ValueError("block_hex must be even-length hexadecimal")
        try:
            raw_block = bytes.fromhex(block_hex)
        except ValueError:
            raise ValueError("block_hex contains non-hexadecimal characters") from None
        if len(raw_block) <= 81:
            raise BitcoinRPCError("broadcast requires a full serialized block, not a header")
        header = BitcoinHeader.parse(raw_block[:80])
        if not valid_proof_of_work(header):
            raise ValueError("candidate header does not satisfy mainnet compact-target PoW")
        submit_result = self.submit_block(block_hex, workid)
        active_chain_verified = False
        chain_check: dict[str, Any] | None = None
        try:
            chain_check = self.call("getblockheader", [header.hash_hex(), True])
            active_chain_verified = (
                isinstance(chain_check, dict)
                and type(chain_check.get("confirmations")) is int
                and chain_check["confirmations"] > 0
            )
        except BitcoinRPCError:
            chain_check = None
        report = full_broadcast_report(
            mode="SOLO", payout_address=payout_address, block_bytes=raw_block,
            rpc_submit_result=submit_result, submitted=True,
            active_chain_verified=active_chain_verified,
        )
        report["candidate"]["header"]["block_hash"] = header.hash_hex()
        report["node_chain_lookup_raw"] = chain_check
        report["confirmations_decimal"] = (
            str(chain_check["confirmations"])
            if isinstance(chain_check, dict) and type(chain_check.get("confirmations")) is int
            else None
        )
        return report

    def submit_block(self, block_hex: str, workid: str | None = None) -> Any:
        if not isinstance(block_hex, str) or len(block_hex) < 160 or len(block_hex) % 2:
            raise ValueError("block_hex must be even-length hex containing an 80-byte header")
        try:
            raw = bytes.fromhex(block_hex)
        except ValueError as exc:
            raise ValueError("block_hex contains non-hexadecimal characters") from exc
        header = BitcoinHeader.parse(raw[:80])
        if not valid_proof_of_work(header):
            raise ValueError("candidate header does not satisfy mainnet compact-target PoW")
        params: list[Any] = [block_hex]
        if workid is not None:
            params.append({"workid": workid})
        return self.call("submitblock", params)


def governor_state(tier: int) -> GovernorState:
    """Return the Solo-specific governor profile used by mining and submission gates."""
    profile = SoloGovernor(tier).profile
    return GovernorState(
        tier=profile.tier,
        label=profile.stage.value,
        max_parallel_workers=profile.max_lanes,
        poll_seconds=profile.template_poll_seconds,
        max_logical_agents=profile.max_logical_agents,
        hashing_permitted=profile.hashing_permitted,
        submission_permitted=profile.submission_permitted,
    )


def template_summary(template: dict[str, Any]) -> dict[str, Any]:
    """Safe telemetry only; never includes the RPC endpoint or credentials."""
    bits = int(template["bits"], 16)
    target = decode_compact_target(bits)
    coinbase_sats = template.get("coinbasevalue")
    txs = template.get("transactions", [])
    return {
        "height_decimal": str(int(template["height"])),
        "previous_block_hash_full": str(template["previousblockhash"]),
        "nBits_hex_full": f"{bits:08x}",
        "target_decimal_full": str(target.target),
        "target_hex_256_full": f"{target.target:064x}",
        "target_valid": not target.negative and not target.overflow and target.target > 0,
        "transaction_count_decimal": str(len(txs)),
        "transaction_ids_full": [str(tx["txid"]) for tx in txs if "txid" in tx],
        "coinbase_value_satoshis_full": str(coinbase_sats) if coinbase_sats is not None else None,
        "coinbase_value_btc_exact": (
            f"{coinbase_sats // 100000000}.{coinbase_sats % 100000000:08d}"
            if type(coinbase_sats) is int else None
        ),
        "workid_full": str(template["workid"]) if template.get("workid") is not None else None,
        "segwit_rule": "segwit" in template.get("rules", []),
        "warnings_full": template.get("warnings"),
        "display_policy": "FULL_PRECISION_NO_TRUNCATION",
    }


def main() -> int:
    rpc = BitcoinMainnetRPC()
    template = rpc.get_block_template()
    print(json.dumps({"worker": "Ashlynn1", "network": "bitcoin-mainnet",
                      "template": template_summary(template)}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
