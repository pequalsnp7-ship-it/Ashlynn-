import unittest
from fractions import Fraction

from M311_Bitcoin_Snap_Governor import (
    H_TOPO, CHANNEL_CROSSING, RELEASE_THRESHOLD, SNAP_STEP,
    ThreeBlockGovernor, build_m311_snap, nonce_at_snap,
)


class SnapGovernorTests(unittest.TestCase):
    def setUp(self):
        self.job = {
            "job_id": "job-a",
            "prevhash": "11" * 32,
            "version": "20000000",
            "nbits": "1d00ffff",
            "ntime": "65a00000",
        }

    def test_exact_project_constants(self):
        self.assertEqual(H_TOPO, Fraction(1787, 2000))
        self.assertEqual(CHANNEL_CROSSING, Fraction(2944, 5))
        self.assertEqual(RELEASE_THRESHOLD, Fraction(11775, 20))
        self.assertEqual(SNAP_STEP, 64)

    def test_snap_is_deterministic_and_256_dimensional(self):
        a = build_m311_snap(self.job, b"\x01", b"\x00\x00")
        b = build_m311_snap(self.job, b"\x01", b"\x00\x00")
        self.assertEqual(a, b)
        self.assertEqual(len(a.boolean_factors), 256)
        self.assertEqual(len(a.phases), 256)
        self.assertEqual(a.snap_step, 64)
        self.assertEqual(a.frequency, CHANNEL_CROSSING)
        self.assertEqual(a.mode, "high")
        self.assertEqual(a.rotor_plane, (0, 3))
        self.assertEqual(a.rotor_angle_pi_fraction, Fraction(1, 1))
        self.assertEqual(a.plucker_residual, 0)

    def test_extranonce_changes_nonce_order_not_pow_rule(self):
        a = build_m311_snap(self.job, b"\x01", b"\x00\x00")
        b = build_m311_snap(self.job, b"\x01", b"\x00\x01")
        self.assertNotEqual(a.nonce_origin, b.nonce_origin)

    def test_cyclic_nonce_order_wraps_uint32(self):
        self.assertEqual(nonce_at_snap(0xffffffff, 0), 0xffffffff)
        self.assertEqual(nonce_at_snap(0xffffffff, 1), 0)
        self.assertEqual(nonce_at_snap(7, 0xffffffff), 6)
        sample = [nonce_at_snap(0xfffffffc, i) for i in range(16)]
        self.assertEqual(len(set(sample)), 16)

    def test_three_block_governor_retains_three_distinct_tips(self):
        governor = ThreeBlockGovernor()
        for i in range(4):
            job = dict(self.job, job_id=f"job-{i}", prevhash=f"{i:02x}" * 32)
            self.assertTrue(governor.observe(job, float(i)))
        self.assertEqual(governor.depth, 3)
        self.assertEqual([x.job_id for x in governor.snapshot()],
                         ["job-1", "job-2", "job-3"])
        replacement = dict(self.job, job_id="job-3b", prevhash="03" * 32)
        self.assertFalse(governor.observe(replacement, 5.0))
        self.assertEqual(governor.depth, 3)
        self.assertEqual(governor.snapshot()[-1].job_id, "job-3b")


if __name__ == "__main__":
    unittest.main()
