import unittest

from SPIDER_FOUNDRY_GBT_CPU import (
    FourBlockGovernor, M311ControllerState, m311_seb_transition,
    m311_candidate_state, encode_pow_problem_boolean, dsha,
    m311_candidate_accepts,
)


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

    def test_m311_seb_hysteresis_and_multiplier(self):
        initial = M311ControllerState()
        engaged = m311_seb_transition(initial, 588.8, 4.35)
        self.assertEqual(engaged.mode, "high")
        self.assertEqual(engaged.multiplier, 33.5)
        self.assertEqual(engaged.cycle, 1)
        released = m311_seb_transition(engaged, 588.75, 4.35)
        self.assertEqual(released.mode, "low")
        self.assertEqual(released.multiplier, 32.0)
        self.assertEqual(released.cycle, 2)

    def test_m311_candidate_joins_exact_boolean_header_and_controller(self):
        header = bytes(range(80))
        target = (1 << 256) - 1
        header_bits, target_bits = encode_pow_problem_boolean(header, target)
        controller = m311_seb_transition(M311ControllerState(), 14.4, 4.35)
        candidate = m311_candidate_state(header, controller)
        self.assertEqual(candidate["header_bits"], header_bits)
        self.assertEqual(len(candidate["header_bits"]), 640)
        digest = dsha(header)
        self.assertTrue(m311_candidate_accepts(digest, target_bits, candidate))

    def test_m311_rejects_invalid_iho_coordinate(self):
        with self.assertRaises(ValueError):
            m311_seb_transition(M311ControllerState(), 14.4, 4.6)


if __name__ == "__main__":
    unittest.main()
