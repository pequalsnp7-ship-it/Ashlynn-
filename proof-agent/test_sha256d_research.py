"""Regression tests for the existing SHA-256d / Bitcoin header path.
These are correctness and serialization tests, not evidence of a cryptographic break.
"""
import hashlib
import importlib.util
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "ASHLYNN_NSIS_M311_SOLO_BITCOIN.py"
SPEC = importlib.util.spec_from_file_location("ashlynn_bitcoin", SOURCE)
miner = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(miner)

class SHA256dKnownAnswerTests(unittest.TestCase):
    def test_empty_string_known_answer(self):
        self.assertEqual(miner.sha256d(b"").hex(), "5df6e0e2761359d30a8275058e299fcc0381534545f55cf43e41983f5d4c9456")

    def test_abc_known_answer(self):
        self.assertEqual(miner.sha256d(b"abc").hex(), "4f8b42c22dd3729b519ba6f68d2da7cc5b2d606d05daed5ad5128cc03e6c6358")

    def test_80_zero_byte_header_known_answer(self):
        self.assertEqual(miner.sha256d(bytes(80)).hex(), "4be7570e8f70eb093640c8468274ba759745a7aa2b7d25ab1e0421b259845014")

    def test_is_double_hash_not_single_hash(self):
        payload = b"Ashlynn NSIS SHA-256d regression"
        self.assertNotEqual(miner.sha256d(payload), hashlib.sha256(payload).digest())

    def test_one_bit_change_changes_digest(self):
        original = bytes(80)
        changed = bytearray(original)
        changed[79] ^= 1
        self.assertNotEqual(miner.sha256d(original), miner.sha256d(bytes(changed)))

class HeaderBooleanEncodingTests(unittest.TestCase):
    def test_round_trip_all_zero_header(self):
        header = bytes(80)
        self.assertEqual(miner.decode_header_chunks(miner.encode_header_chunks(header)), header)

    def test_round_trip_deterministic_nontrivial_header(self):
        header = bytes((i * 73 + 19) & 0xff for i in range(80))
        self.assertEqual(miner.decode_header_chunks(miner.encode_header_chunks(header)), header)

    def test_round_trip_field_boundaries(self):
        for offset in (0, 3, 4, 35, 36, 67, 68, 71, 72, 75, 76, 79):
            header = bytearray(80)
            header[offset] = 0xa5
            self.assertEqual(miner.decode_header_chunks(miner.encode_header_chunks(bytes(header))), bytes(header))

    def test_reject_wrong_header_length(self):
        with self.assertRaises(ValueError):
            miner.encode_header_chunks(bytes(79))
        with self.assertRaises(ValueError):
            miner.encode_header_chunks(bytes(81))

    def test_reject_wrong_chunk_count_and_width(self):
        with self.assertRaises(ValueError):
            miner.decode_header_chunks(((False,) * 32,))
        chunks = list(miner.encode_header_chunks(bytes(80)))
        chunks[0] = (False,) * 31
        with self.assertRaises(ValueError):
            miner.decode_header_chunks(tuple(chunks))

if __name__ == "__main__":
    unittest.main()
