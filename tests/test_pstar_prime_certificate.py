import unittest
from math import prod

from verification.pstar_prime_certificate import (
    P_STAR, P_FACTORS, LARGE_FACTOR, LARGE_FACTOR_FACTORS,
    verify_lucas_certificate, verify_pstar_certificate,
)


class PStarPrimeCertificateTests(unittest.TestCase):
    def test_pstar_prime_certificate(self):
        self.assertTrue(verify_pstar_certificate())

    def test_pstar_minus_one_factorization(self):
        self.assertEqual(prod(q ** e for q, e in P_FACTORS.items()), P_STAR - 1)

    def test_large_factor_certificate(self):
        self.assertEqual(
            prod(q ** e for q, e in LARGE_FACTOR_FACTORS.items()),
            LARGE_FACTOR - 1,
        )
        self.assertTrue(verify_lucas_certificate(LARGE_FACTOR, LARGE_FACTOR_FACTORS))


if __name__ == "__main__":
    unittest.main()
