"""Ashlynn NSIS commercial-value ledger (prototype; standard library only).

Records commercial evidence. It does not provide legal, tax, or accounting advice
and does not determine patentability or create ownership. Only cleared receipts
with evidence IDs count as cash collected.
"""
from __future__ import annotations
from dataclasses import dataclass, field
from decimal import Decimal, InvalidOperation, ROUND_HALF_UP
from enum import Enum

CENT = Decimal("0.01")
ZERO = Decimal("0.00")


def money(value):
    try:
        amount = Decimal(str(value)).quantize(CENT, rounding=ROUND_HALF_UP)
    except (InvalidOperation, ValueError) as exc:
        raise ValueError("invalid monetary amount") from exc
    if not amount.is_finite() or amount < ZERO:
        raise ValueError("monetary amounts must be finite and non-negative")
    return amount


class CommitmentStatus(str, Enum):
    PROPOSED = "proposed"
    SIGNED = "signed"


@dataclass(frozen=True)
class Commitment:
    amount: Decimal
    status: CommitmentStatus
    contract_ref: str = ""

    def __post_init__(self):
        object.__setattr__(self, "amount", money(self.amount))
        if self.status == CommitmentStatus.SIGNED and not self.contract_ref.strip():
            raise ValueError("signed commitment requires a contract reference")


@dataclass(frozen=True)
class Receipt:
    amount: Decimal
    evidence_ref: str
    cleared: bool

    def __post_init__(self):
        object.__setattr__(self, "amount", money(self.amount))
        if self.cleared and not self.evidence_ref.strip():
            raise ValueError("cleared receipt requires evidence reference")


@dataclass(frozen=True)
class Expense:
    amount: Decimal
    category: str
    evidence_ref: str = ""

    def __post_init__(self):
        object.__setattr__(self, "amount", money(self.amount))
        if not self.category.strip():
            raise ValueError("expense category is required")


@dataclass
class CommercialRecord:
    invention_id: str
    title: str
    customer_problem: str = ""
    quantified_benefit: str = ""
    validation_evidence: list[str] = field(default_factory=list)
    ownership_parties: list[str] = field(default_factory=list)
    ownership_cleared: bool = False
    third_party_rights_reviewed: bool = False
    group_agreement_signed: bool = False
    buyer_or_licensee: str = ""
    proposed_price: Decimal = ZERO
    commitments: list[Commitment] = field(default_factory=list)
    receipts: list[Receipt] = field(default_factory=list)
    expenses: list[Expense] = field(default_factory=list)
    reserve_rate: Decimal = Decimal("0.20")

    def __post_init__(self):
        if not self.invention_id.strip() or not self.title.strip():
            raise ValueError("invention ID and title are required")
        self.proposed_price = money(self.proposed_price)
        self.reserve_rate = Decimal(str(self.reserve_rate))
        if not self.reserve_rate.is_finite() or not (Decimal("0") <= self.reserve_rate <= Decimal("1")):
            raise ValueError("reserve rate must be between 0 and 1")

    @property
    def projected_commitments(self):
        return sum((c.amount for c in self.commitments), ZERO)

    @property
    def signed_commitments(self):
        return sum((c.amount for c in self.commitments if c.status == CommitmentStatus.SIGNED), ZERO)

    @property
    def cash_collected(self):
        return sum((r.amount for r in self.receipts if r.cleared), ZERO)

    @property
    def expenses_total(self):
        return sum((e.amount for e in self.expenses), ZERO)

    @property
    def net_before_reserve(self):
        return max(ZERO, self.cash_collected - self.expenses_total)

    @property
    def reserve_amount(self):
        return (self.net_before_reserve * self.reserve_rate).quantize(CENT, rounding=ROUND_HALF_UP)

    @property
    def distributable(self):
        return self.net_before_reserve - self.reserve_amount

    def distribution_status(self):
        blockers = []
        if not self.ownership_parties:
            blockers.append("ownership parties not recorded")
        if not self.ownership_cleared:
            blockers.append("ownership clearance not confirmed")
        if not self.third_party_rights_reviewed:
            blockers.append("third-party rights review not confirmed")
        if not self.group_agreement_signed:
            blockers.append("group distribution agreement not signed")
        return (not blockers, blockers)

    def commercial_completion_status(self):
        blockers = []
        if not self.customer_problem.strip(): blockers.append("customer problem missing")
        if not self.quantified_benefit.strip(): blockers.append("quantified economic benefit missing")
        if not self.validation_evidence: blockers.append("validation evidence missing")
        if not self.ownership_parties: blockers.append("ownership parties missing")
        if not self.ownership_cleared: blockers.append("ownership clearance missing")
        if not self.third_party_rights_reviewed: blockers.append("third-party rights review missing")
        if not self.buyer_or_licensee.strip(): blockers.append("buyer or licensee not identified")
        if not (self.proposed_price > ZERO or self.signed_commitments > ZERO):
            blockers.append("price or signed commercial commitment missing")
        return (not blockers, blockers)

    def revenue_summary(self):
        can_distribute, blockers = self.distribution_status()
        complete, completion_blockers = self.commercial_completion_status()
        return {
            "invention_id": self.invention_id,
            "title": self.title,
            "projected_commitments_not_cash": str(self.projected_commitments),
            "signed_commitments_not_cash": str(self.signed_commitments),
            "cash_collected": str(self.cash_collected),
            "expenses": str(self.expenses_total),
            "net_before_reserve": str(self.net_before_reserve),
            "reserve": str(self.reserve_amount),
            "distributable": str(self.distributable) if can_distribute else "0.00",
            "distribution_allowed": can_distribute,
            "distribution_blockers": blockers,
            "commercially_complete": complete,
            "completion_blockers": completion_blockers,
        }


def allocate(distributable, shares):
    """Allocate only when non-negative member shares total exactly 1.00."""
    distributable = money(distributable)
    if not shares:
        raise ValueError("at least one group member/share is required")
    normalized = {name: Decimal(str(rate)) for name, rate in shares.items()}
    if any(not name.strip() or not rate.is_finite() or rate < 0 for name, rate in normalized.items()):
        raise ValueError("member names and non-negative finite shares are required")
    if sum(normalized.values(), Decimal("0")) != Decimal("1"):
        raise ValueError("distribution shares must total exactly 1.00")
    result = {}
    remaining = distributable
    names = list(normalized)
    for name in names[:-1]:
        part = (distributable * normalized[name]).quantize(CENT, rounding=ROUND_HALF_UP)
        result[name] = part
        remaining -= part
    result[names[-1]] = remaining
    return result
