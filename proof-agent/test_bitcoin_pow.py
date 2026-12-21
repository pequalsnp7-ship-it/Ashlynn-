import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import SPIDER_FOUNDRY_GBT_CPU as miner


class BitcoinPowKnownAnswerTests(unittest.TestCase):
    def test_sha256d_empty_known_answer(self):
        self.assertEqual(
            miner.dsha(b"").hex(),
            "5df6e0e2761359d30a8275058e299fcc0381534545f55cf43e41983f5d4c9456",
        )

    def test_sha256d_abc_known_answer(self):
        self.assertEqual(
            miner.dsha(b"abc").hex(),
            "4f8b42c22dd3729b519ba6f68d2da7cc5b2d606d05daed5ad5128cc03e6c6358",
        )

    def test_mainnet_genesis_compact_target(self):
        expected = 0xFFFF << (8 * (0x1D - 3))
        self.assertEqual(miner.compact_target("1d00ffff"), expected)
        self.assertLess(expected, 1 << 256)

    def test_compact_target_rejects_negative(self):
        with self.assertRaisesRegex(ValueError, "negative"):
            miner.compact_target("1d80ffff")

    def test_compact_target_rejects_zero(self):
        with self.assertRaisesRegex(ValueError, "zero"):
            miner.compact_target("01000000")

    def test_compact_target_rejects_overflow(self):
        with self.assertRaisesRegex(ValueError, "overflows"):
            miner.compact_target("23010000")

    def test_compact_target_requires_exact_nbits_width(self):
        with self.assertRaisesRegex(ValueError, "8 hexadecimal"):
            miner.compact_target("1d00ff")

    def test_varint_boundaries(self):
        self.assertEqual(miner.varint(252), b"\\xfc")
        self.assertEqual(miner.varint(253), b"\\xfd\\xfd\\x00")
        self.assertEqual(miner.varint(65536), b"\\xfe\\x00\\x00\\x01\\x00")


if __name__ == "__main__":
    unittest.main()
