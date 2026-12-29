import Mathlib

/-!
Ashlynn NSIS / M-311 — assignment-sensitive Grassmannian codec.

Each Boolean bit b is represented by the 2x4 matrix with rows
(1,0,0,b) and (0,1,b,0). The six coordinates are explicitly computed as
its 2x2 minors. This proves the finite codec facts only; it does not prove
population reachability, SAT completeness, or a complexity bound.
-/
namespace AshlynnNSIS.AssignmentGrassmannian

structure Plucker where
  p12 : Int
  p13 : Int
  p14 : Int
  p23 : Int
  p24 : Int
  p34 : Int
  deriving DecidableEq, Repr

def bitInt (b : Bool) : Int := if b then 1 else 0

def row1 (b : Bool) (i : Nat) : Int :=
  if i = 0 then 1 else if i = 3 then bitInt b else 0

def row2 (b : Bool) (i : Nat) : Int :=
  if i = 1 then 1 else if i = 2 then bitInt b else 0

def minor (b : Bool) (i j : Nat) : Int :=
  row1 b i * row2 b j - row1 b j * row2 b i

def encodeBit (b : Bool) : Plucker :=
  ⟨minor b 0 1, minor b 0 2, minor b 0 3,
   minor b 1 2, minor b 1 3, minor b 2 3⟩

def kleinResidual (p : Plucker) : Int :=
  p.p12 * p.p34 - p.p13 * p.p24 + p.p14 * p.p23

def decodeBit (p : Plucker) : Bool := p.p13 == 1

theorem encodeBit_klein (b : Bool) : kleinResidual (encodeBit b) = 0 := by
  cases b <;> norm_num [encodeBit, minor, row1, row2, bitInt, kleinResidual]

theorem decode_encodeBit (b : Bool) : decodeBit (encodeBit b) = b := by
  cases b <;> norm_num [decodeBit, encodeBit, minor, row1, row2, bitInt]

def encodeAssignment {n : Nat} (a : Fin n → Bool) : Fin n → Plucker :=
  fun i => encodeBit (a i)

def decodeAssignment {n : Nat} (p : Fin n → Plucker) : Fin n → Bool :=
  fun i => decodeBit (p i)

theorem decodeAssignment_encodeAssignment {n : Nat} (a : Fin n → Bool) :
    decodeAssignment (encodeAssignment a) = a := by
  funext i
  exact decode_encodeBit (a i)

def transitionReencode {n : Nat} (_old : Fin n → Plucker)
    (next : Fin n → Bool) : Fin n → Plucker := encodeAssignment next

theorem decode_transitionReencode {n : Nat} (old : Fin n → Plucker)
    (next : Fin n → Bool) :
    decodeAssignment (transitionReencode old next) = next := by
  exact decodeAssignment_encodeAssignment next

end AshlynnNSIS.AssignmentGrassmannian
