import Mathlib
import Ashlynn_NSIS_M311_IHO_Additive
import Ashlynn_NSIS_IHO_Dynamics
import Ashlynn_NSIS_M311_SEB_Reachability
import Ashlynn_NSIS_M311_Plucker_Transition
import Ashlynn_NSIS_M311_Run41_CombinedTransition

/-!
Ashlynn NSIS / M-311 — integrated exact frequency / IHO / SEB / Plücker bridge.

This module composes the recovered Run-40/41/42 definitions; it does not
replace their source-factor codec, additive IHO incidence, or guarded
Plücker shear.

Evidence boundary:
* Channel-37 constants and the SEB latch follow the recovered C++ bridge:
  engage at 588.8, release below 588.75, multiplier 32 -> 33.5.
* The rational Cayley calibration follows IHO_Dynamics / IHO_MATHEMATICS:
  stable multiplier 1787/2000 and reciprocal unstable multiplier 2000/1787.
* The geometric IHO operator is the recovered additive-incidence operator
  evaluated on the current dynamic Plücker charts.
* The scalar oscillator and the graph operator are both represented here;
  no theorem claims that the graph eigenvalues determine omega.
* The SEB coordinate is an explicit input. The recovered source does not
  yet derive it from a full Newton-Rotor / Information-Lagrangian recurrence.
-/

namespace AshlynnNSIS.M311FrequencySEBIHO

open AshlynnNSIS.M311FactorEncoding
open AshlynnNSIS.M311PluckerTransition
open AshlynnNSIS.M311Codec.GeometryAudit
open AshlynnNSIS.M311IHOAdditive
open AshlynnNSIS.IHODynamics
open AshlynnNSIS.Run41CombinedTransition

/-! ## A. Exact Channel-37 frequency/coordinate schedule -/

def channel37Start : ℚ := 72 / 5
def channel37Transition : ℚ := SEB.Θ_SEB
def channel37Hysteresis : ℚ := 1 / 20
def channel37Release : ℚ := channel37Transition - channel37Hysteresis

def channel37MultiplierLow : ℚ := 32
def channel37MultiplierHigh : ℚ := 67 / 2
def sebTransitionStep : Nat := 63
def sebReadoutStep : Nat := 64
def entropyReference : ℚ := 1787 / 2000

theorem channel37_start_is_14_4 : channel37Start = 14.4 := by
  norm_num [channel37Start]

theorem channel37_transition_is_588_8 : channel37Transition = 588.8 := by
  exact SEB.seb_threshold_decimal

theorem channel37_release_is_588_75 : channel37Release = 588.75 := by
  norm_num [channel37Release, channel37Transition, channel37Hysteresis, SEB.Θ_SEB, SEB.baseCapacity, SEB.rgResidual]

theorem channel37_hysteresis_is_005 : channel37Hysteresis = 0.05 := by
  norm_num [channel37Hysteresis]

theorem channel37_low_multiplier_is_32 : channel37MultiplierLow = 32 := by
  norm_num [channel37MultiplierLow]

theorem channel37_high_multiplier_is_335 : channel37MultiplierHigh = 33.5 := by
  norm_num [channel37MultiplierHigh]

theorem seb_readout_is_step64 : sebReadoutStep = sebTransitionStep + 1 := by
  rfl

theorem entropy_reference_exact : entropyReference = 0.8935 := by
  norm_num [entropyReference]

structure SEBState where
  engaged : Bool
  coordinate : ℚ
  deriving Repr, DecidableEq

/-- Exact rational hysteresis latch matching the recovered C++ convention. -/
def sebStep (prior : SEBState) (coordinate : ℚ) : SEBState :=
  { engaged :=
      if prior.engaged then decide (channel37Release ≤ coordinate)
      else decide (channel37Transition ≤ coordinate)
    coordinate := coordinate }

def channel37Multiplier (s : SEBState) : ℚ :=
  if s.engaged then channel37MultiplierHigh else channel37MultiplierLow

theorem seb_engages_at_transition (prior : SEBState) (x : ℚ)
    (hprior : prior.engaged = false) (hx : channel37Transition ≤ x) :
    (sebStep prior x).engaged = true := by
  simp [sebStep, hprior, hx]

theorem seb_remains_engaged_above_release (prior : SEBState) (x : ℚ)
    (hprior : prior.engaged = true) (hx : channel37Release ≤ x) :
    (sebStep prior x).engaged = true := by
  simp [sebStep, hprior, hx]

theorem seb_releases_below_release (prior : SEBState) (x : ℚ)
    (hprior : prior.engaged = true) (hx : x < channel37Release) :
    (sebStep prior x).engaged = false := by
  simp [sebStep, hprior, not_le_of_gt hx]

theorem multiplier_is_high_after_engagement (s : SEBState)
    (h : s.engaged = true) : channel37Multiplier s = 33.5 := by
  simp [channel37Multiplier, h, channel37MultiplierHigh]

theorem multiplier_is_low_before_engagement (s : SEBState)
    (h : s.engaged = false) : channel37Multiplier s = 32 := by
  simp [channel37Multiplier, h, channel37MultiplierLow]

/-! ## B. Exact rational inverted-harmonic-oscillator frequency layer -/

/-- Cayley parameter calibrated from the stable mode 1787/2000. -/
def cayleyA : ℚ := (cayleyParameterNumerator : ℚ) / cayleyParameterDenominator
/-- The dimensionless product h*omega corresponding to a= h*omega/2. -/
def calibratedStepOmega : ℚ := (2 * cayleyParameterNumerator : ℚ) / cayleyParameterDenominator

theorem cayley_parameter_exact : 2 * cayleyA = calibratedStepOmega := by
  norm_num [cayleyA, calibratedStepOmega, cayleyParameterNumerator, cayleyParameterDenominator]

theorem cayley_parameter_between_zero_one : 0 < cayleyA ∧ cayleyA < 1 := by
  norm_num [cayleyA, cayleyParameterNumerator, cayleyParameterDenominator]

theorem cayley_denominator_nonzero : (1 : ℚ) - cayleyA ^ 2 ≠ 0 := by
  norm_num [cayleyA, cayleyParameterNumerator, cayleyParameterDenominator]

/-- The physical/model frequency and step are explicit rational inputs.
    The calibration is a checked relation, not a guessed numerical omega. -/
structure IHOFrequency where
  omega : ℚ
  step : ℚ
  omegaPositive : 0 < omega
  stepPositive : 0 < step
  calibrated : step * omega = calibratedStepOmega

structure IHOPhaseState where
  q : ℚ
  p : ℚ
  deriving Repr, DecidableEq

/-- Continuous IHO vector field: qdot=p, pdot=omega^2*q. -/
def ihoVectorField (f : IHOFrequency) (z : IHOPhaseState) : ℚ × ℚ :=
  (z.p, f.omega ^ 2 * z.q)

def ihoHamiltonian (f : IHOFrequency) (z : IHOPhaseState) : ℚ :=
  (z.p ^ 2 - f.omega ^ 2 * z.q ^ 2) / 2

def stableEigenvector (f : IHOFrequency) : ℚ × ℚ := (1, -f.omega)
def unstableEigenvector (f : IHOFrequency) : ℚ × ℚ := (1, f.omega)

theorem ihoVectorField_stable_eigenvector (f : IHOFrequency) :
    ihoVectorField f ⟨1, -f.omega⟩ = (-f.omega) • stableEigenvector f := by
  ext <;> simp [ihoVectorField, stableEigenvector] <;> ring

theorem ihoVectorField_unstable_eigenvector (f : IHOFrequency) :
    ihoVectorField f ⟨1, f.omega⟩ = f.omega • unstableEigenvector f := by
  ext <;> simp [ihoVectorField, unstableEigenvector] <;> ring

/-- Exact Cayley step for qdot=p, pdot=omega^2*q.
    The rational state remains exact; no floating-point eigensolver is used. -/
def ihoCayleyStep (f : IHOFrequency) (z : IHOPhaseState) : IHOPhaseState :=
  let a := cayleyA
  let den := 1 - a ^ 2
  { q := ((1 + a ^ 2) * z.q + f.step * z.p) / den
    p := (f.step * f.omega ^ 2 * z.q + (1 + a ^ 2) * z.p) / den }

def stableModeMultiplier : ℚ :=
  (stableMultiplierNumerator : ℚ) / stableMultiplierDenominator
def unstableModeMultiplier : ℚ :=
  (unstableMultiplierNumerator : ℚ) / unstableMultiplierDenominator

theorem stable_mode_is_1787_over_2000 :
    stableModeMultiplier = entropyReference := by
  norm_num [stableModeMultiplier, entropyReference, stableMultiplierNumerator, stableMultiplierDenominator, cayleyParameterNumerator, cayleyParameterDenominator]

theorem unstable_mode_is_2000_over_1787 :
    unstableModeMultiplier = 2000 / 1787 := by
  norm_num [unstableModeMultiplier, unstableMultiplierNumerator, unstableMultiplierDenominator, stableMultiplierNumerator, stableMultiplierDenominator, cayleyParameterNumerator, cayleyParameterDenominator]

theorem stable_unstable_modes_reciprocal :
    stableModeMultiplier * unstableModeMultiplier = 1 := by
  norm_num [stableModeMultiplier, unstableModeMultiplier, stableMultiplierNumerator, stableMultiplierDenominator, unstableMultiplierNumerator, unstableMultiplierDenominator, cayleyParameterNumerator, cayleyParameterDenominator]

/-! ## C. Additive IHO graph operator on the live Plücker charts -/

/-- Re-express a dynamic chart in the factor-chart type consumed by the
    canonical additive-incidence IHO operator. The source factor is retained. -/
def dynamicChartAsFactorChart (c : DynamicChart) : FactorChart :=
  (c.source, toBivector c.coordinates)

def dynamicChartsOfState (s : DynamicState) :
    Fin s.charts.length → FactorChart :=
  fun i => dynamicChartAsFactorChart (s.charts[i])

/-- Exact integer additive-IHO operator assembled from the current geometric
    population. Diagonal entries are weighted degrees; off-diagonal entries
    are the canonical additive-incidence weights. -/
def ihoOperatorOfState (s : DynamicState) :
    Matrix (Fin s.charts.length) (Fin s.charts.length) ℤ :=
  fun i j => operatorEntry (dynamicChartsOfState s) i j

theorem ihoOperatorOfState_symmetric (s : DynamicState)
    (i j : Fin s.charts.length) :
    ihoOperatorOfState s i j = ihoOperatorOfState s j i := by
  exact operatorEntry_symmetric (dynamicChartsOfState s) i j

theorem ihoOperatorOfState_nonnegative (s : DynamicState)
    (i j : Fin s.charts.length) :
    0 ≤ ihoOperatorOfState s i j := by
  exact operatorEntry_nonnegative (dynamicChartsOfState s) i j

/-- Every coordinate fed into the IHO operator is a recomputed six-minor
    Plücker chart from the current dynamic frame. -/
theorem dynamic_chart_coordinates_are_plucker (c : DynamicChart) :
    PluckerValid c.coordinates := by
  rw [c.coordinates_exact]
  exact fromRows_plucker_valid c.row1 c.row2

/-! ## D. Unified frequency / SEB / Run-41 population / Plücker state -/

/-- The integrated state retains the actual Run-41 combined Boolean and
    geometric member, alongside the rational IHO phase state and SEB latch. -/
structure M311IntegratedMemberState (n m : Nat) where
  oscillator : IHOPhaseState
  seb : SEBState
  member : CombinedMember n m

/-- IHO factor charts are read from the live Run-41 geometry, not rebuilt
    from a different six-coordinate toy encoding. -/
def memberFactorCharts {n m : Nat} (member : CombinedMember n m) :
    Fin m → FactorChart :=
  fun i => dynamicChartAsFactorChart (member.geometry i)

/-- Exact additive-incidence IHO operator over the current Run-41 member. -/
def ihoOperatorOfMember {n m : Nat} (member : CombinedMember n m) :
    Matrix (Fin m) (Fin m) ℤ :=
  fun i j => operatorEntry (memberFactorCharts member) i j

theorem ihoOperatorOfMember_symmetric {n m : Nat}
    (member : CombinedMember n m) (i j : Fin m) :
    ihoOperatorOfMember member i j = ihoOperatorOfMember member j i := by
  exact operatorEntry_symmetric (memberFactorCharts member) i j

theorem ihoOperatorOfMember_nonnegative {n m : Nat}
    (member : CombinedMember n m) (i j : Fin m) :
    0 ≤ ihoOperatorOfMember member i j := by
  exact operatorEntry_nonnegative (memberFactorCharts member) i j

/-- Every live geometric chart in a Run-41 member is a valid Plücker point. -/
theorem member_chart_coordinates_are_plucker {n m : Nat}
    (member : CombinedMember n m) (j : Fin m) :
    PluckerValid (member.geometry j).coordinates := by
  exact fromRows_plucker_valid (member.geometry j).row1 (member.geometry j).row2

/-- One integrated deterministic step. The exact Run-41 crossover, forced-bit
    projection, mutation, chart crossover and guarded shear are retained.
    The IHO phase uses the exact rational Cayley update; SEB uses the exact
    Channel-37 latch. The Channel-37 coordinate remains an explicit input,
    because the recovered source does not derive it from a full rotor equation. -/
def integratedMemberStep {n m : Nat}
    (f : IHOFrequency)
    (prior : M311IntegratedMemberState n m)
    (right : CombinedMember n m)
    (sameSource : ∀ j, (prior.member.geometry j).source = (right.geometry j).source)
    (fixed : Fin n → Option Bool)
    (crossMask flipMask : Fin n → Bool)
    (chartMask : Fin m → Bool)
    (sourceAxis targetAxis : Fin 4) (distinct : sourceAxis ≠ targetAxis)
    (amount : Int) (channel37Coordinate : ℚ) : M311IntegratedMemberState n m :=
  { oscillator := ihoCayleyStep f prior.oscillator
    seb := sebStep prior.seb channel37Coordinate
    member := combinedStep prior.member right sameSource fixed crossMask flipMask
      chartMask sourceAxis targetAxis distinct amount }

theorem integratedStep_preserves_forced {n m : Nat}
    (f : IHOFrequency) (prior : M311IntegratedMemberState n m)
    (right : CombinedMember n m)
    (sameSource : ∀ j, (prior.member.geometry j).source = (right.geometry j).source)
    (fixed : Fin n → Option Bool) (crossMask flipMask : Fin n → Bool)
    (chartMask : Fin m → Bool) (sourceAxis targetAxis : Fin 4)
    (distinct : sourceAxis ≠ targetAxis) (amount : Int) (x : ℚ)
    (i : Fin n) (value : Bool) (hfixed : fixed i = some value) :
    (integratedMemberStep f prior right sameSource fixed crossMask flipMask
      chartMask sourceAxis targetAxis distinct amount x).member.assignment i = value := by
  change assignmentTransition prior.member.assignment right.assignment
    crossMask flipMask fixed i = value
  exact assignmentTransition_preserves_forced prior.member.assignment right.assignment
    crossMask flipMask fixed i value hfixed

theorem integratedStep_geometry_plucker_valid {n m : Nat}
    (f : IHOFrequency) (prior : M311IntegratedMemberState n m)
    (right : CombinedMember n m)
    (sameSource : ∀ j, (prior.member.geometry j).source = (right.geometry j).source)
    (fixed : Fin n → Option Bool) (crossMask flipMask : Fin n → Bool)
    (chartMask : Fin m → Bool) (sourceAxis targetAxis : Fin 4)
    (distinct : sourceAxis ≠ targetAxis) (amount : Int) (x : ℚ) :
    ∀ j, PluckerValid
      ((integratedMemberStep f prior right sameSource fixed crossMask flipMask
        chartMask sourceAxis targetAxis distinct amount x).member.geometry j).coordinates := by
  exact combinedStep_geometry_plucker_valid prior.member right sameSource fixed
    crossMask flipMask chartMask sourceAxis targetAxis distinct amount

theorem integratedStep_iho_operator_symmetric {n m : Nat}
    (f : IHOFrequency) (prior : M311IntegratedMemberState n m)
    (right : CombinedMember n m)
    (sameSource : ∀ j, (prior.member.geometry j).source = (right.geometry j).source)
    (fixed : Fin n → Option Bool) (crossMask flipMask : Fin n → Bool)
    (chartMask : Fin m → Bool) (sourceAxis targetAxis : Fin 4)
    (distinct : sourceAxis ≠ targetAxis) (amount : Int) (x : ℚ)
    (i j : Fin m) :
    ihoOperatorOfMember
      (integratedMemberStep f prior right sameSource fixed crossMask flipMask
        chartMask sourceAxis targetAxis distinct amount x).member i j =
    ihoOperatorOfMember
      (integratedMemberStep f prior right sameSource fixed crossMask flipMask
        chartMask sourceAxis targetAxis distinct amount x).member j i := by
  exact ihoOperatorOfMember_symmetric _ i j

theorem integratedStep_updates_channel_coordinate {n m : Nat}
    (f : IHOFrequency) (prior : M311IntegratedMemberState n m)
    (right : CombinedMember n m)
    (sameSource : ∀ j, (prior.member.geometry j).source = (right.geometry j).source)
    (fixed : Fin n → Option Bool) (crossMask flipMask : Fin n → Bool)
    (chartMask : Fin m → Bool) (sourceAxis targetAxis : Fin 4)
    (distinct : sourceAxis ≠ targetAxis) (amount : Int) (x : ℚ) :
    (integratedMemberStep f prior right sameSource fixed crossMask flipMask
      chartMask sourceAxis targetAxis distinct amount x).seb.coordinate = x := rfl

end AshlynnNSIS.M311FrequencySEBIHO
