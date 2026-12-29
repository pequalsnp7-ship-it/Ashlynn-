"""Tests for the Merkle-rooted M-311 autonomy coordinator."""
import unittest

from merkle_autonomy import (
    AshlynnAutonomy, DeepNodePruner, MerkleNode, MerkleLedger,
    WorkItem, validate_cnf, verify_sat_witness,
)


class MerkleAutonomyTests(unittest.TestCase):
    def test_merkle_root_changes_when_event_is_appended(self):
        ledger = MerkleLedger()
        empty = ledger.root
        ledger.append("A", {"x": 1})
        first = ledger.root
        ledger.append("B", {"x": 2})
        self.assertNotEqual(empty, first)
        self.assertNotEqual(first, ledger.root)
        self.assertEqual(64, len(ledger.root))
        proof = ledger.inclusion_proof(0)
        self.assertTrue(ledger.verify_inclusion(proof["leaf_hash"], proof, ledger.root))

    def test_sat_witness_is_independently_checked(self):
        formula = {"variables": 2, "clauses": [[1, 2], [-1, 2]]}
        self.assertTrue(verify_sat_witness(2, formula["clauses"], [False, True]))
        self.assertFalse(verify_sat_witness(2, formula["clauses"], [False, False]))

    def test_population_never_claims_unsat_when_budget_expires(self):
        # This instance is UNSAT, but a bounded heuristic run cannot certify that.
        formula = {"variables": 1, "clauses": [[1], [-1]]}
        engine = AshlynnAutonomy(lanes=100)
        result = engine.solve_sat(formula, generations=2, population=16, seed=7)
        self.assertEqual("UNKNOWN", result["status"])
        self.assertNotIn("UNSAT", result["status"])

    def test_sat_witness_artifact_is_merkle_committed(self):
        formula = {"variables": 1, "clauses": [[1]]}
        engine = AshlynnAutonomy(lanes=100)
        result = engine.solve_sat(formula, generations=5, population=16, seed=311)
        self.assertEqual("SAT", result["status"])
        self.assertEqual(100, result["active_lanes"])
        self.assertTrue(result["artifact"]["verified"])
        self.assertEqual(64, len(result["artifact_sha256"]))
        self.assertEqual(64, len(result["merkle_root"]))

    def test_deep_pruner_only_uses_explicit_sound_reasons(self):
        pruner = DeepNodePruner()
        clauses = [[1, 2]]
        bad = MerkleNode("a" * 64, 1, {"assignment": {"1": False, "2": False}}, None)
        pruned, proof = pruner.inspect(bad, 2, clauses)
        self.assertTrue(pruned)
        self.assertEqual("FALSIFIED_CLAUSE", proof["kind"])
        duplicate, duplicate_proof = pruner.inspect(bad, 1, clauses)
        self.assertTrue(duplicate)
        self.assertEqual("EXACT_DUPLICATE_STATE", duplicate_proof["kind"])

    def test_low_fitness_is_not_a_pruning_rule(self):
        pruner = DeepNodePruner()
        node = MerkleNode("b" * 64, 0, {"assignment": {"1": False}}, None)
        pruned, proof = pruner.inspect(node, 1, [[1, 2]])
        self.assertFalse(pruned)
        self.assertIsNone(proof)

    def test_lane_count_is_bounded_to_one_hundred(self):
        self.assertEqual(100, AshlynnAutonomy(lanes=10_000).lanes)
        self.assertEqual(1, AshlynnAutonomy(lanes=0).lanes)

    def test_invalid_cnf_rejected(self):
        with self.assertRaises(ValueError):
            validate_cnf({"variables": 1, "clauses": [[0]]})

    def test_work_item_round_trip_recorded(self):
        engine = AshlynnAutonomy()
        engine.add(WorkItem("btc-sha256d", "bitcoin", "SHA-256d proof", {"target": "M311_Bitcoin"}))
        exported = engine.save()
        self.assertEqual(2, len(exported["merkle_ledger"]["records"]))
        self.assertEqual("ENGINE_CREATED", exported["merkle_ledger"]["records"][0]["kind"])
        self.assertEqual("WORK_QUEUED", exported["merkle_ledger"]["records"][1]["kind"])


if __name__ == "__main__":
    unittest.main()
