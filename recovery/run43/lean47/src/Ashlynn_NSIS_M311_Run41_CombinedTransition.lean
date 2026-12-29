import Ashlynn_NSIS_M311_Plucker_Transition
import Ashlynn_NSIS_M311_Assignment_Grassmannian

/-!
Run 41: composition contract for the deterministic core of the recovered
Run 40 transition.  The masks are explicit outputs of the source PRNG calls;
this file does not assert a probabilistic innovation guarantee or claim that
finite-precision Jacobi eigenvalues are certified.
-/
namespace AshlynnNSIS.Run41CombinedTransition

open AshlynnNSIS.M311PluckerTransition
open AshlynnNSIS.M311FactorEncoding
open AshlynnNSIS.M311Codec.GeometryAudit

/-- Coordinate-wise crossover mask: true selects the right parent. -/
def crossover {n : Nat} (left right : Fin n → Bool)
    (mask : Fin n → Bool) : Fin n → Bool :=
  fun i => if mask i then right i else left i

/-- The Run 40 forced-coordinate projection. -/
def enforce {n : Nat} (forced : Fin n → Option Bool)
    (bits : Fin n → Bool) : Fin n → Bool :=
  fun i => match forced i with
    | some value => value
    | none => bits i

/-- Run 40 Boolean mutation mask, followed by forced-coordinate projection. -/
def mutateAssignment {n : Nat} (forced : Fin n → Option Bool)
    (bits flipMask : Fin n → Bool) : Fin n → Bool :=
  fun i => match forced i with
    | some value => value
    | none => if flipMask i then !(bits i) else bits i

/-- Exact Boolean recombination-plus-mutation composition for a fixed set of
    crossover and mutation outcomes. -/
def assignmentTransition {n : Nat}
    (left right : Fin n → Bool)
    (crossoverMask mutationMask : Fin n → Bool)
    (fixed : Fin n → Option Bool) : Fin n → Bool :=
  mutateAssignment fixed
    (enforce fixed (crossover left right crossoverMask)) mutationMask

@[simp] theorem assignmentTransition_preserves_forced {n : Nat}
    (left right : Fin n → Bool)
    (crossoverMask mutationMask : Fin n → Bool)
    (fixed : Fin n → Option Bool) (i : Fin n) (value : Bool)
    (h : fixed i = some value) :
    assignmentTransition left right crossoverMask mutationMask fixed i = value := by
  simp [assignmentTransition, mutateAssignment, enforce, h]

/-- Every assignment frame is re-encoded from the post-transition Boolean
    assignment, matching Member.__post_init__ in Run 40. -/
def encodePostTransition {n : Nat} (bits : Fin n → Bool) :
    Fin n → AshlynnNSIS.AssignmentGrassmannian.Plucker :=
  AshlynnNSIS.AssignmentGrassmannian.encodeAssignment bits

theorem postTransition_frames_decode {n : Nat} (bits : Fin n → Bool) :
    AshlynnNSIS.AssignmentGrassmannian.decodeAssignment
      (encodePostTransition bits) = bits := by
  exact AshlynnNSIS.AssignmentGrassmannian.decodeAssignment_encodeAssignment bits

theorem postTransition_frames_klein {n : Nat} (bits : Fin n → Bool) :
    ∀ i, AshlynnNSIS.AssignmentGrassmannian.kleinResidual
      (encodePostTransition bits i) = 0 := by
  intro i
  exact AshlynnNSIS.AssignmentGrassmannian.encodeBit_klein (bits i)

/-- Factor-wise crossover of two geometries over the identical ordered source. -/
def recombineGeometry {m : Nat} (left right : Fin m → DynamicChart)
    (sameSource : ∀ j, (left j).source = (right j).source)
    (mask : Fin m → Bool) : Fin m → DynamicChart :=
  fun j => recombineChart (left j) (right j) (sameSource j) (mask j)

/-- Run 40's common integer column shear applied after chart crossover. -/
def mutateGeometry {m : Nat} (charts : Fin m → DynamicChart)
    (sourceAxis targetAxis : Fin 4) (distinct : sourceAxis ≠ targetAxis)
    (amount : Int) : Fin m → DynamicChart :=
  fun j => shearChart (charts j) sourceAxis targetAxis distinct amount

/-- Complete deterministic composition: Boolean crossover/mutation and
    chart crossover/shear, with assignment frames re-encoded from the result. -/
structure CombinedMember (n m : Nat) where
  assignment : Fin n → Bool
  assignmentFrames : Fin n → AshlynnNSIS.AssignmentGrassmannian.Plucker
  geometry : Fin m → DynamicChart

def combinedStep {n m : Nat}
    (left right : CombinedMember n m)
    (sameSource : ∀ j, (left.geometry j).source = (right.geometry j).source)
    (fixed : Fin n → Option Bool)
    (crossMask : Fin n → Bool) (flipMask : Fin n → Bool)
    (chartMask : Fin m → Bool)
    (sourceAxis targetAxis : Fin 4) (distinct : sourceAxis ≠ targetAxis)
    (amount : Int) : CombinedMember n m :=
  let nextBits := assignmentTransition left.assignment right.assignment
    crossMask flipMask fixed
  let crossed := recombineGeometry left.geometry right.geometry sameSource chartMask
  let nextGeometry := mutateGeometry crossed sourceAxis targetAxis distinct amount
  ⟨nextBits, encodePostTransition nextBits, nextGeometry⟩

theorem combinedStep_frames_exact {n m : Nat}
    (left right : CombinedMember n m)
    (sameSource : ∀ j, (left.geometry j).source = (right.geometry j).source)
    (fixed : Fin n → Option Bool)
    (crossMask flipMask : Fin n → Bool) (chartMask : Fin m → Bool)
    (sourceAxis targetAxis : Fin 4) (distinct : sourceAxis ≠ targetAxis)
    (amount : Int) :
    (combinedStep left right sameSource fixed crossMask flipMask chartMask
      sourceAxis targetAxis distinct amount).assignmentFrames =
    encodePostTransition
      (assignmentTransition left.assignment right.assignment
        crossMask flipMask fixed) := rfl

theorem combinedStep_geometry_source_exact {n m : Nat}
    (left right : CombinedMember n m)
    (sameSource : ∀ j, (left.geometry j).source = (right.geometry j).source)
    (fixed : Fin n → Option Bool)
    (crossMask flipMask : Fin n → Bool) (chartMask : Fin m → Bool)
    (sourceAxis targetAxis : Fin 4) (distinct : sourceAxis ≠ targetAxis)
    (amount : Int) (j : Fin m) :
    ((combinedStep left right sameSource fixed crossMask flipMask chartMask
      sourceAxis targetAxis distinct amount).geometry j).source =
      (left.geometry j).source := by
  simp [combinedStep, mutateGeometry, recombineGeometry, recombineChart,
    shearChart, sameSource]

theorem combinedStep_geometry_plucker_valid {n m : Nat}
    (left right : CombinedMember n m)
    (sameSource : ∀ j, (left.geometry j).source = (right.geometry j).source)
    (fixed : Fin n → Option Bool)
    (crossMask flipMask : Fin n → Bool) (chartMask : Fin m → Bool)
    (sourceAxis targetAxis : Fin 4) (distinct : sourceAxis ≠ targetAxis)
    (amount : Int) :
    ∀ j, PluckerValid
      ((combinedStep left right sameSource fixed crossMask flipMask chartMask
        sourceAxis targetAxis distinct amount).geometry j).coordinates := by
  intro j
  exact shearChart_plucker_valid
    (recombineChart (left.geometry j) (right.geometry j) (sameSource j)
      (chartMask j)) sourceAxis targetAxis distinct amount

end AshlynnNSIS.Run41CombinedTransition
