import unittest

from bitcoin_problem_chunks import (
    BoolAtom, ChunkStatus, CHUNKS, encode_chunk, empty_problem_space,
    hard_consensus_gate, share_result,
)


class ProblemChunkTests(unittest.TestCase):
    def test_unknown_is_not_false(self):
        atom = BoolAtom.of(None)
        self.assertIsNone(atom.decode())
        self.assertEqual((atom.known, atom.value), (False, False))

    def test_invalid_unknown_true_encoding_rejected(self):
        with self.assertRaises(ValueError):
            BoolAtom(False, True)

    def test_all_ten_chunks_start_unknown(self):
        chunks = empty_problem_space()
        self.assertEqual(set(chunks), set(CHUNKS))
        self.assertIsNone(hard_consensus_gate(chunks))

    def test_share_does_not_promote_consensus_gate(self):
        chunks = empty_problem_space()
        chunks["C06_SHARES"] = encode_chunk(
            "C06_SHARES",
            {"share_meets_pool_target": True,
             "share_accepted": True, "share_rejected": False},
        )
        self.assertEqual(
            share_result(chunks), "POOL_SHARE_ACCEPTED_NOT_BLOCK_ACCEPTANCE"
        )
        self.assertIsNone(hard_consensus_gate(chunks))

    def test_known_false_hard_gate_fails_closed(self):
        chunks = empty_problem_space()
        chunks["C01_NETWORK"] = encode_chunk(
            "C01_NETWORK",
            {"is_bitcoin": True, "is_mainnet": False,
             "chain_identity_matches": True},
        )
        self.assertIs(hard_consensus_gate(chunks), False)

    def test_verified_requires_evidence(self):
        with self.assertRaises(ValueError):
            encode_chunk(
                "C01_NETWORK",
                {"is_bitcoin": True, "is_mainnet": True,
                 "chain_identity_matches": True},
                status=ChunkStatus.VERIFIED,
            )


if __name__ == "__main__":
    unittest.main()
