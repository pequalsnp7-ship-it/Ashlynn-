"""Lossless Bitcoin broadcast/telemetry formatting for Ashlynn1.

No abbreviated hashes, addresses, targets, nonces, block bytes, or monetary
amounts are emitted by these helpers. Header and full-block payloads are
separate fields; a header is never mislabeled as a full block.
"""
from __future__ import annotations

from decimal import Decimal
from typing import Any

from bitcoin_consensus import BitcoinHeader, decode_compact_target, valid_proof_of_work


def btc_from_sats(satoshis: int) -> str:
    if type(satoshis) is not int or satoshis < 0:
        raise ValueError("satoshis must be a non-negative integer")
    return format(Decimal(satoshis) / Decimal(100_000_000), ".8f")


def full_header_record(header_bytes: bytes) -> dict[str, Any]:
    header = BitcoinHeader.parse(header_bytes)
    raw_digest = header.hash_bytes()
    target = decode_compact_target(header.bits)
    return {
        "header_length_bytes": len(header_bytes),
        "header_hex": header_bytes.hex(),
        "version_signed": header.version,
        "previous_block_hash_wire_hex": header.previous_block.hex(),
        "previous_block_hash_display": header.previous_block[::-1].hex(),
        "merkle_root_wire_hex": header.merkle_root.hex(),
        "merkle_root_display": header.merkle_root[::-1].hex(),
        "timestamp_decimal": str(header.timestamp),
        "nBits_hex": f"{header.bits:08x}",
        "nonce_decimal": str(header.nonce),
        "nonce_hex": f"{header.nonce:08x}",
        "nonce_wire_hex": header_bytes[76:80].hex(),
        "sha256d_raw_digest_hex": raw_digest.hex(),
        "sha256d_display_hash": raw_digest[::-1].hex(),
        "pow_integer_decimal": str(header.hash_integer()),
        "target_decimal": str(target.target),
        "target_hex_256": f"{target.target:064x}",
        "target_negative": target.negative,
        "target_overflow": target.overflow,
        "mainnet_pow_valid": valid_proof_of_work(header),
    }


def full_block_record(block_bytes: bytes) -> dict[str, Any]:
    if not isinstance(block_bytes, bytes) or len(block_bytes) <= 81:
        raise ValueError("full serialized Bitcoin block must exceed the 80-byte header plus CompactSize")
    header_bytes = block_bytes[:80]
    return {
        "payload_kind": "FULL_SERIALIZED_BLOCK",
        "block_length_bytes": len(block_bytes),
        "block_hex": block_bytes.hex(),
        "header": full_header_record(header_bytes),
        "block_body_hex": block_bytes[80:].hex(),
    }


def full_broadcast_report(
    *,
    mode: str,
    payout_address: str,
    header_bytes: bytes | None = None,
    block_bytes: bytes | None = None,
    coinbase_value_sats: int | None = None,
    transaction_ids: list[str] | None = None,
    rpc_submit_result: Any = None,
    active_chain_verified: bool = False,
    submitted: bool = False,
) -> dict[str, Any]:
    if mode not in ("SOLO", "OCEAN_POOL"):
        raise ValueError("mode must be SOLO or OCEAN_POOL")
    if not payout_address or any(ch.isspace() for ch in payout_address):
        raise ValueError("full payout address is required")
    if header_bytes is not None and len(header_bytes) != 80:
        raise ValueError("Bitcoin header must be exactly 80 bytes")
    if block_bytes is not None and header_bytes is not None and block_bytes[:80] != header_bytes:
        raise ValueError("provided header does not match full block prefix")
    if block_bytes is not None:
        payload = full_block_record(block_bytes)
    elif header_bytes is not None:
        payload = {
            "payload_kind": "HEADER_ONLY_NOT_A_BLOCK",
            "header": full_header_record(header_bytes),
        }
    else:
        payload = {"payload_kind": "NO_CANDIDATE"}
    money = None
    if coinbase_value_sats is not None:
        money = {
            "satoshis_decimal": str(coinbase_value_sats),
            "btc_exact_8_decimals": btc_from_sats(coinbase_value_sats),
        }
    return {
        "worker": "Ashlynn1",
        "mode": mode,
        "payout_address_full": payout_address,
        "candidate": payload,
        "coinbase_value": money,
        "transaction_ids_full": list(transaction_ids or []),
        "rpc_submit_result_raw": rpc_submit_result,
        "network_acceptance": (
            "CONFIRMED_ACTIVE_CHAIN" if active_chain_verified else
            ("SUBMISSION_RESPONSE_RECEIVED_NOT_CHAIN_CONFIRMED"
             if submitted else "NOT_SUBMITTED")
        ),
        "display_policy": "FULL_PRECISION_NO_TRUNCATION",
    }
