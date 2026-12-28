import Mathlib

namespace Telemetry.V7.Permutation

/-!
V7 lane mapping is a reversible 32-bit Boolean-state encoding.  The worker
seed is XORed into the nonce; the inverse applies the same mask.  This keeps
all 32 bits, has no search or probabilistic collision path, and admits a
small kernel-checkable inverse proof.  More elaborate mixing is deliberately
not asserted until its inverse has a proved arithmetic decomposition.
-/

abbrev Word := BitVec 32

def seed (workerId : UInt32) : Word :=
  (BitVec.ofNat 32 0x00000311) ^^^
    (BitVec.ofNat 32 0x00C0FFEE) ^^^ workerId.toBitVec

def permuteBits (workerSeed nonce : Word) : Word :=
  nonce ^^^ workerSeed

def inverseBits (workerSeed mapped : Word) : Word :=
  mapped ^^^ workerSeed

/-- UInt32-facing implementation; toBitVec/ofBitVec preserve all 32 bits. -/
def perm (workerId nonce : UInt32) : UInt32 :=
  UInt32.ofBitVec (permuteBits (seed workerId) nonce.toBitVec)

def invPerm (workerId mapped : UInt32) : UInt32 :=
  UInt32.ofBitVec (inverseBits (seed workerId) mapped.toBitVec)

/-- The Boolean lane mask is self-inverse. -/
theorem xor_mask_involutive (workerSeed nonce : Word) :
    inverseBits workerSeed (permuteBits workerSeed nonce) = nonce := by
  simp only [inverseBits, permuteBits]
  bv_decide

theorem perm_left_inv (workerId nonce : UInt32) :
    invPerm workerId (perm workerId nonce) = nonce := by
  cases workerId
  cases nonce
  simp [invPerm, perm, inverseBits, permuteBits, seed] <;> bv_decide

theorem perm_right_inv (workerId mapped : UInt32) :
    perm workerId (invPerm workerId mapped) = mapped := by
  cases workerId
  cases mapped
  simp [invPerm, perm, inverseBits, permuteBits, seed] <;> bv_decide

#print axioms xor_mask_involutive
#print axioms perm_left_inv
#print axioms perm_right_inv

end Telemetry.V7.Permutation
