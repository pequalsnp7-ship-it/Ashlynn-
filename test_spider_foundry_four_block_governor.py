import unittest

from SPIDER_FOUNDRY_GBT_CPU import FourBlockGovernor


class FourBlockGovernorTests(unittest.TestCase):
    def test_stops_after_four_confirmed_acceptances(self):
        governor = FourBlockGovernor()
        self.assertFalse(governor.limit_reached)
        for expected in range(1, 5):
            self.assertTrue(governor.record_result(None))
            self.assertEqual(governor.accepted_blocks, expected)
        self.assertTrue(governor.limit_reached)
        self.assertEqual(governor.submission_attempts, 4)
        with self.assertRaises(RuntimeError):
            governor.record_result(None)

    def test_rejections_and_stale_results_do_not_count(self):
        governor = FourBlockGovernor()
        for result in ("high-hash", "stale-prevblk", "duplicate"):
            self.assertFalse(governor.record_result(result))
        self.assertEqual(governor.accepted_blocks, 0)
        self.assertEqual(governor.submission_attempts, 3)
        for _ in range(4):
            governor.record_result(None)
        self.assertEqual(governor.accepted_blocks, 4)
        self.assertTrue(governor.limit_reached)


if __name__ == "__main__":
    unittest.main()
