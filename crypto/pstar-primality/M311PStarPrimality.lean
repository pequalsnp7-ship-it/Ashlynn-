import PrimeCert

/-!
# Kernel-checkable primality certificate for the M-311 modulus.

The certificate is generated from explicit factorizations of p-1 and uses
PrimeCert's Pocklington/cube-root certificate elaborator. The resulting
proposition is checked by Lean's kernel; it does not use native_decide.
-/

namespace M311

def pStar : Nat := 2 ^ 311 - 45

theorem pStar_prime : Nat.Prime pStar := by
  unfold pStar
  exact prime_cert% [
    small {2; 3; 5; 7; 11; 13; 149; 853; 1013; 2699},
    pock3 (8087731, 2, 1, 3, 2 * 3 * 5 * 7),
    pock3 (17916132551329, 7, 1, 5, 2 ^ 5 * 3 ^ 3 * 11 ^ 2),
    pock3 (5399, 7, 1, 0, 2 * 2699),
    pock3 (10799, 19, 1, 0, 2 * 5399),
    pock3 (22875132937, 15, 1, 0, 2 ^ 3 * 3 * 10799),
    pock3 (68167896152261, 2, 1, 0, 2 ^ 2 * 5 * 149 * 22875132937),
    pock3 (409007376913567, 5, 1, 0, 2 * 3 * 68167896152261),
    pock3 (
      4171849679533027504677776769862406473833407270227837441302815640277772901915313574263597826003,
      2, 1, 3,
      2 * 7 ^ 3 * 11 * 13 * 853 * 1013 * 8087731 *
        17916132551329 * 409007376913567)
  ]

end M311
