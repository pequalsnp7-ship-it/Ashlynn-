"""Consensus-boundary regression tests using Bitcoin's genesis header."""
import unittest

from bitcoin_consensus import (
    BitcoinHeader, MAINNET_POW_LIMIT, decode_compact_target,
    double_sha256, valid_proof_of_work,
)


GENESIS_HEADER_HEX = (
    "01000000"
    + "00" * 32
    + "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a"
    + "29ab5f49"
    + "ffff001d"
    + "1dac2b7c"
)
GENESIS_HASH_DISPLAY = "000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f"


class BitcoinConsensusTests(unittest.TestCase):
    def test_genesis_header_exact_80_byte_serialization(self):
        raw = bytes.fromhex(GENESIS_HEADER_HEX)
        self.assertEqual(80, len(raw))
        header = BitcoinHeader.parse(raw)
        self.assertEqual(raw, header.serialize())
        self.assertEqual(1, header.version)
        self.assertEqual(1231006505, header.timestamp)
        self.assertEqual(0x1D00FFFF, header.bits)
        self.assertEqual(2083236893, header.nonce)

    def test_genesis_sha256d_display_hash(self):
        header = BitcoinHeader.parse(bytes.fromhex(GENESIS_HEADER_HEX))
        self.assertEqual(GENESIS_HASH_DISPLAY, header.hash_hex())
        self.assertEqual(header.hash_bytes(), double_sha256(header.serialize()))

    def test_genesis_compact_target_and_pow(self):
        header = BitcoinHeader.parse(bytes.fromhex(GENESIS_HEADER_HEX))
        decoded = decode_compact_target(header.bits)
        self.assertFalse(decoded.negative)
        self.assertFalse(decoded.overflow)
        self.assertEqual(MAINNET_POW_LIMIT, decoded.target)
        self.assertTrue(valid_proof_of_work(header))

    def test_compact_target_sign_zero_and_overflow_flags(self):
        self.assertTrue(decode_compact_target(0x1D80FFFF).negative)
        self.assertEqual(0, decode_compact_target(0).target)
        self.assertTrue(decode_compact_target(0x23000001).overflow)

    def test_header_parser_rejects_non_80_byte_input(self):
        with self.assertRaises(ValueError):
            BitcoinHeader.parse(b"\x00" * 79)
        with self.assertRaises(ValueError):
            BitcoinHeader.parse(b"\x00" * 81)

    def test_header_fields_are_range_checked(self):
        with self.assertRaises(ValueError):
            BitcoinHeader(1, b"\x00" * 31, b"\x00" * 32, 0, 0, 0)
        with self.assertRaises(ValueError):
            BitcoinHeader(1, b"\x00" * 32, b"\x00" * 32, -1, 0, 0)

    def test_genesis_header_round_trip_and_tamper_detection(self):
        raw = bytes.fromhex(GENESIS_HEADER_HEX)
        header = BitcoinHeader.parse(raw)
        tampered = BitcoinHeader(
            header.version, header.previous_block, header.merkle_root,
            header.timestamp, header.bits, header.nonce + 1,
        )
        self.assertNotEqual(header.hash_hex(), tampered.hash_hex())
        self.assertFalse(valid_proof_of_work(tampered))

    def test_seeded_random_headers_match_independent_sha256d_reference(self):
        # Deterministic randomized differential coverage; no flaky system RNG.
        import hashlib
        import random

        rng = random.Random(3112026)
        for index in range(128):
            raw = bytes(rng.getrandbits(8) for _ in range(80))
            header = BitcoinHeader.parse(raw)
            self.assertEqual(80, len(header.serialize()), f"sample {index}")
            self.assertEqual(raw, header.serialize(), f"sample {index}")
            expected = hashlib.sha256(hashlib.sha256(raw).digest()).digest()
            self.assertEqual(expected, double_sha256(raw), f"sample {index}")
            self.assertEqual(expected[::-1].hex(), header.hash_hex(), f"sample {index}")

    def test_sha256d_padding_boundary_payloads(self):
        # Exercise SHA-256's one-/two-block padding boundaries independently
        # of the fixed 80-byte Bitcoin header vector.
        import hashlib

        for size in (0, 1, 55, 56, 63, 64, 65, 79, 80, 119, 120, 127, 128, 129):
            payload = bytes((i * 37 + size) & 0xFF for i in range(size))
            expected = hashlib.sha256(hashlib.sha256(payload).digest()).digest()
            self.assertEqual(expected, double_sha256(payload), f"payload size {size}")


if __name__ == "__main__":
    unittest.main()
