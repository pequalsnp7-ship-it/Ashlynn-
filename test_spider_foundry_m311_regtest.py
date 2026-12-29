#!/usr/bin/env python3
"""Offline unit tests for the regtest-only M-311 bridge; no RPC or network."""
import unittest
import SPIDER_FOUNDRY_M311_REGTEST as miner
import ASHLYNN_M311_CKPOOL_MAINNET_STRATUM as stratum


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


    def test_stratum_worker_lanes_cover_each_nonce_once(self):
        prefix = bytes(range(76))
        agents, workers, count = 7, 3, 53
        all_hits = []
        for worker in range(workers):
            lanes = [lane for lane in range(agents) if lane % workers == worker]
            all_hits.extend(stratum.scan_agent_group(
                (prefix, (1 << 256) - 1, 1000, 0, count, agents, lanes)))
        nonces = sorted(nonce for nonce, _ in all_hits)
        self.assertEqual(nonces, list(range(1000, 1000 + count)))
        self.assertEqual(len(nonces), len(set(nonces)))
        for nonce, digest_hex in all_hits:
            self.assertEqual(bytes.fromhex(digest_hex),
                             stratum.sha256d(prefix + nonce.to_bytes(4, "little")))

    def test_stratum_header_is_80_bytes_and_uses_expected_field_order(self):
        job = {
            "prevhash": bytes(range(32)).hex(),
            "coinb1": "01020304",
            "coinb2": "05060708",
            "merkle_branch": [],
            "version": "20000000",
            "nbits": "207fffff",
        }
        en1, en2 = b"abcd", b"efgh"
        header = stratum.build_header(job, en1, en2, "65000000", 0x12345678)
        coinbase = bytes.fromhex(job["coinb1"]) + en1 + en2 + bytes.fromhex(job["coinb2"])
        self.assertEqual(len(header), 80)
        self.assertEqual(header[:4], bytes.fromhex("00000020"))
        self.assertEqual(header[4:36], stratum.swap_words(bytes(range(32))))
        self.assertEqual(header[36:68], stratum.sha256d(coinbase))
        self.assertEqual(header[68:72], bytes.fromhex("00000065"))
        self.assertEqual(header[72:76], bytes.fromhex("ffff7f20"))
        self.assertEqual(header[76:80], bytes.fromhex("78563412"))


if __name__ == "__main__":
    unittest.main(verbosity=2)
