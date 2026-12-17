import importlib.util
import tempfile
import unittest
import sys
from pathlib import Path

MODULE_PATH = Path(__file__).with_name("m311_energy_benchmark.py")
SPEC = importlib.util.spec_from_file_location("m311_energy_benchmark", MODULE_PATH)
bench = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(bench)

class BenchmarkHarnessTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.cnf = Path(self.tmp.name) / "tiny.cnf"
        self.cnf.write_text("c tiny test\np cnf 3 2\n1 -2 0\n2 3 0\n")

    def tearDown(self):
        self.tmp.cleanup()

    def test_valid_sat_witness(self):
        ok, detail = bench.verify_model(self.cnf, {1, 2, 3})
        self.assertTrue(ok, detail)

    def test_incomplete_sat_witness_rejected(self):
        ok, detail = bench.verify_model(self.cnf, {1, 2})
        self.assertFalse(ok)
        self.assertIn("does not assign every declared variable", detail)

    def test_invalid_sat_witness(self):
        ok, detail = bench.verify_model(self.cnf, {-1, -2, -3})
        self.assertFalse(ok)
        self.assertIn("clause 2", detail)

    def test_contradictory_model_rejected(self):
        ok, detail = bench.verify_model(self.cnf, {1, -1, 2})
        self.assertFalse(ok)
        self.assertIn("both polarities", detail)

    def test_status_and_model_parsing(self):
        status, model, saw_model = bench.parse_output("s SATISFIABLE\nv 1 -2 3 0\n")
        self.assertEqual(status, "SATISFIABLE")
        self.assertEqual(model, {1, -2, 3})
        self.assertTrue(saw_model)

    def test_stale_certificate_is_cleared(self):
        proof = Path(self.tmp.name) / "solver.drat"
        proof.write_text("stale certificate")
        bench.clear_proof_certificate(proof)
        self.assertFalse(proof.exists())

    def test_run_one_cannot_reuse_stale_unsat_certificate(self):
        proof = Path(self.tmp.name) / "solver.drat"
        proof.write_text("certificate from an earlier invocation")
        solver = Path(self.tmp.name) / "fake_unsat_solver.py"
        solver.write_text(f"#!{sys.executable}\\nprint('s UNSATISFIABLE')\\n")
        solver.chmod(0o755)
        row = bench.run_one(
            "fake-unsat", f"{solver} {{instance}}", self.cnf, 5.0,
            proof, "drat-trim {instance} {proof}"
        )
        self.assertEqual(row["verification"], "unsat_solver_report_only")
        self.assertFalse(proof.exists())

    def test_unsat_requires_nonempty_certificate_and_checker_input(self):
        proof = Path(self.tmp.name) / "solver.drat"
        ok, detail = bench.unsat_proof_preflight(proof, "drat-trim {instance} {proof}")
        self.assertFalse(ok)
        self.assertIn("nonempty proof", detail)
        proof.write_text("1 0\n")
        ok, detail = bench.unsat_proof_preflight(proof, "drat-trim {instance} {proof}")
        self.assertTrue(ok, detail)
        ok, detail = bench.unsat_proof_preflight(proof, "drat-trim {instance}")
        self.assertFalse(ok)
        self.assertIn("consume", detail)

    def test_declared_clause_count_checked(self):
        self.cnf.write_text("p cnf 3 3\n1 0\n")
        with self.assertRaises(ValueError):
            bench.parse_dimacs(self.cnf)

if __name__ == "__main__":
    unittest.main()
