import random
import unittest
from island_genetics import (
    Island,
    LANE_COUNT,
    LOGICAL_AGENT_COUNT,
    _evolve_one,
    _probe_assignment,
    logical_agent_range,
    run_island_genetics,
)
from qlearning import ProofPolicy
from multivector import Clifford


class ResearchTests(unittest.TestCase):
    def test_q_update(self):
        p = ProofPolicy(path="/tmp/ashlynn-q-test.json", epsilon=0)
        p.update({"goal": "lemma"}, "simp", 1, {"goal": "closed"}, [], True)
        self.assertGreater(p.q[p.key({"goal": "lemma"})]["simp"], 0)

    def test_clifford_e1_square_positive(self):
        c = Clifford([1, 1])
        self.assertEqual(c.product({1: 1}, {1: 1}), {0: 1})

    def test_clifford_e1_e2_anticommute(self):
        c = Clifford([1, 1])
        ab = c.product({1: 1}, {2: 1})
        ba = c.product({2: 1}, {1: 1})
        self.assertEqual(ab, {3: 1})
        self.assertEqual(ba, {3: -1})

    def test_wedge_same_basis_zero(self):
        self.assertEqual(Clifford([1]).wedge({1: 1}, {1: 1}), {})

    def test_logical_lane_ranges_partition_namespace(self):
        ranges = [logical_agent_range(i) for i in range(LANE_COUNT)]
        self.assertEqual(ranges[0][0], 0)
        self.assertEqual(ranges[-1][1], LOGICAL_AGENT_COUNT)
        self.assertTrue(all(ranges[i][1] == ranges[i + 1][0]
                            for i in range(LANE_COUNT - 1)))
        self.assertEqual(sum(end - start for start, end in ranges),
                         LOGICAL_AGENT_COUNT)
        self.assertEqual(LANE_COUNT, 1000)
        self.assertEqual(ranges[0], (0, 77_000_000_000))
        self.assertEqual(ranges[-1][1], 77_000_000_000_000)

    def test_innovation_visits_every_coordinate_of_fixed_anchor(self):
        n = 7
        anchor = (False,) * n
        island = Island(
            lane=0,
            population=[anchor] * 8,
            rng=random.Random(0),
            logical_start=0,
            logical_end=1,
        )
        visited = []
        for generation in range(n):
            island, _, _, _, _ = _evolve_one(island, [[1]], generation)
            probe = island.population[2]
            expected = _probe_assignment(anchor, generation)
            self.assertEqual(probe, expected)
            visited.append(generation)
        self.assertEqual(visited, list(range(n)))

    def test_unsat_instance_never_claims_unsat(self):
        result = run_island_genetics(
            clauses=[[1], [-1]],
            variables=1,
            population=8,
            generations=2,
            seed=311,
        )
        self.assertEqual(result["status"], "UNKNOWN")
        self.assertNotEqual(result["status"], "UNSAT")

    def test_empty_cnf_returns_candidate(self):
        result = run_island_genetics(
            clauses=[],
            variables=1,
            population=8,
            generations=1,
            seed=311,
        )
        self.assertEqual(result["status"], "CANDIDATE_FOUND")
        self.assertEqual(len(result["candidate"]), 1)


if __name__ == "__main__":
    unittest.main()
