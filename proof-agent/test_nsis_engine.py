import unittest

from nsis_engine import solve_nsis, sat, validate_formula


class NSISEngineTests(unittest.TestCase):
    def test_sat_witness_is_independently_verified(self):
        formula = {"variables": 3, "clauses": [[1, 2], [-1, 3], [-2, -3]]}
        result = solve_nsis(formula, lane_count=12, population_per_lane=8, generations=20)
        self.assertEqual(result["status"], "SAT")
        self.assertTrue(result["proof"]["independently_verified"])
        assignment = [bool(value) for value in result["proof"]["assignment"]]
        self.assertTrue(sat(formula, assignment))

    def test_unsat_uses_complete_exhaustive_certificate(self):
        formula = {"variables": 2, "clauses": [[1], [-1]]}
        result = solve_nsis(formula, lane_count=12, population_per_lane=8, generations=20)
        self.assertEqual(result["status"], "UNSAT")
        self.assertEqual(result["proof"]["assignments_checked"], 4)
        self.assertTrue(result["proof"]["complete"])
        self.assertFalse(result["heuristic"])

    def test_invalid_formula_is_rejected(self):
        with self.assertRaises(ValueError):
            validate_formula({"variables": 1, "clauses": [[0]]})

    def test_lane_count_is_capped_at_1000(self):
        formula = {"variables": 1, "clauses": [[1]]}
        result = solve_nsis(formula, lane_count=5000, population_per_lane=8, generations=2)
        self.assertLessEqual(result["lane_count"], 1000)


if __name__ == "__main__":
    unittest.main()
