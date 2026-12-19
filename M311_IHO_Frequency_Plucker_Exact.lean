import Mathlib
import M311_Bitcoin_Entry11_Frequency_IHO_SEB
import M311_Plucker_Klein

/-!
# Exact IHO frequency × Plücker encoding

This module adds no axioms and no opaque declarations. Frequencies are exact
rationals; Gr(2,4) coordinates are exact integers. The link between the two
subsystems is represented as a product invariant only: no unsupported claim
that a frequency determines Plücker coordinates is introduced.
-/

namespace M311
namespace ExactIHOPlucker

open M311.Bitcoin.Entry11
open M311.Geometry

/-- Exact IHO phase product recorded by the M-311 calibration ledger. -/
def ihoStepOmegaProduct : ℚ := 426 / 3787

/-- The calibrated phase relation; both operands remain explicit inputs. -/
def IHOPhaseCalibration (step omega : ℚ) : Prop :=
  step * omega = ihoStepOmegaProduct

theorem iho_step_omega_product_exact :
    ihoStepOmegaProduct = (426 : ℚ) / 3787 := by
  norm_num [ihoStepOmegaProduct]

theorem iho_step_omega_product_positive :
    0 < ihoStepOmegaProduct := by
  norm_num [ihoStepOmegaProduct]

theorem iho_phase_calibration_unit_step :
    IHOPhaseCalibration 1 ihoStepOmegaProduct := by
  norm_num [IHOPhaseCalibration, ihoStepOmegaProduct]

/-- Four exact integer coordinates for a vector in the underlying module. -/
structure Vector4 where
  x1 : ℤ
  x2 : ℤ
  x3 : ℤ
  x4 : ℤ
  deriving DecidableEq, Repr

/-- The six 2×2 minors of the pair (u,v), in the fixed 12,13,14,23,24,34 order. -/
def pluckerOf (u v : Vector4) : PluckerCoordinates :=
  { p12 := u.x1 * v.x2 - u.x2 * v.x1
    p13 := u.x1 * v.x3 - u.x3 * v.x1
    p14 := u.x1 * v.x4 - u.x4 * v.x1
    p23 := u.x2 * v.x3 - u.x3 * v.x2
    p24 := u.x2 * v.x4 - u.x4 * v.x2
    p34 := u.x3 * v.x4 - u.x4 * v.x3 }

/-- Every pair of generating vectors produces a decomposable bivector
satisfying the Klein-quadric equation, proved by integer-ring normalization. -/
theorem pluckerOf_satisfies_klein (u v : Vector4) :
    KleinRelation (pluckerOf u v) := by
  simp [KleinRelation, pluckerOf]
  ring

/-- A concrete basis bivector has coordinates (1,0,0,0,0,0). -/
def basis1 : Vector4 := ⟨1, 0, 0, 0⟩
def basis2 : Vector4 := ⟨0, 1, 0, 0⟩

theorem basis_pair_plucker_exact :
    pluckerOf basis1 basis2 = ⟨1, 0, 0, 0, 0, 0⟩ := by
  rfl

theorem basis_pair_on_klein :
    KleinRelation (pluckerOf basis1 basis2) := by
  rw [basis_pair_plucker_exact]
  exact basis12_on_klein

/-- A controller state and a Plücker point are carried together without
identifying their independent coordinates or assuming a causal map. -/
structure FrequencyPluckerState where
  controller : FrequencyState
  plucker : PluckerCoordinates
  deriving DecidableEq, Repr

/-- Constructive unified payload: the controller and the two generating
vectors are the stored state; Plücker coordinates are computed from those
vectors, never supplied as an independent field. This makes Klein membership
a theorem of the representation itself. -/
structure EncodedFrequencyPluckerState where
  controller : FrequencyState
  generator₁ : Vector4
  generator₂ : Vector4

/-- Decode the geometric coordinates from the encoded generators. -/
def EncodedFrequencyPluckerState.plucker
    (s : EncodedFrequencyPluckerState) : PluckerCoordinates :=
  pluckerOf s.generator₁ s.generator₂

/-- Every encoded state satisfies the Klein relation by construction. -/
theorem EncodedFrequencyPluckerState.plucker_on_klein
    (s : EncodedFrequencyPluckerState) :
    KleinRelation s.plucker := by
  exact pluckerOf_satisfies_klein s.generator₁ s.generator₂

/-- The frequency controller remains an explicit exact rational state. -/
def EncodedFrequencyPluckerState.frequency
    (s : EncodedFrequencyPluckerState) : ℚ :=
  s.controller.frequency

/-- The complete encoded state is jointly admissible whenever its
frequency controller satisfies the exact SEB/IHO predicate. The geometric
half is unconditional and follows from the constructive Plücker encoding. -/
theorem EncodedFrequencyPluckerState.joint_admissible
    (s : EncodedFrequencyPluckerState)
    (h : EntryAdmissible s.controller) :
    EntryAdmissible s.controller ∧ KleinRelation s.plucker :=
  ⟨h, s.plucker_on_klein⟩

/-- Product admissibility: exact SEB/IHO frequency constraints AND Klein
quadric membership. This is a conjunction, not an invented frequency-to-
geometry equation. -/
def JointAdmissible (s : FrequencyPluckerState) : Prop :=
  EntryAdmissible s.controller ∧ KleinRelation s.plucker

theorem joint_admissibility_components
    (s : FrequencyPluckerState) (h : JointAdmissible s) :
    EntryAdmissible s.controller ∧ KleinRelation s.plucker := h

/-- A generated Plücker point supplies the geometric half of joint
admissibility; the frequency half is supplied by the exact SEB controller. -/
theorem joint_admissible_of_generated_plucker
    (s : FrequencyState) (u v : Vector4)
    (hs : EntryAdmissible s) :
    JointAdmissible
      ⟨s, pluckerOf u v⟩ := by
  exact ⟨hs, pluckerOf_satisfies_klein u v⟩

/-- Exact IHO/SEB calibration values remain rational, not floating-point. -/
theorem inherited_frequency_calibration_exact :
    channelStart = (72 : ℚ) / 5 ∧
    channelCrossing = (2944 : ℚ) / 5 ∧
    multiplierLow = 32 ∧ multiplierHigh = (67 : ℚ) / 2 ∧
    hysteresis = (1 : ℚ) / 20 := by
  exact calibration_constants_exact

#print axioms iho_step_omega_product_exact
#print axioms pluckerOf_satisfies_klein
#print axioms joint_admissible_of_generated_plucker

end ExactIHOPlucker
end M311
