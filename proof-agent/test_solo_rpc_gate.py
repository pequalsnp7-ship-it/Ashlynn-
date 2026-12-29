import unittest

from bitcoin_mainnet_rpc import BitcoinMainnetRPC, BitcoinRPCError
from solo_governor import SoloEvidence, SoloGovernor


class SoloRPCGateTests(unittest.TestCase):
    def setUp(self):
        self.rpc = object.__new__(BitcoinMainnetRPC)
        self.evidence = SoloEvidence(
            bitcoin_network=True,
            mainnet=True,
            template_fresh=True,
            external_hash_worker_connected=True,
            candidate_is_full_block=True,
            candidate_pow_valid=True,
            independent_node_consensus_valid=True,
        )

    def test_monitor_tier_blocks_submission_before_rpc(self):
        called = []
        self.rpc.submit_block = lambda block_hex, workid=None: called.append(block_hex)
        with self.assertRaises(BitcoinRPCError):
            self.rpc.submit_block_guarded(
                "00" * 100, governor=SoloGovernor(1), evidence=self.evidence
            )
        self.assertEqual(called, [])

    def test_header_only_candidate_is_not_a_full_block(self):
        called = []
        self.rpc.submit_block = lambda block_hex, workid=None: called.append(block_hex)
        with self.assertRaises(BitcoinRPCError):
            self.rpc.submit_block_guarded(
                "00" * 80, governor=SoloGovernor(3), evidence=self.evidence
            )
        self.assertEqual(called, [])

    def test_active_tier_blocks_missing_consensus_evidence(self):
        called = []
        self.rpc.submit_block = lambda block_hex, workid=None: called.append(block_hex)
        incomplete = SoloEvidence(
            bitcoin_network=True, mainnet=True, template_fresh=True,
            external_hash_worker_connected=True, candidate_is_full_block=True,
            candidate_pow_valid=True, independent_node_consensus_valid=None,
        )
        with self.assertRaises(BitcoinRPCError):
            self.rpc.submit_block_guarded(
                "00" * 100, governor=SoloGovernor(3), evidence=incomplete
            )
        self.assertEqual(called, [])


if __name__ == "__main__":
    unittest.main()
