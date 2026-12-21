# Ashlynn NSIS Commercial Value Module (prototype)

This branch adds a standalone Python standard-library commercial evidence ledger.
It is deliberately separate from the M-311 scientific/proof workbench: commercial
status does not establish a scientific result, patentability, ownership, or revenue.

## Run tests

From this directory:

```bash
python -m unittest -v
```

## Use

```python
from decimal import Decimal
from commercial_value import (
    CommercialRecord, Commitment, CommitmentStatus, Receipt, Expense, allocate,
)

record = CommercialRecord(
    invention_id="ASH-MAT-001",
    title="Material candidate",
    customer_problem="Customer's documented problem",
    quantified_benefit="Measured benefit with a cited validation report",
    validation_evidence=["report-id"],
    ownership_parties=["Named rights holders"],
    ownership_cleared=True,
    third_party_rights_reviewed=True,
    group_agreement_signed=True,
    buyer_or_licensee="Named prospective licensee",
    proposed_price=Decimal("100000"),
)
record.commitments.append(
    Commitment(Decimal("50000"), CommitmentStatus.SIGNED, "executed-contract-id")
)
record.receipts.append(Receipt(Decimal("10000"), "bank-evidence-id", True))
record.expenses.append(Expense(Decimal("500"), "transaction cost", "invoice-id"))
print(record.revenue_summary())
```

## Controls

- Proposed and signed commitments are reported separately and never counted as cash.
- Only cleared receipts with evidence references count as cash collected.
- The waterfall subtracts recorded expenses, then applies the configured reserve.
- Distribution is blocked until ownership parties, ownership clearance, third-party
  rights review, and a signed group distribution agreement are recorded.
- Member allocation requires explicit shares totaling exactly 100%.
- Completion requires a customer problem, quantified benefit, validation evidence,
  rights review, an identified buyer/licensee, and a price or signed commitment.

## Important limitations

This is a prototype ledger, not a production accounting system. It has no bank,
contract, patent-office, CRM, MatterGen, or MatterSim integrations. Receipt
clearance and ownership flags are assertions entered by an authorized operator;
they are not independently verified by this code. Use qualified legal/accounting
review before relying on ownership, tax, royalty, or distribution decisions.
