#!/usr/bin/env python3
"""Offline unit tests for the regtest-only M-311 bridge; no RPC or network."""
import unittest
import SPIDER_FOUNDRY_M311_REGTEST as miner


class BridgeUnitTests(unittest.TestCase):
    def test_regtest_easy_compact_target(self):
        self.assertEqual(miner.compact_target("207fffff"),
                         0x7fffff << (8 * (0x20 - 3)))

    def test_compact_target_rejects_negative_and_zero(self):
        with self.assertRaises(ValueError):
            miner.compact_target("1d80ffff")
        with self.assertRaises(ValueError):
            miner.compact_target("00000000")

    def test_boolean_state_is_640_bits(self):
        header = bytes(80)
        self.assertEqual(miner.boolean_state_metrics(header), (0, 0))
        self.assertEqual(miner.boolean_state_metrics(bytes([255]) * 80),
                         (640, 0))

    def test_scheduler_uses_measured_boolean_to_hash_ratio(self):
        scheduler = miner.M311FeedbackScheduler()
        scheduler.observe(2.0, 2000, 1.0, 1000)
        self.assertEqual(scheduler.boolean_ops_per_second, 1000)
        self.assertEqual(scheduler.sha_hashes_per_second, 1000)
        self.assertEqual(scheduler.batch_size, 64)
        scheduler.observe(0.5, 4000, 2.0, 1000)
        self.assertGreater(scheduler.batch_size, 64)
        self.assertLessEqual(scheduler.batch_size, 65536)

    def test_scheduler_batch_never_exceeds_remaining_nonce_range(self):
        scheduler = miner.M311FeedbackScheduler()
        scheduler.batch_size = 1024
        self.assertEqual(scheduler.next_batch(10, 7), (10, 17))

    def test_five_block_governor_is_constant(self):
        self.assertEqual(miner.GOVERNOR_LIMIT, 5)

    def test_coinbase_txid_is_32_bytes_and_serialization_exists(self):
        tx, txid = miner.make_coinbase(1, 50 * 100_000_000, b"\x51", b"")
        self.assertEqual(len(txid), 32)
        self.assertGreater(len(tx), 60)

    def test_merkle_root_single_leaf(self):
        leaf = b"\x11" * 32
        self.assertEqual(miner.merkle_root([leaf]), leaf)


if __name__ == "__main__":
    unittest.main(verbosity=2)
