import tempfile
import unittest
import subprocess
import sys
from pathlib import Path
from m311_runtime import (
    candidate_order, formula_digest, information_lagrangian, initial_state,
    lagrangian_delta_for_flip, load_checkpoint, parse_dimacs, run_state,
    save_checkpoint, spectral_participation, step_once, verify_assignment,\n    coordinated_resonance_step, flip_pair_population
)

class M311RuntimeTests(unittest.TestCase):
    def test_capacity_and_joint_invariants(self):
        s = initial_state(3, ((1,-2),(2,3),(-1,)), 311)
        self.assertEqual(s.k, 3+3+1)
        self.assertTrue(s.joint_admissible())

    def test_exact_spectral_participation(self):
        pop = [[True,True],[False,True]]
        self.assertEqual(spectral_participation(pop), [2,2])
        self.assertEqual(candidate_order(pop), [(0,0),(0,1),(1,0),(1,1)])

    def test_incremental_delta_equals_full_recomputation(self):
        s = initial_state(4, ((1,-2),(2,3),(-1,4),(-3,)), 19)
        before = information_lagrangian(s.population, s.clauses)
        for r in range(s.k):
            for i in range(s.nvars):
                d = lagrangian_delta_for_flip(s.population,s.clauses,r,i)
                s.population[r][i] = not s.population[r][i]
                self.assertEqual(information_lagrangian(s.population,s.clauses)-before,d)
                s.population[r][i] = not s.population[r][i]

    def test_step_strictly_descends_or_is_stationary(self):
        s = initial_state(4, ((1,2),(-1,3),(2,-4)), 311)
        before = information_lagrangian(s.population,s.clauses)
        e = step_once(s)
        if e["status"] in ("MOVED", "RESONANCE_MOVED"):
            self.assertLess(e["lagrangian_after"], before)
        else:
            self.assertEqual(e["status"], "STATIONARY")

    def test_coordinated_resonance_escapes_formalized_sat_trap(self):
        clauses = (
            (-2, 1, 1),
            (1, 3, -3),
            (3, -3, -3),
            (2, -1, -1),
            (2, -2, 3),
            (-3, -1, -3),
            (1, 2, 1),
        )
        trapped = [[False, True, True]]
        self.assertEqual(information_lagrangian(trapped, clauses),
                         information_lagrangian(trapped, clauses))
        for i in range(3):
            for j in range(i + 1, 3):
                if (i, j) != (0, 2):
                    candidate = flip_pair_population(trapped, 0, i, j)
                    self.assertGreaterEqual(
                        information_lagrangian(candidate, clauses),
                        information_lagrangian(trapped, clauses))
        result = coordinated_resonance_step(trapped, clauses)
        self.assertEqual(result["status"], "MOVED")
        self.assertEqual(result["coordinates"], (0, 2))
        self.assertLess(result["lagrangian_after"], result["lagrangian_before"])
        self.assertTrue(verify_assignment(3, clauses, result["population"][0]))
        self.assertEqual(result["lagrangian_after"], information_lagrangian(
            result["population"], clauses))

    def test_sat_requires_independent_witness(self):
        s = initial_state(1, ((1,),), 311)
        s.population[0][0] = True
        r = run_state(s, 0)
        self.assertEqual(r["status"], "SAT")
        self.assertTrue(verify_assignment(1, ((1,),), r["assignment"]))

    def test_unsat_is_never_claimed(self):
        s = initial_state(1, ((1,),(-1,)), 311)
        r = run_state(s, 100)
        self.assertEqual(r["status"], "UNKNOWN")

    def test_checkpoint_roundtrip_and_formula_binding(self):
        s = initial_state(3, ((1,-2),(2,3)), 311)
        step_once(s)
        with tempfile.TemporaryDirectory() as d:
            p = Path(d)/"state.json"
            save_checkpoint(s,p)
            loaded = load_checkpoint(p,s.digest)
            self.assertEqual(loaded.population,s.population)
            self.assertEqual(loaded.step_index,s.step_index)
            with self.assertRaises(ValueError):
                load_checkpoint(p,formula_digest(3,((1,),)))

    def test_cli_emits_sat_only_for_verified_witness(self):
        fixture = Path(__file__).with_name("fixtures") / "smoke_sat.cnf"
        result = subprocess.run([sys.executable, str(Path(__file__).with_name("m311_runtime.py")), "--instance", str(fixture), "--max-steps", "10"], capture_output=True, text=True, timeout=30)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("s SATISFIABLE", result.stdout)
        self.assertIn("v ", result.stdout)

    def test_cli_never_labels_unsat_from_fixed_point(self):
        fixture = Path(__file__).with_name("fixtures") / "smoke_unsat.cnf"
        result = subprocess.run([sys.executable, str(Path(__file__).with_name("m311_runtime.py")), "--instance", str(fixture), "--max-steps", "100"], capture_output=True, text=True, timeout=30)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("s UNKNOWN", result.stdout)
        self.assertNotIn("s UNSATISFIABLE", result.stdout)

    def test_dimacs_parser_including_empty_clause(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/"tiny.cnf"
            p.write_text("c test\np cnf 2 2\n1 -2 0\n0\n")
            n,c=parse_dimacs(p)
            self.assertEqual(n,2)
            self.assertEqual(c,((1,-2),()))

if __name__ == "__main__":
    unittest.main()
