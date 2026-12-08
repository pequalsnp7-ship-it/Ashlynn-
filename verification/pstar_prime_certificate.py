#!/usr/bin/env python3
"""Independent Lucas/Pocklington certificate for P* = 2^311 - 45.

Checks a recursive factorization certificate and proves 2 is a primitive root
modulo P*. This is a prime-field substrate result, NOT a SHA-256 attack.
"""
from math import gcd, prod

P_STAR = (1 << 311) - 45
LARGE_FACTOR = 104880404491703288214188560337347

P_FACTORS = {
    2: 1, 7: 3, 11: 1, 13: 1, 853: 1, 1013: 1,
    8087731: 1, 7917964716328991: 1, 409007376913567: 1,
    17916132551329: 1, LARGE_FACTOR: 1,
}
LARGE_FACTOR_FACTORS = {
    2: 1, 3: 1, 7: 1, 4992237053: 1, 362509403: 1,
    1379845901107: 1,
}
MR_BASES_64 = (2, 325, 9375, 28178, 450775, 9780504, 1795265022)
SMALL_PRIMES = (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)


def is_prime_u64(n: int) -> bool:
    if n < 2 or n >= (1 << 64):
        return False
    for p in SMALL_PRIMES:
        if n % p == 0:
            return n == p
    d, s = n - 1, 0
    while d % 2 == 0:
        d //= 2
        s += 1
    for base in MR_BASES_64:
        a = base % n
        if a == 0:
            continue
        x = pow(a, d, n)
        if x in (1, n - 1):
            continue
        for _ in range(s - 1):
            x = x * x % n
            if x == n - 1:
                break
        else:
            return False
    return True


def verify_lucas_certificate(n: int, factors: dict[int, int]) -> bool:
    """Verify a Lucas/Pocklington certificate using witness a=2."""
    F = prod(q ** e for q, e in factors.items())
    if n < 2 or F != n - 1 or F * F <= n:
        return False
    for q in factors:
        if q == LARGE_FACTOR and n == P_STAR:
            if not verify_lucas_certificate(q, LARGE_FACTOR_FACTORS):
                return False
        elif not is_prime_u64(q):
            return False
    if pow(2, n - 1, n) != 1:
        return False
    return all(gcd(pow(2, (n - 1) // q, n) - 1, n) == 1 for q in factors)


def verify_pstar_certificate() -> bool:
    if P_STAR.bit_length() != 311:
        return False
    if not verify_lucas_certificate(P_STAR, P_FACTORS):
        return False
    # Once P* is prime, these conditions imply ord_(P*)(2) = P* - 1.
    return all(pow(2, (P_STAR - 1) // q, P_STAR) != 1 for q in P_FACTORS)


if __name__ == "__main__":
    ok = verify_pstar_certificate()
    print(f"P* = {P_STAR}")
    print(f"bit_length = {P_STAR.bit_length()}")
    print(f"factorization(P*-1) exact = {prod(q**e for q,e in P_FACTORS.items()) == P_STAR - 1}")
    print(f"recursive Lucas/Pocklington certificate = {'PASS' if ok else 'FAIL'}")
    print(f"2 has multiplicative order P*-1 = {'PASS' if ok else 'FAIL'}")
    raise SystemExit(0 if ok else 1)
