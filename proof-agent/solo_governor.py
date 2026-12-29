"""Three-stage governor bound directly to Ashlynn1 Solo Bitcoin work.

This is a fail-closed policy layer. It does not create an ASIC, mine hashes,
or assert that external node evidence exists. The caller must supply live,
candidate-specific evidence before hashing or block submission is authorized.
"""
from __future__ import annotations

from dataclasses import asdict, dataclass
from enum import Enum


class SoloStage(str, Enum):
    MONITOR = "MONITOR"
    PREPARE = "PREPARE"
    ACTIVE = "ACTIVE"


@dataclass(frozen=True)
class SoloProfile:
    tier: int
    stage: SoloStage
    max_lanes: int
    max_logical_agents: int
    template_poll_seconds: int
    hashing_permitted: bool
    submission_permitted: bool


PROFILES = {
    1: SoloProfile(1, SoloStage.MONITOR, 1, 50, 30, False, False),
    2: SoloProfile(2, SoloStage.PREPARE, 25, 250, 10, False, False),
    3: SoloProfile(3, SoloStage.ACTIVE, 100, 500, 2, True, True),
}


@dataclass(frozen=True)
class SoloEvidence:
    bitcoin_network: bool | None = None
    mainnet: bool | None = None
    template_fresh: bool | None = None
    external_hash_worker_connected: bool | None = None
    candidate_is_full_block: bool | None = None
    candidate_pow_valid: bool | None = None
    independent_node_consensus_valid: bool | None = None


class SoloGovernor:
    """Solo-only three-block governor; never controls Ocean Pool mode."""

    def __init__(self, tier: int = 1):
        self.set_tier(tier)

    def set_tier(self, tier: int) -> SoloProfile:
        if type(tier) is not int or tier not in PROFILES:
            raise ValueError("Solo governor tier must be 1, 2, or 3")
        self.profile = PROFILES[tier]
        return self.profile

    def hashing_authorized(self, evidence: SoloEvidence) -> bool:
        p = self.profile
        return bool(
            p.hashing_permitted
            and evidence.bitcoin_network is True
            and evidence.mainnet is True
            and evidence.template_fresh is True
            and evidence.external_hash_worker_connected is True
        )

    def submission_authorized(self, evidence: SoloEvidence) -> bool:
        return bool(
            self.hashing_authorized(evidence)
            and evidence.candidate_is_full_block is True
            and evidence.candidate_pow_valid is True
            and evidence.independent_node_consensus_valid is True
        )

    def snapshot(self, evidence: SoloEvidence | None = None) -> dict:
        p = self.profile
        result = {
            "mode": "SOLO",
            "tier": p.tier,
            "stage": p.stage.value,
            "max_lanes": p.max_lanes,
            "max_logical_agents": p.max_logical_agents,
            "template_poll_seconds": p.template_poll_seconds,
            "hashing_authorized": False,
            "block_submission_authorized": False,
            "status": "MONITOR_ONLY" if p.tier == 1 else (
                "PREPARATION_ONLY" if p.tier == 2 else "ACTIVE_GATED"
            ),
        }
        if evidence is not None:
            result["hashing_authorized"] = self.hashing_authorized(evidence)
            result["block_submission_authorized"] = self.submission_authorized(evidence)
            if p.tier == 3 and not result["hashing_authorized"]:
                result["status"] = "ACTIVE_BLOCKED_MISSING_EVIDENCE"
            elif result["block_submission_authorized"]:
                result["status"] = "ACTIVE_SUBMISSION_GATE_PASSED"
        return result
