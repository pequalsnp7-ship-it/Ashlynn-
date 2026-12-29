"""Tri-state Boolean chunk encoding for Ashlynn1's hybrid Bitcoin workflow.

Unknown is represented explicitly with (known=False, value=False). This avoids
collapsing absent telemetry into a false consensus claim.
"""
from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from typing import Mapping


class ChunkStatus(str, Enum):
    UNKNOWN = "UNKNOWN"
    IMPLEMENTED = "IMPLEMENTED"
    USER_CONFIGURED = "USER_CONFIGURED"
    VERIFIED = "VERIFIED"
    FAILED = "FAILED"


@dataclass(frozen=True)
class BoolAtom:
    known: bool
    value: bool

    def __post_init__(self) -> None:
        if not self.known and self.value:
            raise ValueError("invalid atom: unknown cannot carry value=True")

    @classmethod
    def of(cls, value: bool | None) -> "BoolAtom":
        return cls(False, False) if value is None else cls(True, value)

    def decode(self) -> bool | None:
        return self.value if self.known else None


CHUNKS: dict[str, tuple[str, ...]] = {
    "C01_NETWORK": ("is_bitcoin", "is_mainnet", "chain_identity_matches"),
    "C02_TEMPLATE": ("template_received", "template_fresh", "segwit_rule_active",
                     "template_fields_complete"),
    "C03_HEADER": ("header_is_80_bytes", "field_endianness_correct",
                   "header_matches_template"),
    "C04_POW": ("sha256d_concrete", "target_compact_valid", "digest_le_target"),
    "C05_STRATUM": ("stratum_connected", "job_received", "job_not_stale",
                    "asic_configured"),
    "C06_SHARES": ("share_meets_pool_target", "share_accepted", "share_rejected"),
    "C07_BLOCK": ("coinbase_valid", "tx_merkle_root_valid",
                  "witness_commitment_valid", "block_serialized"),
    "C08_CONSENSUS": ("header_pow_valid", "all_transactions_valid",
                      "block_rules_valid"),
    "C09_SUBMISSION": ("block_submitted", "node_accepted", "pool_block_accepted"),
    "C10_RECEIPT": ("governor_tier_valid", "telemetry_complete",
                    "lean_receipt_available"),
}


@dataclass(frozen=True)
class Chunk:
    chunk_id: str
    atoms: Mapping[str, BoolAtom]
    status: ChunkStatus = ChunkStatus.UNKNOWN
    evidence_ref: str | None = None

    def __post_init__(self) -> None:
        if self.chunk_id not in CHUNKS:
            raise ValueError(f"unknown chunk: {self.chunk_id}")
        expected = set(CHUNKS[self.chunk_id])
        if set(self.atoms) != expected:
            raise ValueError(f"{self.chunk_id} requires exactly {sorted(expected)}")
        if self.status is ChunkStatus.VERIFIED and not self.evidence_ref:
            raise ValueError("VERIFIED chunks require an evidence_ref")


def encode_chunk(chunk_id: str, values: Mapping[str, bool | None],
                 status: ChunkStatus = ChunkStatus.UNKNOWN,
                 evidence_ref: str | None = None) -> Chunk:
    if chunk_id not in CHUNKS:
        raise ValueError(f"unknown chunk: {chunk_id}")
    required = set(CHUNKS[chunk_id])
    if set(values) != required:
        missing, extra = required - set(values), set(values) - required
        raise ValueError(f"atom mismatch; missing={sorted(missing)}, extra={sorted(extra)}")
    atoms = {name: BoolAtom.of(values[name]) for name in CHUNKS[chunk_id]}
    return Chunk(chunk_id, atoms, status, evidence_ref)


def encode_problem_space(
    observations: Mapping[str, Mapping[str, bool | None]]
) -> dict[str, Chunk]:
    """Encode supplied observations; omitted chunks/atoms remain explicit errors."""
    if set(observations) != set(CHUNKS):
        raise ValueError("provide all ten chunks; use None for unknown observations")
    return {
        chunk_id: encode_chunk(chunk_id, observations[chunk_id])
        for chunk_id in CHUNKS
    }


def hard_consensus_gate(chunks: Mapping[str, Chunk]) -> bool | None:
    """True only when every required consensus predicate is known true.

    False if any required predicate is known false; otherwise None (unknown).
    Pool-share acceptance is intentionally not part of this gate.
    """
    required = (
        ("C01_NETWORK", "is_bitcoin"),
        ("C01_NETWORK", "is_mainnet"),
        ("C01_NETWORK", "chain_identity_matches"),
        ("C02_TEMPLATE", "template_received"),
        ("C03_HEADER", "header_is_80_bytes"),
        ("C03_HEADER", "field_endianness_correct"),
        ("C04_POW", "sha256d_concrete"),
        ("C04_POW", "target_compact_valid"),
        ("C04_POW", "digest_le_target"),
        ("C07_BLOCK", "coinbase_valid"),
        ("C07_BLOCK", "tx_merkle_root_valid"),
        ("C07_BLOCK", "witness_commitment_valid"),
        ("C07_BLOCK", "block_serialized"),
        ("C08_CONSENSUS", "header_pow_valid"),
        ("C08_CONSENSUS", "all_transactions_valid"),
        ("C08_CONSENSUS", "block_rules_valid"),
    )
    unknown = False
    for chunk_id, atom_name in required:
        chunk = chunks.get(chunk_id)
        if chunk is None or atom_name not in chunk.atoms:
            unknown = True
            continue
        value = chunk.atoms[atom_name].decode()
        if value is False:
            return False
        if value is None:
            unknown = True
    return None if unknown else True


def share_result(chunks: Mapping[str, Chunk]) -> str:
    accepted = chunks.get("C06_SHARES")
    if accepted is None:
        return "UNKNOWN"
    atom = accepted.atoms["share_accepted"].decode()
    if atom is True:
        return "POOL_SHARE_ACCEPTED_NOT_BLOCK_ACCEPTANCE"
    if atom is False:
        return "POOL_SHARE_NOT_ACCEPTED"
    return "UNKNOWN"


def empty_problem_space() -> dict[str, Chunk]:
    """All atoms unknown, ready for live observations or test fixtures."""
    return {
        chunk_id: encode_chunk(
            chunk_id, {name: None for name in atom_names}
        )
        for chunk_id, atom_names in CHUNKS.items()
    }
