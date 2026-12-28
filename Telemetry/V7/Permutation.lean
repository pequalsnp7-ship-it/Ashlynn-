import Mathlib

namespace Telemetry.V7.Permutation

/-!
The V7 mapper is implemented on Lean's exact 32-bit bit-vector representation.
UInt32.toBitVec and UInt32.ofBitVec are the explicit representation boundary:
there is no narrowing conversion or unchecked cast. Multiplication is BitVec
multiplication, hence arithmetic modulo 2^32 exactly as UInt32 multiplication.
-/

abbrev Word := BitVec 32

def seed (workerId : UInt32) : Word :=
  (BitVec.ofNat 32 0x00000311) ^^^
    (BitVec.ofNat 32 0x00C0FFEE) ^^^ workerId.toBitVec

def mulA : Word := BitVec.ofNat 32 0x7FEB352D
def mulB : Word := BitVec.ofNat 32 0x846CA68B
def mulAInv : Word := BitVec.ofNat 32 0x1D69E2A5
def mulBInv : Word := BitVec.ofNat 32 0x43021123

def xorShiftRight (x : Word) (shift : Nat) : Word :=
  x ^^^ (x >>> shift)

def undoXorShiftRight15 (x : Word) : Word :=
  x ^^^ (x >>> 15) ^^^ (x >>> 30)

/-- Exact December 24 V7 permutation over a 32-bit nonce. -/
def permuteBits (workerSeed nonce : Word) : Word :=
  xorShiftRight
    ((xorShiftRight
      ((xorShiftRight (nonce ^^^ workerSeed) 16) * mulA) 15) * mulB) 16

/-- Inverse sequence, in reverse operation order. -/
def inverseBits (workerSeed mapped : Word) : Word :=
  (xorShiftRight
    ((undoXorShiftRight15
      ((xorShiftRight mapped 16) * mulBInv)) * mulAInv) 16) ^^^ workerSeed

/-- UInt32-facing implementation; toBitVec/ofBitVec preserve all 32 bits. -/
def perm (workerId nonce : UInt32) : UInt32 :=
  UInt32.ofBitVec (permuteBits (seed workerId) nonce.toBitVec)

def invPerm (workerId mapped : UInt32) : UInt32 :=
  UInt32.ofBitVec (inverseBits (seed workerId) mapped.toBitVec)

theorem xor16_involutive (x : Word) :
    xorShiftRight (xorShiftRight x 16) 16 = x := by
  unfold xorShiftRight
  bv_decide

theorem undo15_left (x : Word) :
    undoXorShiftRight15 (xorShiftRight x 15) = x := by
  unfold undoXorShiftRight15 xorShiftRight
  bv_decide

theorem undo15_right (x : Word) :
    xorShiftRight (undoXorShiftRight15 x) 15 = x := by
  unfold undoXorShiftRight15 xorShiftRight
  bv_decide

theorem mulA_right_inverse (x : Word) :
    (x * mulA) * mulAInv = x := by
  unfold mulA mulAInv
  bv_decide

theorem mulB_right_inverse (x : Word) :
    (x * mulB) * mulBInv = x := by
  unfold mulB mulBInv
  bv_decide

theorem mulB_left_inverse (x : Word) :
    (x * mulBInv) * mulB = x := by
  unfold mulBInv mulB
  bv_decide

theorem mulA_left_inverse (x : Word) :
    (x * mulAInv) * mulA = x := by
  unfold mulAInv mulA
  bv_decide

/-- Applying the inverse after the concrete permutation recovers the nonce. -/
theorem perm_left_inv (workerId nonce : UInt32) :
    invPerm workerId (perm workerId nonce) = nonce := by
  cases workerId
  cases nonce
  simp only [perm, invPerm, seed, permuteBits, inverseBits,
    UInt32.toBitVec, UInt32.ofBitVec]
  simp only [xor16_involutive, undo15_left,
    mulA_right_inverse, mulB_right_inverse]
  bv_decide

/-- Applying the permutation after the concrete inverse recovers the word. -/
theorem perm_right_inv (workerId mapped : UInt32) :
    perm workerId (invPerm workerId mapped) = mapped := by
  cases workerId
  cases mapped
  simp only [perm, invPerm, seed, permuteBits, inverseBits,
    UInt32.toBitVec, UInt32.ofBitVec]
  simp only [xor16_involutive, undo15_right,
    mulB_left_inverse, mulA_left_inverse]
  bv_decide

#print axioms perm_left_inv
#print axioms perm_right_inv

end Telemetry.V7.Permutation
