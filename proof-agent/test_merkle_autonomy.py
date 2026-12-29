"""Tests for the Merkle-rooted M-311 autonomy coordinator."""
import unittest
from fractions import Fraction

from merkle_autonomy import (
    AshlynnAutonomy, BooleanPopulation, DeepNodePruner, MerkleNode, MerkleLedger,
    WorkItem, boolean_plucker_projection, m311_spectral_participation,
    validate_cnf, verify_sat_witness,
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

    def test_boolean_projection_is_exact_klein_feature_and_spectral_score(self):
        profile = {"eigenvalue": [2, 3], "eigenspace_dimension": 2,
                   "eigenvector": [[1, 1], [0, 1], [0, 1], [0, 1]]}
        zero = [False] * 8
        e12 = [True, False, False, False, False, True, False, False]
        self.assertEqual((0, 0, 0, 0, 0, 0), boolean_plucker_projection(zero))
        self.assertEqual((1, 0, 0, 0, 0, 0), boolean_plucker_projection(e12))
        self.assertEqual(Fraction(8, 3), m311_spectral_participation(zero, profile))
        self.assertEqual(Fraction(16, 3), m311_spectral_participation(e12, profile))

    def test_spectral_participation_changes_population_selection(self):
        profile = {"eigenvalue": [1, 1], "eigenspace_dimension": 1,
                   "eigenvector": [[1, 1], [0, 1], [0, 1], [0, 1]]}
        population = BooleanPopulation(8, [], 16, 311,
            evaluator=lambda bits: m311_spectral_participation(bits, profile))
        low = population._individual([False] * 8)
        high = population._individual([True, False, False, False, False, True, False, False])
        self.assertGreater(high.spectral_score, low.spectral_score)
        self.assertGreater(population.rank_key(high), population.rank_key(low))

    def test_spectral_metadata_does_not_change_cnf_identity(self):
        profile = {"eigenvalue": [1, 2], "eigenspace_dimension": 1,
                   "eigenvector": [[1, 1], [0, 1], [0, 1], [0, 1]]}
        formula = {"variables": 8, "clauses": [[1, -2]]}
        plain = AshlynnAutonomy(lanes=1).solve_sat(
            formula, generations=2, population=16, seed=311)
        ranked = AshlynnAutonomy(lanes=1).solve_sat(
            {**formula, "m311_spectral": profile},
            generations=2, population=16, seed=311, spectral_profile=profile)
        self.assertEqual(plain["artifact"]["cnf_sha256"], ranked["artifact"]["cnf_sha256"])

    def test_campaign_records_spectral_ranking_as_active(self):
        profile = {"eigenvalue": [1, 2], "eigenspace_dimension": 3,
                   "eigenvector": [[1, 1], [0, 1], [0, 1], [0, 1]]}
        engine = AshlynnAutonomy(lanes=100)
        result = engine.solve_sat({"variables": 8, "clauses": []},
            generations=2, population=16, seed=311, spectral_profile=profile)
        self.assertEqual("SAT", result["status"])
        self.assertTrue(result["artifact"]["spectral_ranking_active"])
        self.assertEqual(64, len(result["artifact"]["spectral_profile_sha256"]))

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
