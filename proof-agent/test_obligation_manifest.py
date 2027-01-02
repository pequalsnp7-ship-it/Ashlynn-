import unittest

from lean_worker_pool import pool
from proof_obligations import PROOF_OBLIGATIONS


class ProofObligationManifestTests(unittest.TestCase):
    def test_all_universal_three_sat_obligations_are_submitted_open(self):
        submitted = pool.snapshot()["open_obligations"]
        self.assertEqual(
            {item["id"] for item in submitted},
            {item["id"] for item in PROOF_OBLIGATIONS},
        )
        self.assertTrue(all(item["status"] == "OPEN" for item in submitted))
        self.assertEqual(len(submitted), 11)


if __name__ == "__main__":
    unittest.main()
