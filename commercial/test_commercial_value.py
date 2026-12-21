import unittest
from decimal import Decimal as D
from commercial_value import CommercialRecord, Commitment, CommitmentStatus, Receipt, Expense, allocate


def ready_record():
    return CommercialRecord(
        invention_id="ASH-MAT-001", title="Illustrative electrolyte candidate",
        customer_problem="High cost and limited lifetime of current electrolyte",
        quantified_benefit="Target 15% lower lifecycle cost; unverified target",
        validation_evidence=["validation-report-placeholder"],
        ownership_parties=["Group"], ownership_cleared=True,
        third_party_rights_reviewed=True, group_agreement_signed=True,
        buyer_or_licensee="Example industrial customer", proposed_price=D("100000"),
    )


class CommercialValueTests(unittest.TestCase):
    def test_projected_and_signed_commitments_are_not_cash(self):
        r = ready_record()
        r.commitments += [Commitment(D("40000"), CommitmentStatus.PROPOSED),
                          Commitment(D("30000"), CommitmentStatus.SIGNED, "contract-001")]
        self.assertEqual(r.projected_commitments, D("70000.00"))
        self.assertEqual(r.signed_commitments, D("30000.00"))
        self.assertEqual(r.cash_collected, D("0.00"))

    def test_only_cleared_receipts_count(self):
        r = ready_record()
        r.receipts += [Receipt(D("25000"), "bank-proof-1", True),
                       Receipt(D("5000"), "pending-transfer", False)]
        self.assertEqual(r.cash_collected, D("25000.00"))

    def test_revenue_waterfall_example(self):
        r = ready_record()
        r.receipts.append(Receipt(D("100000"), "bank-proof", True))
        r.expenses += [Expense(D("10000"), "third-party", "invoice-1"),
                       Expense(D("5000"), "deal-cost", "invoice-2")]
        self.assertEqual(r.net_before_reserve, D("85000.00"))
        self.assertEqual(r.reserve_amount, D("17000.00"))
        self.assertEqual(r.distributable, D("68000.00"))
        self.assertEqual(r.revenue_summary()["distributable"], "68000.00")

    def test_ownership_blocks_distribution(self):
        r = ready_record()
        r.ownership_cleared = False
        r.receipts.append(Receipt(D("100"), "bank-proof", True))
        summary = r.revenue_summary()
        self.assertFalse(summary["distribution_allowed"])
        self.assertEqual(summary["distributable"], "0.00")
        self.assertIn("ownership clearance not confirmed", summary["distribution_blockers"])

    def test_unsigned_group_agreement_blocks_distribution(self):
        r = ready_record()
        r.group_agreement_signed = False
        self.assertFalse(r.distribution_status()[0])

    def test_partial_payment_counts_only_received_amount(self):
        r = ready_record()
        r.commitments.append(Commitment(D("100000"), CommitmentStatus.SIGNED, "contract-2"))
        r.receipts.append(Receipt(D("12500"), "bank-proof-partial", True))
        self.assertEqual(r.signed_commitments, D("100000.00"))
        self.assertEqual(r.cash_collected, D("12500.00"))

    def test_negative_amount_rejected(self):
        with self.assertRaises(ValueError):
            Receipt(D("-1"), "proof", True)

    def test_invalid_reserve_rate_rejected(self):
        with self.assertRaises(ValueError):
            CommercialRecord("id", "title", reserve_rate=D("1.01"))

    def test_cleared_receipt_requires_evidence(self):
        with self.assertRaises(ValueError):
            Receipt(D("1"), "", True)

    def test_share_allocation_sums_exactly(self):
        out = allocate(D("68000"), {"member-a": D("0.60"), "member-b": D("0.40")})
        self.assertEqual(sum(out.values()), D("68000.00"))
        self.assertEqual(out["member-a"], D("40800.00"))
        self.assertEqual(out["member-b"], D("27200.00"))

    def test_bad_share_total_rejected(self):
        with self.assertRaises(ValueError):
            allocate(D("100"), {"a": D("0.6"), "b": D("0.3")})

    def test_completion_requires_validation_and_buyer(self):
        r = CommercialRecord("x", "y")
        complete, blockers = r.commercial_completion_status()
        self.assertFalse(complete)
        self.assertIn("validation evidence missing", blockers)
        self.assertIn("buyer or licensee not identified", blockers)


    def test_royalty_calculation_and_cap(self):
        from commercial_value import RoyaltyTerms
        terms = RoyaltyTerms(D("0.05"), basis="net_sales", cap=D("1000"))
        self.assertEqual(terms.calculate(D("10000")), D("500.00"))
        self.assertEqual(terms.calculate(D("20000"), previously_paid=D("800")), D("200.00"))

    def test_royalty_rate_and_basis_validation(self):
        from commercial_value import RoyaltyTerms
        with self.assertRaises(ValueError):
            RoyaltyTerms(D("1.2"))
        with self.assertRaises(ValueError):
            RoyaltyTerms(D("0.05"), basis="undefined")

    def test_completed_milestone_requires_evidence(self):
        from commercial_value import Milestone
        with self.assertRaises(ValueError):
            Milestone("M1", "Prototype accepted", D("5000"), completed=True)

    def test_contract_requires_executed_document_when_signed(self):
        from commercial_value import ContractRecord
        with self.assertRaises(ValueError):
            ContractRecord("C1", "Buyer", "license", signed=True)

    def test_contract_value_and_milestone_status(self):
        from commercial_value import ContractRecord, Milestone, RoyaltyTerms
        c = ContractRecord(
            "C-1", "Example licensee", "license",
            upfront_amount=D("10000"),
            milestones=[
                Milestone("M1", "Design validation", D("5000"), completed=True,
                          completion_evidence_ref="acceptance-report"),
                Milestone("M2", "Production qualification", D("15000")),
            ],
            royalty_terms=RoyaltyTerms(D("0.04")),
            signed=True, executed_document_ref="executed-license.pdf",
        )
        self.assertEqual(c.scheduled_contract_value, D("30000.00"))
        self.assertEqual(c.completed_milestone_value, D("5000.00"))

    def test_group_report_blocks_without_clearance(self):
        from commercial_value import group_revenue_report
        r = ready_record()
        r.ownership_cleared = False
        r.receipts.append(Receipt(D("1000"), "receipt-1", True))
        report = group_revenue_report(r, {"member-a": D("1")})
        self.assertFalse(report["distribution_allowed"])
        self.assertEqual(report["allocations"], {})

    def test_group_report_allocates_only_after_all_gates(self):
        from commercial_value import group_revenue_report
        r = ready_record()
        r.receipts.append(Receipt(D("1000"), "receipt-1", True))
        report = group_revenue_report(r, {"member-a": D("0.6"), "member-b": D("0.4")})
        self.assertTrue(report["distribution_allowed"])
        self.assertEqual(sum(D(v) for v in report["allocations"].values()), D("800.00"))


if __name__ == "__main__":
    unittest.main(verbosity=2)
