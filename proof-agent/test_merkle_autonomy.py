"""Tests for the Merkle-rooted M-311 autonomy coordinator."""
import unittest
from merkle_autonomy import (
    AshlynnAutonomy, BooleanPopulation, DeepNodePruner, MerkleNode, MerkleLedger,
    WorkItem, pareto_survival_order, validate_cnf, verify_sat_witness,
)
from m311_spectral_bridge import (
    CoupledM311State, certify_candidate_eigenspace, decode_assignment,
    encode_assignment, encode_cnf,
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

    def test_assignment_plucker_round_trip_and_klein_invariants(self):
        bits = (False, True, True, False)
        frames = encode_assignment(bits)
        self.assertEqual(bits, decode_assignment(frames))
        self.assertTrue(all(frame.klein_residual == 0 for frame in frames))

    def test_run46_certified_eigenspace_changes_pareto_survival(self):
        # Same exact Run46 smoke fixture: equal clause violations and IHO energy,
        # but candidate A has a strictly stronger certified top-eigenspace bound.
        clauses = [[(0, False), (1, False)], [(1, True)]]
        geometry = CoupledM311State.seed(encode_cnf(2, clauses))
        candidate_a = (False, False)
        candidate_b = (True, False)
        cert_a = certify_candidate_eigenspace(geometry, candidate_a, bits=10)
        cert_b = certify_candidate_eigenspace(geometry, candidate_b, bits=10)
        self.assertIsNotNone(cert_a)
        self.assertIsNotNone(cert_b)
        self.assertEqual(1, sum(not any(
            bits[v] == positive for v, positive in clause) for clause in clauses
            for bits in [candidate_a]))
        self.assertEqual(cert_a.spectral_separation_lower, cert_b.spectral_separation_lower)
        self.assertGreater(cert_a.alignment_lower, cert_b.alignment_lower)
        population = BooleanPopulation(2, [[-1, -2], [2]], 16, 311)
        ranked_a = population._individual(list(candidate_a), geometry)
        ranked_b = population._individual(list(candidate_b), geometry)
        self.assertEqual(ranked_a.violations, ranked_b.violations)
        self.assertEqual(ranked_a.coupling_energy, ranked_b.coupling_energy)
        self.assertLess(ranked_a.rank_key, ranked_b.rank_key)
        self.assertIs(pareto_survival_order([ranked_b, ranked_a])[0], ranked_a)

    def test_population_geometry_is_mutated_and_remains_plucker_valid(self):
        population = BooleanPopulation(2, [[-1, -2], [2]], 16, 311)
        self.assertTrue(population.source_geometry.invariant_report())
        for member in population.members:
            self.assertTrue(member.geometry.invariant_report())
            self.assertEqual(tuple(member.bits), decode_assignment(member.assignment_frames))

    def test_spectral_certificate_is_candidate_specific_and_fail_closed(self):
        clauses = [[(0, False), (1, False)], [(1, True)]]
        geometry = CoupledM311State.seed(encode_cnf(2, clauses))
        a = certify_candidate_eigenspace(geometry, (False, False), bits=10)
        b = certify_candidate_eigenspace(geometry, (True, False), bits=10)
        self.assertIsNotNone(a)
        self.assertIsNotNone(b)
        self.assertEqual(a.matrix_sha256, b.matrix_sha256)
        self.assertNotEqual(a.alignment_lower, b.alignment_lower)
        empty = CoupledM311State.seed(encode_cnf(2, []))
        self.assertIsNone(certify_candidate_eigenspace(empty, (False, False), bits=10))

    def test_genetic_offspring_expansion_applies_deep_node_pruning(self):
        population = BooleanPopulation(2, [[-1, -2], [2]], 16, 311)
        pruner = DeepNodePruner()
        # Seed both possible one-variable prefixes as already explored branches.
        for value in (False, True):
            state = {"assignment": {"1": value}}
            node = MerkleNode(DeepNodePruner.commitment(1, state, None), 1, state, None)
            pruned, proof = pruner.inspect(node, 2, [])
            self.assertFalse(pruned)
        best = population.evolve(pruner)
        self.assertIsNotNone(best)
        self.assertGreater(len(population.last_prune_proofs), 0)
        self.assertTrue(all(p["kind"] == "EXACT_DUPLICATE_STATE"
                            for p in population.last_prune_proofs))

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
        bad_state = {"assignment": {"1": False, "2": False}}
        bad_hash = DeepNodePruner.commitment(1, bad_state, None)
        bad = MerkleNode(bad_hash, 1, bad_state, None)
        pruned, proof = pruner.inspect(bad, 2, clauses)
        self.assertTrue(pruned)
        self.assertEqual("FALSIFIED_CLAUSE", proof["kind"])
        forged = MerkleNode("a" * 64, 1, bad_state, None)
        with self.assertRaises(ValueError):
            pruner.inspect(forged, 2, clauses)
        duplicate, duplicate_proof = pruner.inspect(bad, 2, clauses)
        self.assertTrue(duplicate)
        self.assertEqual("EXACT_DUPLICATE_STATE", duplicate_proof["kind"])

    def test_low_fitness_is_not_a_pruning_rule(self):
        pruner = DeepNodePruner()
        state = {"assignment": {"1": False}}
        node = MerkleNode(DeepNodePruner.commitment(0, state, None), 0, state, None)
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
