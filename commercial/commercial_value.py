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


@dataclass(frozen=True)
class RoyaltyTerms:
    """Contractual royalty terms; this calculates an estimate, not legal entitlement."""
    rate: Decimal
    basis: str = "net_sales"
    minimum_per_period: Decimal = ZERO
    cap: Decimal | None = None
    currency: str = "USD"

    def __post_init__(self):
        rate = Decimal(str(self.rate))
        if not rate.is_finite() or not (Decimal("0") <= rate <= Decimal("1")):
            raise ValueError("royalty rate must be between 0 and 1")
        if self.basis not in {"gross_sales", "net_sales", "net_receipts"}:
            raise ValueError("unsupported royalty basis")
        object.__setattr__(self, "rate", rate)
        object.__setattr__(self, "minimum_per_period", money(self.minimum_per_period))
        if self.cap is not None:
            object.__setattr__(self, "cap", money(self.cap))
        if len(self.currency) != 3 or not self.currency.isalpha():
            raise ValueError("currency must be a three-letter code")

    def calculate(self, royalty_base, previously_paid=ZERO):
        base = money(royalty_base)
        paid = money(previously_paid)
        raw = (base * self.rate).quantize(CENT, rounding=ROUND_HALF_UP)
        due = max(raw, self.minimum_per_period)
        if self.cap is not None:
            due = min(due, max(ZERO, self.cap - paid))
        return due


@dataclass(frozen=True)
class Milestone:
    milestone_id: str
    description: str
    amount: Decimal
    due_date: str = ""
    completed: bool = False
    completion_evidence_ref: str = ""

    def __post_init__(self):
        if not self.milestone_id.strip() or not self.description.strip():
            raise ValueError("milestone ID and description are required")
        object.__setattr__(self, "amount", money(self.amount))
        if self.completed and not self.completion_evidence_ref.strip():
            raise ValueError("completed milestone requires evidence reference")


@dataclass
class ContractRecord:
    contract_id: str
    counterparty: str
    contract_type: str
    currency: str = "USD"
    upfront_amount: Decimal = ZERO
    milestones: list[Milestone] = field(default_factory=list)
    royalty_terms: RoyaltyTerms | None = None
    signed: bool = False
    executed_document_ref: str = ""

    def __post_init__(self):
        if not self.contract_id.strip() or not self.counterparty.strip():
            raise ValueError("contract ID and counterparty are required")
        if self.contract_type not in {"license", "development", "supply", "services", "government", "other"}:
            raise ValueError("unsupported contract type")
        self.upfront_amount = money(self.upfront_amount)
        if self.signed and not self.executed_document_ref.strip():
            raise ValueError("signed contract requires executed document reference")

    @property
    def milestone_value(self):
        return sum((m.amount for m in self.milestones), ZERO)

    @property
    def completed_milestone_value(self):
        return sum((m.amount for m in self.milestones if m.completed), ZERO)

    @property
    def scheduled_contract_value(self):
        return self.upfront_amount + self.milestone_value


def group_revenue_report(record: CommercialRecord, shares):
    """Return a guarded allocation report; no member payout is authorized by this function."""
    summary = record.revenue_summary()
    if not summary["distribution_allowed"]:
        return {"distribution_allowed": False, "blockers": summary["distribution_blockers"],
                "cash_collected": summary["cash_collected"], "allocations": {}}
    allocations = allocate(record.distributable, shares)
    return {"distribution_allowed": True, "blockers": [],
            "cash_collected": summary["cash_collected"],
            "expenses": summary["expenses"], "reserve": summary["reserve"],
            "distributable": summary["distributable"],
            "allocations": {k: str(v) for k, v in allocations.items()},
            "notice": "Illustrative allocation only; obtain authorized legal/accounting approval before payment."}
