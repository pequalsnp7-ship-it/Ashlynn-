import unittest

from verify_m311_kernel_axioms import parse_reports, verify


class LeanAxiomParserTests(unittest.TestCase):
    def test_parses_empty_axiom_list(self):
        reports = parse_reports("M311.example depends on axioms: []")
        self.assertEqual(reports, [("M311.example", set())])

    def test_parses_allowlisted_axioms(self):
        log = (
            "M311.one depends on axioms: [propext, Classical.choice]\n"
            "M311.two depends on axioms: [Quot.sound]"
        )
        verify(log, expected_reports=2)

    def test_rejects_non_allowlisted_axiom(self):
        with self.assertRaisesRegex(ValueError, "Non-allowlisted"):
            verify("M311.bad depends on axioms: [sorryAx, propext]")

    def test_rejects_malformed_report_instead_of_ignoring_it(self):
        with self.assertRaisesRegex(ValueError, "Malformed"):
            parse_reports("M311.bad depends on axioms: [propext")

    def test_rejects_missing_reports(self):
        with self.assertRaisesRegex(ValueError, "No Lean"):
            verify("Lean output without axiom report")

    def test_enforces_expected_report_count(self):
        with self.assertRaisesRegex(ValueError, "Expected 2"):
            verify("M311.one depends on axioms: []", expected_reports=2)


if __name__ == "__main__":
    unittest.main()
