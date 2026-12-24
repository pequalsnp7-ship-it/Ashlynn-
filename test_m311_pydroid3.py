"""Offline regression tests for the Pydroid 3 M-311 Bitcoin miner.

Run in the same directory:
    python -m unittest -v test_m311_pydroid3.py

No node, network access, or mining is required for this suite.
"""
import hashlib
import unittest
from unittest.mock import patch

import SPIDER_FOUNDRY_GBT_CPU as miner
from M311_Bitcoin_Runtime_Integration import scan_nonce_batch
from M311_Bitcoin_Consensus_Guards import (
    parse_transaction, merkle_root_checked, block_resource_usage,
)


class RuntimeTests(unittest.TestCase):
    def test_single_worker_runs_without_process_pool(self):
        prefix = bytes(76)
        with patch("M311_Bitcoin_Runtime_Integration.ProcessPoolExecutor",
                   side_effect=AssertionError("process pool must not start")):
            hits, checked, elapsed = scan_nonce_batch(
                prefix, (1 << 256) - 1, 0, 32,
                lane_count=8, worker_count=1
            )
        self.assertEqual(checked, 32)
        self.assertEqual(len(hits), 32)
        self.assertGreaterEqual(elapsed, 0)

    def test_nonce_coverage_multi_lane_single_worker(self):
        _, checked, _ = scan_nonce_batch(
            bytes(76), 0, 100, 257,
            lane_count=17, worker_count=1
        )
        self.assertEqual(checked, 257)


class HashAndTargetTests(unittest.TestCase):
    def test_genesis_header_sha256d(self):
        header = bytes.fromhex(
            "01000000"
            + "00" * 32
            + "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a"
            + "29ab5f49"
            + "ffff001d"
            + "1dac2b7c"
        )
        digest = miner.dsha(header)
        self.assertEqual(
            digest[::-1].hex(),
            "000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f"
        )

    def test_genesis_compact_target(self):
        target = miner.compact_target("1d00ffff")
        self.assertEqual(target.bit_length(), 224)
        self.assertEqual(miner.compact_from_target(target), 0x1d00ffff)

    def test_reject_noncanonical_and_invalid_compact(self):
        for value in ("01003456", "1d80ffff", "23000001", "00000000"):
            with self.subTest(value=value):
                with self.assertRaises(ValueError):
                    miner.compact_target(value)


class CoinbaseMerkleTests(unittest.TestCase):
    def test_coinbase_roundtrip_and_txid(self):
        script = bytes.fromhex("0014") + bytes.fromhex("11" * 20)
        raw, txid_wire = miner.coinbase_tx(840000, 5_000_000_000, script, b"")
        parsed = parse_transaction(raw)
        self.assertTrue(parsed["is_coinbase"])
        self.assertEqual(bytes.fromhex(parsed["txid"])[::-1], txid_wire)
        self.assertFalse(parsed["has_witness"])

    def test_witness_commitment(self):
        # No non-coinbase transactions: witness root is the zero coinbase leaf.
        commitment = miner.dsha(bytes(64))
        script = bytes.fromhex("6a24aa21a9ed") + commitment
        miner.validate_witness_commitment([], script)

    def test_merkle_odd_leaf_duplication_is_not_mutation(self):
        leaves = [hashlib.sha256(bytes([i])).digest() for i in range(3)]
        root, mutated = merkle_root_checked(leaves)
        self.assertEqual(len(root), 32)
        self.assertFalse(mutated)

    def test_merkle_duplicate_pair_is_mutated(self):
        leaf = hashlib.sha256(b"same").digest()
        _, mutated = merkle_root_checked([leaf, leaf])
        self.assertTrue(mutated)

    def test_block_resource_weight(self):
        raw, _ = miner.coinbase_tx(
            1, 50 * 100_000_000, bytes.fromhex("0014") + bytes(20), b""
        )
        info = parse_transaction(raw)
        result = block_resource_usage([info])
        self.assertEqual(result["weight"], 4 * 80 + 4 * info["stripped_size"] + 4)
        self.assertGreaterEqual(result["total_size"], result["stripped_size"])


class RpcTests(unittest.TestCase):
    def test_mock_getblocktemplate_to_submitblock_rpc_cycle(self):
        # Controlled protocol test; not a real-node consensus acceptance claim.
        calls = []
        replies = [
            {"result": {"height": 1, "bits": "207fffff",
                        "previousblockhash": "00" * 32, "transactions": []}, "error": None},
            {"result": None, "error": None},
        ]
        class FakeResponse:
            def __init__(self, body): self.body = body
            def __enter__(self): return self
            def __exit__(self, *args): return False
            def read(self): return self.body
        def fake_urlopen(req, timeout=0, context=None):
            import json
            payload = json.loads(req.data.decode())
            calls.append((payload["method"], payload["params"]))
            return FakeResponse(json.dumps(replies[len(calls)-1]).encode())
        with patch.object(miner.urllib.request, "urlopen", fake_urlopen):
            template = miner.rpc("http://127.0.0.1:8332", "u", "p",
                                 "getblocktemplate", [{"rules": ["segwit"]}])
            result = miner.rpc("http://127.0.0.1:8332", "u", "p",
                               "submitblock", ["00" * 80])
        self.assertEqual(template["height"], 1)
        self.assertIsNone(result)
        self.assertEqual([method for method, _ in calls],
                         ["getblocktemplate", "submitblock"])

    def test_rpc_auth_header_and_json_roundtrip(self):
        # Exercise the request builder without requiring an Android node.
        captured = {}
        class FakeResponse:
            def __enter__(self): return self
            def __exit__(self, *args): return False
            def read(self):
                return b'{"result":{"chain":"main"},"error":null}'
        def fake_urlopen(req, timeout=0, context=None):
            captured["url"] = req.full_url
            captured["auth"] = req.get_header("Authorization")
            captured["payload"] = req.data
            captured["timeout"] = timeout
            return FakeResponse()
        with patch.object(miner.urllib.request, "urlopen", fake_urlopen):
            result = miner.rpc(
                "http://127.0.0.1:8332", "rpcuser", "rpcpass",
                "getblockchaininfo", []
            )
        self.assertEqual(result["chain"], "main")
        self.assertTrue(captured["auth"].startswith("Basic "))
        self.assertIn(b"getblockchaininfo", captured["payload"])
        self.assertGreater(captured["timeout"], 0)


if __name__ == "__main__":
    unittest.main()
