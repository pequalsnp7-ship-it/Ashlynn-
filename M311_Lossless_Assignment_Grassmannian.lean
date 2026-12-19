import M311_IHO_Frequency_Plucker_Exact

/-!
# Lossless Boolean assignment encoding by per-bit Plücker frames

Each Boolean coordinate receives its own exact Plücker frame. The p12
coordinate is exactly 0 or 1 and recovers the original bit. Every frame is
decomposable by construction and therefore lies on the Klein quadric.
This proves representation round-trip only; it makes no claim about
population reachability or complexity.
-/

namespace M311
namespace Geometry
namespace AssignmentCodec

open M311.ExactIHOPlucker

/-- Exact integer representative of a Boolean bit. -/
def bitInt (b : Bool) : ℤ := if b then 1 else 0

/-- Encode one bit as the p12 minor of an exact decomposable bivector. -/
def encodeBit (b : Bool) : PluckerCoordinates :=
  pluckerOf basis1 ⟨0, bitInt b, 0, 1⟩

/-- Recover the Boolean payload from p12. -/
def decodeBit (p : PluckerCoordinates) : Bool :=
  decide (p.p12 = 1)

theorem encodeBit_klein (b : Bool) :
    KleinRelation (encodeBit b) := by
  exact pluckerOf_satisfies_klein basis1 ⟨0, bitInt b, 0, 1⟩

theorem encodeBit_p12 (b : Bool) :
    (encodeBit b).p12 = bitInt b := by
  cases b <;> norm_num [encodeBit, pluckerOf, basis1, bitInt]

theorem decodeBit_encodeBit (b : Bool) :
    decodeBit (encodeBit b) = b := by
  cases b <;> simp [decodeBit, encodeBit_p12, bitInt]

/-- One exact Plücker frame per Boolean coordinate. -/
def encodeAssignment {n : ℕ} (a : Fin n → Bool) :
    Fin n → PluckerCoordinates :=
  fun i => encodeBit (a i)

/-- Decode each coordinate independently. -/
def decodeAssignment {n : ℕ} (frames : Fin n → PluckerCoordinates) :
    Fin n → Bool :=
  fun i => decodeBit (frames i)

/-- Full assignment round-trip. -/
theorem decodeAssignment_encodeAssignment {n : ℕ}
    (a : Fin n → Bool) :
    decodeAssignment (encodeAssignment a) = a := by
  funext i
  exact decodeBit_encodeBit (a i)

/-- The encoder is injective. -/
theorem encodeAssignment_injective {n : ℕ} :
    Function.Injective (@encodeAssignment n) := by
  intro a b h
  have hdecode := congrArg (@decodeAssignment n) h
  rw [decodeAssignment_encodeAssignment, decodeAssignment_encodeAssignment] at hdecode
  exact hdecode

/-- Every encoded coordinate is on the Klein quadric. -/
theorem encodeAssignment_all_klein {n : ℕ}
    (a : Fin n → Bool) (i : Fin n) :
    KleinRelation (encodeAssignment a i) :=
  encodeBit_klein (a i)

/-- Exact p12 payload equality. -/
theorem assignment_p12_exact {n : ℕ}
    (a : Fin n → Bool) (i : Fin n) :
    (encodeAssignment a i).p12 = bitInt (a i) :=
  encodeBit_p12 (a i)

/-- A finite M-311 assignment state represented by per-bit frames. -/
abbrev AssignmentFrames (n : ℕ) := Fin n → PluckerCoordinates

def encodeState {n : ℕ} (a : Fin n → Bool) : AssignmentFrames n :=
  encodeAssignment a

def decodeState {n : ℕ} (s : AssignmentFrames n) : Fin n → Bool :=
  decodeAssignment s

theorem decodeState_encodeState {n : ℕ} (a : Fin n → Bool) :
    decodeState (encodeState a) = a :=
  decodeAssignment_encodeAssignment a

def IsCanonicalState {n : ℕ} (s : AssignmentFrames n) : Prop :=
  encodeState (decodeState s) = s

theorem encodeState_is_canonical {n : ℕ} (a : Fin n → Bool) :
    IsCanonicalState (encodeState a) := by
  simp [IsCanonicalState, encodeState, decodeState,
    decodeAssignment_encodeAssignment]

#print axioms decodeAssignment_encodeAssignment
#print axioms encodeAssignment_injective

end AssignmentCodec
end Geometry
end M311
