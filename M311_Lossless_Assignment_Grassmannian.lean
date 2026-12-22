import M311_Plucker_Klein

/-!
# Lossless assignment encoding on Gr(2,4)

The earlier six-minor projection of an 8-bit assignment is retained as a
legacy geometric feature, but it is not injective. This module instead gives
each Boolean coordinate its own Pluecker frame. The p13 minor is exactly 0
or 1 and is therefore a lossless Boolean carrier; all six minors remain
explicit and satisfy the Klein equation.

This closes the representation round-trip for finite Boolean assignments.
It does not prove that the population dynamics reach a satisfying assignment,
nor does it prove polynomial complexity.
-/

namespace M311
namespace Geometry
namespace AssignmentCodec

/-- Exact integer representative of a Boolean bit. -/
def bitInt (b : Bool) : ℤ := if b then 1 else 0

/-- First row of the assignment-sensitive 2x4 frame. -/
def assignmentRow1 (b : Bool) : Vec4 ℤ :=
  fun i => if i.val = 0 then 1 else if i.val = 3 then bitInt b else 0

/-- Second row of the assignment-sensitive 2x4 frame. -/
def assignmentRow2 (b : Bool) : Vec4 ℤ :=
  fun i => if i.val = 1 then 1 else if i.val = 2 then bitInt b else 0

/-- Six exact minors for one Boolean coordinate. -/
def encodeBit (b : Bool) : Plucker6 ℤ :=
  pluckerEncode (assignmentRow1 b) (assignmentRow2 b)

/-- Recover the bit from the p13 minor. -/
def decodeBit (p : Plucker6 ℤ) : Bool :=
  decide (p.p13 = 1)

theorem encodeBit_klein (b : Bool) :
    KleinEquation (encodeBit b) := by
  exact pluckerEncode_klein _ _

theorem encodeBit_p13 (b : Bool) :
    (encodeBit b).p13 = bitInt b := by
  cases b <;> norm_num [encodeBit, assignmentRow1, assignmentRow2,
    bitInt, pluckerEncode]

/-- Exact six-slot integer frame emitted by the C++ reference codec. -/
theorem encodeBit_coordinates (b : Bool) :
    (encodeBit b).p12 = 1 ∧
    (encodeBit b).p13 = bitInt b ∧
    (encodeBit b).p14 = 0 ∧
    (encodeBit b).p23 = -1 ∧
    (encodeBit b).p24 = -bitInt b ∧
    (encodeBit b).p34 = -bitInt b := by
  cases b <;> norm_num [encodeBit, assignmentRow1, assignmentRow2,
    bitInt, pluckerEncode]

theorem decodeBit_encodeBit (b : Bool) :
    decodeBit (encodeBit b) = b := by
  cases b <;> simp [decodeBit, encodeBit_p13, bitInt]

/-- One Pluecker frame per Boolean coordinate: no fixed-width truncation. -/
def encodeAssignment {n : ℕ} (a : Fin n → Bool) :
    Fin n → Plucker6 ℤ :=
  fun i => encodeBit (a i)

/-- Decode each Boolean coordinate from its own frame. -/
def decodeAssignment {n : ℕ} (frames : Fin n → Plucker6 ℤ) :
    Fin n → Bool :=
  fun i => decodeBit (frames i)

/-- Full assignment round-trip. -/
theorem decodeAssignment_encodeAssignment {n : ℕ}
    (a : Fin n → Bool) :
    decodeAssignment (encodeAssignment a) = a := by
  funext i
  exact decodeBit_encodeBit (a i)

/-- The assignment-frame encoder is injective. -/
theorem encodeAssignment_injective {n : ℕ} :
    Function.Injective (@encodeAssignment n) := by
  intro a b h
  have hdecode := congrArg (@decodeAssignment n) h
  rw [decodeAssignment_encodeAssignment, decodeAssignment_encodeAssignment] at hdecode
  exact hdecode

/-- Every coordinate frame in an encoded assignment lies on the Klein quadric. -/
theorem encodeAssignment_all_klein {n : ℕ}
    (a : Fin n → Bool) (i : Fin n) :
    KleinEquation (encodeAssignment a i) :=
  encodeBit_klein (a i)

/-- Exact p13 payload: it equals the original bit's integer representative. -/
theorem assignment_p13_exact {n : ℕ}
    (a : Fin n → Bool) (i : Fin n) :
    (encodeAssignment a i).p13 = bitInt (a i) :=
  encodeBit_p13 (a i)

/-- A finite M-311 assignment state represented solely by its per-bit frames. -/
abbrev AssignmentFrames (n : ℕ) := Fin n → Plucker6 ℤ

/-- State constructor from the complete Boolean assignment. -/
def encodeState {n : ℕ} (a : Fin n → Bool) : AssignmentFrames n :=
  encodeAssignment a

/-- State decoder; malformed frames decode deterministically but may not be
    accepted as canonical encoded states. -/
def decodeState {n : ℕ} (s : AssignmentFrames n) : Fin n → Bool :=
  decodeAssignment s

theorem decodeState_encodeState {n : ℕ} (a : Fin n → Bool) :
    decodeState (encodeState a) = a :=
  decodeAssignment_encodeAssignment a

/-- Canonical encoded states are exactly those rebuilt from their decoded bits. -/
def IsCanonicalState {n : ℕ} (s : AssignmentFrames n) : Prop :=
  encodeState (decodeState s) = s

theorem encodeState_is_canonical {n : ℕ} (a : Fin n → Bool) :
    IsCanonicalState (encodeState a) := by
  simpa [IsCanonicalState] using
    congrArg (encodeState) (decodeState_encodeState a)

end AssignmentCodec
end Geometry
end M311
