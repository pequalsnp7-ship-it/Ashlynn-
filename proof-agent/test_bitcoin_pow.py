import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import SPIDER_FOUNDRY_GBT_CPU as miner


class BitcoinPowKnownAnswerTests(unittest.TestCase):
    def test_sha256d_empty_known_answer(self):
        self.assertEqual(miner.dsha(b"").hex(),
            "5df6e0e2761359d30a8275058e299fcc0381534545f55cf43e41983f5d4c9456")

    def test_sha256d_abc_known_answer(self):
        self.assertEqual(miner.dsha(b"abc").hex(),
            "4f8b42c22dd3729b519ba6f68d2da7cc5b2d606d05daed5ad5128cc03e6c6358")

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
        self.assertEqual(miner.varint(252), bytes([0xfc]))
        self.assertEqual(miner.varint(253), bytes([0xfd, 0xfd, 0x00]))
        self.assertEqual(miner.varint(65536), bytes([0xfe, 0x00, 0x00, 0x01, 0x00]))

    def test_bitcoin_genesis_header_sha256d_known_answer(self):
        header = bytes.fromhex(
            "01000000"
            + "00" * 32
            + "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a"
            + "29ab5f49"
            + "ffff001d"
            + "1dac2b7c"
        )
        self.assertEqual(len(header), 80)
        self.assertEqual(
            int.from_bytes(miner.dsha(header), "little"),
            0x000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f,
        )


if __name__ == "__main__":
    unittest.main()
