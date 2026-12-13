import Mathlib

/-!
Ashlynn NSIS / M-311 — Bitcoin nonce-lane coverage lemmas.

Scope: exact arithmetic facts about assigning a 32-bit nonce to a worker lane.
These results do NOT prove SHA-256d inversion, a mining speedup, or polynomial
block discovery. The M-311 rotation changes lane labels/order only.
-/

namespace Ashlynn.M311.BitcoinCoverage

/-- Number of possible Bitcoin header nonce values. -/
def nonceLimit : Nat := 2 ^ 32

/-- Unrotated worker lane for a nonce. -/
def nonceLane (nonce workers : Nat) : Nat := nonce % workers

/-- Every nonce has a valid lane when the worker count is positive. -/
theorem lane_is_valid
    (nonce workers : Nat)
    (hw : 0 < workers) :
    nonceLane nonce workers < workers := by
  exact Nat.mod_lt nonce hw

/-- Lane plus worker-stride position reconstructs the original nonce. -/
theorem lane_reconstructs_nonce
    (nonce workers : Nat) :
    nonceLane nonce workers + workers * (nonce / workers) = nonce := by
  exact Nat.mod_add_div nonce workers

/-- The lane/position pair uniquely identifies a nonce. -/
theorem lane_position_injective
    {a b workers : Nat}
    (hlane : nonceLane a workers = nonceLane b workers)
    (hposition : a / workers = b / workers) :
    a = b := by
  have ha := lane_reconstructs_nonce a workers
  have hb := lane_reconstructs_nonce b workers
  rw [hlane, hposition] at ha
  omega

/-- M-311 may rotate the worker labels, but the resulting label is valid. -/
def rotatedWorker (nonce workers shift : Nat) : Nat :=
  (nonceLane nonce workers + shift) % workers

theorem rotated_worker_is_valid
    (nonce workers shift : Nat)
    (hw : 0 < workers) :
    rotatedWorker nonce workers shift < workers := by
  exact Nat.mod_lt _ hw

/-- Every worker lane is represented by at least one 32-bit nonce,
    provided the worker count does not exceed the nonce-space size. -/
theorem every_lane_has_nonce
    (workers lane : Nat)
    (hw : 0 < workers)
    (hworkers : workers ≤ nonceLimit)
    (hlane : lane < workers) :
    ∃ nonce, nonce < nonceLimit ∧ nonceLane nonce workers = lane := by
  refine ⟨lane, ?_, ?_⟩
  · exact lt_of_lt_of_le hlane hworkers
  · simp [nonceLane, Nat.mod_eq_of_lt hlane]

end Ashlynn.M311.BitcoinCoverage
