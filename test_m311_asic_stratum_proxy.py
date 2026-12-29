import unittest

from ASHLYNN_M311_ASIC_STRATUM_PROXY import (
    classify_header, share_target_for_difficulty,
)


class ASICProxyPrecheckTests(unittest.TestCase):
    def setUp(self):
        self.genesis_header = bytes.fromhex(
            "01000000" + "00" * 32
            + "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a"
            + "29ab5f49" + "ffff001d" + "1dac2b7c"
        )

    def test_genesis_header_sha256d_is_network_target_candidate(self):
        result = classify_header(
            self.genesis_header,
            (1 << 256) - 1,
            int("00000000ffff0000000000000000000000000000000000000000000000000000", 16),
        )
        self.assertTrue(result["share_valid"])
        self.assertTrue(result["network_target_candidate"])
        self.assertEqual(
            result["digest"].hex(),
            "6fe28c0ab6f1b372c1a6a246ae63f74f931e8365e15a089c68d6190000000000",
        )

    def test_header_length_is_enforced(self):
        with self.assertRaises(ValueError):
            classify_header(b"short", (1 << 256) - 1, (1 << 255))

    def test_share_target_uses_live_difficulty(self):
        self.assertEqual(share_target_for_difficulty(1), 0xffff << (8 * (0x1d - 3)))
        self.assertEqual(
            share_target_for_difficulty(2),
            (0xffff << (8 * (0x1d - 3))) // 2,
        )
        with self.assertRaises(ValueError):
            share_target_for_difficulty(0)


if __name__ == "__main__":
    unittest.main()
