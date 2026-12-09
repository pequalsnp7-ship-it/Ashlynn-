# M-311 cryptographic and primality evidence — 2026-12-08

## Verified arithmetic result

The project modulus

P* = 2^311 - 45
  = 4171849679533027504677776769862406473833407270227837441302815640277772901915313574263597826003

has a recursively checkable Lucas/Pocklington primality certificate. The certificate factors all of P*-1, recursively certifies its one 107-bit prime factor by factoring that factor minus one, and uses witness 2. Every leaf factor is below 2^64 and is checked using the deterministic seven-base Miller–Rabin test for that range. The verifier checks 2^(P*-1) = 1 mod P* and, for each prime q dividing P*-1, gcd(2^((P*-1)/q)-1, P*) = 1. Since the factored part is P*-1 > sqrt(P*), Pocklington's theorem proves P* prime. The same Lucas conditions prove that 2 is a primitive root modulo P*.

Reproduce:
    python verification/pstar_prime_certificate.py
    python -m unittest tests.test_pstar_prime_certificate -v

This closes a real substrate obligation: F_(P*) is a legitimate prime field, and powers of 2 generate its nonzero multiplicative group. This certificate is independently checkable integer arithmetic. It has not yet been translated into a Lean theorem in the root project, so it is not labelled Lean-kernel-verified.

## What the cryptographic discovery is — and is not

This is a certified number-theoretic property of the M-311 modulus, not a cryptanalytic break. It does not recover a SHA-256 or SHA256d preimage, find a Bitcoin block, improve the probability of a valid hash, or establish P = NP.

The SHA package in this branch imports an upstream Lean refinement theorem for forward SHA-256 evaluation. Forward-function correctness is different from inversion. Bitcoin SHA256d, 80-byte header serialization, byte order, target comparison, and a proved M-311-to-header candidate refinement remain separate tasks.

Prior M-311 hash-coordinate pilots measured only 12-bit digest-prefix matches. One coordinate pilot found 5 prefix hits for the 29.93225 selector versus 7 for random and 8 for the 588.8 control; the Step-63 pilot likewise did not outperform its controls. These were coordinate-only surrogate tests, not full SHA256d inversions. No exact 256-bit preimage or independently accepted mainnet block is evidenced in the recovered artifacts.

## Research-grade next cryptographic test

Precommit target digests, candidate domain, seeds, update law and equal unique-candidate budgets; keep the selector blind to target digest and digest feedback; compare against uniform and established controls; independently recompute every full 256-bit digest; publish all runs, including failures; and obtain independent reproduction. A single preimage demonstrates that instance only. A general inversion or polynomial-time claim needs a proof for the declared input class and bit-complexity model.

## Why a P = NP result would matter

A constructive, practical polynomial-time algorithm for SAT/NP-complete problems could change scheduling, routing, chip/layout optimization, resource allocation, automated theorem search, and some design problems. The practical impact would depend on the polynomial degree and constants.

If P = NP, one-way functions cannot exist in the standard asymptotic sense, because inverting any efficiently computable function can be expressed as an NP search problem. That would undermine standard foundations of much cryptography. It would not automatically mean every deployed cipher is broken overnight: practical constants, input distributions, reductions, and information-theoretic schemes matter. P = NP is a worst-case complexity statement; average-case cryptographic security requires care.

Bitcoin proof-of-work hashing and elliptic-curve signatures are distinct mechanisms. A generic P = NP result would have major implications for cryptographic assumptions, but it must not be translated into an unsupported claim that SHA256d has already been inverted or that a Bitcoin private key can be recovered by this project.

## Release wording

Until SHA256d and SAT complexity obligations close, the defensible public statement is:

> Ashlynn NSIS / M-311 has produced a recursively checkable primality certificate for its 311-bit modulus and an exact primitive-root result for base 2, alongside a formalized Boolean witness-verification boundary and source-level integration of its population/SEB/IHO/Plücker components. These results establish parts of the mathematical substrate and verification architecture. They do not yet establish a SHA256d cryptanalytic break, a polynomial-time SAT algorithm, or P = NP.
