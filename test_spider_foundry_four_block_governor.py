import unittest

from SPIDER_FOUNDRY_GBT_CPU import (
    FourBlockGovernor, M311ControllerState, m311_seb_transition,
    m311_candidate_state, encode_pow_problem_boolean, dsha,
    m311_candidate_accepts,
)
from M311_Bitcoin_Runtime_Integration import (
    LOGICAL_AGENT_COUNT, logical_agent_owner, nonce_multivector,
    decode_nonce_multivector, feedback_batch_size, scan_nonce_batch,\n    P_STAR, IHO_REFERENCE_RATIO, encode_m311_header,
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

    def test_exact_rational_seb_boundaries(self):
        engaged = m311_seb_transition(M311ControllerState(), "588.8", "4.35")
        self.assertEqual(engaged.frequency.numerator, 2944)
        self.assertEqual(engaged.frequency.denominator, 5)
        released = m311_seb_transition(engaged, "588.75", "4.35")
        self.assertEqual(released.mode, "low")

    def test_77_trillion_population_is_indexed_and_lane_bounded(self):
        self.assertEqual(LOGICAL_AGENT_COUNT, 77_000_000_000_000)
        self.assertEqual(logical_agent_owner(LOGICAL_AGENT_COUNT - 1, 1000), 999)
        with self.assertRaises(ValueError):
            logical_agent_owner(LOGICAL_AGENT_COUNT, 1000)

    def test_p_star_residue_projection_is_exact_and_bounded(self):
        header = bytes(range(80))
        bits, residue = encode_m311_header(header)
        self.assertEqual(len(bits), 640)
        self.assertEqual(residue, int.from_bytes(header, "little") % P_STAR)
        self.assertTrue(0 <= residue < P_STAR)
        self.assertEqual(IHO_REFERENCE_RATIO.numerator, 1787)
        self.assertEqual(IHO_REFERENCE_RATIO.denominator, 2000)

    def test_nonce_multivector_round_trip(self):
        for nonce in (0, 1, 0x12345678, 0xffffffff):
            self.assertEqual(decode_nonce_multivector(nonce_multivector(nonce)), nonce)

    def test_feedback_scheduler_bounds(self):
        self.assertGreaterEqual(feedback_batch_size(0, 0), 64)
        self.assertLessEqual(feedback_batch_size(10**9, 1), 65536)

    def test_1000_lane_scan_is_complete_and_disjoint(self):
        prefix = bytes(range(76))
        hits, checked, _ = scan_nonce_batch(
            prefix, (1 << 256) - 1, 1000, 53,
            lane_count=1000, worker_count=3,
            controller=m311_seb_transition(M311ControllerState()),
            epoch=2,
        )
        self.assertEqual(checked, 53)
        nonces = sorted(hit[0] for hit in hits)
        self.assertEqual(nonces, list(range(1000, 1053)))
        self.assertEqual(len(nonces), len(set(nonces)))


if __name__ == "__main__":
    unittest.main()
