import unittest

from m311_boolean_state import (
    M311_BITS, M311_BYTE_WIDTH, M311_P_STAR,
    m311_encode, m311_decode, m311_state_from_nonce,
    m311_recover_nonce_salt, m311_to_bytes, m311_from_bytes,
    m311_validate,
)


class M311EncodingTests(unittest.TestCase):
    def test_round_trip_boundaries(self):
        for value in (0, 1, 311, 0xFFFFFFFF, M311_P_STAR - 1):
            with self.subTest(value=value):
                state = m311_encode(value)
                self.assertEqual(len(state), M311_BITS)
                self.assertEqual(m311_decode(state), value)

    def test_rejects_out_of_domain(self):
        for value in (-1, M311_P_STAR):
            with self.subTest(value=value), self.assertRaises(ValueError):
                m311_encode(value)

    def test_strict_types(self):
        with self.assertRaises(TypeError):
            m311_encode(True)
        with self.assertRaises(TypeError):
            m311_state_from_nonce(True, 0)
        with self.assertRaises(TypeError):
            m311_decode([0] * M311_BITS)

    def test_nonce_salt_round_trip_and_injectivity_examples(self):
        a = m311_state_from_nonce(123, 311)
        b = m311_state_from_nonce(124, 311)
        self.assertNotEqual(a, b)
        self.assertEqual(m311_recover_nonce_salt(a), (123, 311))
        self.assertEqual(m311_recover_nonce_salt(b), (124, 311))

    def test_nonce_salt_rejects_high_bits(self):
        with self.assertRaises(ValueError):
            m311_recover_nonce_salt(m311_encode(1 << 64))

    def test_bytes_interop_round_trip(self):
        for value in (0, 1, 311, 0xFFFFFFFF, M311_P_STAR - 1):
            state = m311_encode(value)
            encoded = m311_to_bytes(state)
            self.assertEqual(len(encoded), M311_BYTE_WIDTH)
            self.assertEqual(m311_decode(m311_from_bytes(encoded)), value)

    def test_bytes_reject_noncanonical_width_and_range(self):
        with self.assertRaises(ValueError):
            m311_from_bytes(b"\\x00" * (M311_BYTE_WIDTH - 1))
        with self.assertRaises(ValueError):
            m311_from_bytes(M311_P_STAR.to_bytes(M311_BYTE_WIDTH, "little"))

    def test_validation(self):
        self.assertTrue(m311_validate(m311_encode(42)))
        self.assertFalse(m311_validate((False,) * (M311_BITS - 1)))


if __name__ == "__main__":
    unittest.main(verbosity=2)
