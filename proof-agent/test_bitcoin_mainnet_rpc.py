"""Offline tests for the Ashlynn1 Bitcoin mainnet RPC adapter."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from bitcoin_mainnet_rpc import governor_state, template_summary, BitcoinRPCError


class BitcoinMainnetRPCTests(unittest.TestCase):
    def test_three_governor_tiers_are_explicit(self):
        self.assertEqual(governor_state(1).label, "MONITOR")
        self.assertEqual(governor_state(2).label, "PREPARE")
        self.assertEqual(governor_state(3).label, "ACTIVE")
        self.assertEqual(governor_state(1).max_parallel_workers, 1)
        self.assertEqual(governor_state(2).max_parallel_workers, 25)
        self.assertEqual(governor_state(3).max_parallel_workers, 100)
        self.assertEqual(governor_state(3).max_logical_agents, 500)
        self.assertFalse(governor_state(1).hashing_permitted)
        self.assertTrue(governor_state(3).hashing_permitted)
        self.assertTrue(governor_state(3).submission_permitted)
        with self.assertRaises(ValueError):
            governor_state(0)
        with self.assertRaises(ValueError):
            governor_state(4)

    def test_template_telemetry_excludes_secrets(self):
        template = {
            "height": 900000,
            "previousblockhash": "00" * 32,
            "bits": "1d00ffff",
            "curtime": 1700000000,
            "transactions": [{}, {}],
            "rules": ["segwit"],
            "workid": "opaque-work-id",
            "warnings": "",
            "coinbasevalue": 312500000,
        }
        summary = template_summary(template)
        self.assertEqual(summary["height_decimal"], "900000")
        self.assertEqual(summary["transaction_count_decimal"], "2")
        self.assertEqual(len(summary["target_hex_256_full"]), 64)
        self.assertEqual(summary["coinbase_value_satoshis_full"], "312500000")
        self.assertEqual(summary["coinbase_value_btc_exact"], "3.12500000")
        self.assertEqual(len(summary["previous_block_hash_full"]), 64)
        self.assertEqual(len(summary["transaction_ids_full"]), 0)
        self.assertTrue(summary["target_valid"])
        self.assertTrue(summary["segwit_rule"])
        self.assertNotIn("endpoint", summary)
        self.assertNotIn("token", summary)

    def test_missing_segwit_is_not_silently_accepted(self):
        # Validation is performed by get_block_template after RPC response.
        from bitcoin_mainnet_rpc import BitcoinMainnetRPC
        rpc = object.__new__(BitcoinMainnetRPC)
        rpc.call = lambda method, params: {
            "previousblockhash": "00" * 32, "bits": "1d00ffff",
            "curtime": 1, "height": 1, "transactions": [], "rules": []
        }
        with self.assertRaises(BitcoinRPCError):
            rpc.get_block_template()


if __name__ == "__main__":
    unittest.main()
