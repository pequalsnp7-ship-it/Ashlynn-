import unittest
from fractions import Fraction

from M311_Bitcoin_Snap_Governor import (
    H_TOPO, CHANNEL_CROSSING, RELEASE_THRESHOLD, SNAP_STEP,
    ThreeBlockGovernor, build_m311_snap, nonce_at_snap,
)
from ASHLYNN_M311_CKPOOL_MAINNET_STRATUM import (
    compact_target, scan_agent_group, sha256d,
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

    def test_real_genesis_header_sha256d_and_network_target(self):
        genesis_header = bytes.fromhex(
            "01000000" + "00" * 32
            + "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a"
            + "29ab5f49" + "ffff001d" + "1dac2b7c"
        )
        self.assertEqual(len(genesis_header), 80)
        digest = sha256d(genesis_header)
        self.assertEqual(
            digest.hex(),
            "6fe28c0ab6f1b372c1a6a246ae63f74f931e8365e15a089c68d6190000000000",
        )
        self.assertLessEqual(
            int.from_bytes(digest, "little"), compact_target("1d00ffff")
        )

    def test_m311_lane_scan_covers_each_offset_once(self):
        origin = 0xfffffffc
        count = 11
        lanes = [[0], [1], [2], [3]]
        results = [
            scan_agent_group((
                b"\\x00" * 76, (1 << 256) - 1, origin, 0,
                count, len(lanes), group,
            ))
            for group in lanes
        ]
        found = [nonce for group in results for nonce, _ in group]
        expected = [nonce_at_snap(origin, i) for i in range(count)]
        self.assertEqual(sorted(found), sorted(expected))
        self.assertEqual(len(found), len(set(found)))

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
