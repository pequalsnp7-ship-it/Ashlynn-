"""Regression tests for the 100-lane M-311 genetic population engine."""
import unittest

from island_genetics import (
    LANE_COUNT,
    LOGICAL_AGENT_COUNT,
    logical_agent_range,
    run_island_genetics,
)


class IslandGeneticsTests(unittest.TestCase):
    def test_all_100_lanes_partition_77_trillion_logical_ids(self):
        ranges = [logical_agent_range(i) for i in range(LANE_COUNT)]
        self.assertEqual(ranges[0][0], 0)
        self.assertEqual(ranges[-1][1], LOGICAL_AGENT_COUNT)
        self.assertTrue(all(a[1] == b[0] for a, b in zip(ranges, ranges[1:])))
        self.assertEqual(sum(end - start for start, end in ranges), LOGICAL_AGENT_COUNT)
        self.assertEqual(LOGICAL_AGENT_COUNT // LANE_COUNT, 770_000_000_000)

    def test_genetic_engine_finds_and_returns_candidate_for_independent_check(self):
        result = run_island_genetics([[1]], variables=1, population=128,
                                     seed=311, generations=3)
        self.assertEqual(result["lanes_used"], 100)
        self.assertEqual(result["logical_agents_addressable"], 77_000_000_000_000)
        self.assertEqual(result["status"], "CANDIDATE_FOUND")
        self.assertEqual(result["candidate"], [True])

    def test_failure_to_find_witness_is_unknown_not_unsat(self):
        result = run_island_genetics([[1], [-1]], variables=1, population=128,
                                     seed=311, generations=2)
        self.assertEqual(result["status"], "UNKNOWN")
        self.assertIsNone(result.get("unsat_certificate"))


if __name__ == "__main__":
    unittest.main()
