import unittest
import app
from benchmark_sat import make_planted_3sat

class BenchmarkTests(unittest.TestCase):
    def test_planted_formula_is_3sat_and_satisfied(self):
        formula, assignment = make_planted_3sat(12, seed=7)
        self.assertTrue(formula["clauses"])
        self.assertTrue(all(len(c) == 3 and len({abs(x) for x in c}) == 3 for c in formula["clauses"]))
        self.assertTrue(app.verify(formula["clauses"], assignment))

    def test_benchmark_mode_never_uses_exhaustive_fallback(self):
        app.stop.clear()
        app.run({"variables": 1, "clauses": [[1], [-1]]}, popn=8, seed=1, allow_exhaustive=False)
        self.assertEqual(app.S["result"], "UNKNOWN")
        self.assertFalse(app.S["fallback_used"])
        self.assertIsNone(app.S["proof"])

if __name__ == "__main__":
    unittest.main()
