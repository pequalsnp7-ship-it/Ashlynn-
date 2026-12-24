import Mathlib

/-!
Ashlynn NSIS / M-311: flattened rotor trajectory interface.

This module records a kernel-checkable *contract* for a generated trajectory.
It deliberately does not invent Newton Rotor update equations or prove that
the contract is inhabited.  A concrete recurrence and a proof that it
satisfies this contract must be supplied by the rotor implementation.
-/

namespace Ashlynn.M311.FlattenedRotorBridge

/-- Exact rational calibration values. -/
def channel37 : Nat := 37
def entryCoordinate : ℚ := 144 / 10
def crossingCoordinate : ℚ := 5888 / 10
def multiplierBefore : ℚ := 320 / 10
def multiplierAfter : ℚ := 335 / 10
def hysteresisWidth : ℚ := 5 / 100
def releaseCoordinate : ℚ := crossingCoordinate - hysteresisWidth
def snapStep : Nat := 63
def answerStep : Nat := 64
def macroSnapSteps : List Nat := [59, 60, 61, 62, 63]


/-- Boolean variables are encoded as exact integer bits. -/
def bitValue : Bool → ℤ
  | false => 0
  | true => 1

/-- A literal preserves Boolean negation exactly. -/
def literalValue (variable negated : Bool) : Bool :=
  if negated then !variable else variable

/-- The Boolean state after a selected variable toggle. -/
def toggledLiteralValue (variable negated direction : Bool) : Bool :=
  literalValue (if direction then !variable else variable) negated

/-- Exact integer change in one literal's Boolean value. -/
def literalDelta (variable negated direction : Bool) : ℤ :=
  bitValue (toggledLiteralValue variable negated direction) -
    bitValue (literalValue variable negated)

/-- Direct change in the product score of a three-literal clause. -/
def clauseResponseDirect (u₁ u₂ u₃ d₁ d₂ d₃ : ℤ) : ℤ :=
  (u₁ + d₁) * (u₂ + d₂) * (u₃ + d₃) - u₁ * u₂ * u₃

/-- Fully expanded response, including pairwise and triple interactions. -/
def clauseResponseExpanded (u₁ u₂ u₃ d₁ d₂ d₃ : ℤ) : ℤ :=
  d₁ * u₂ * u₃ + u₁ * d₂ * u₃ + u₁ * u₂ * d₃ +
  d₁ * d₂ * u₃ + d₁ * u₂ * d₃ + u₁ * d₂ * d₃ +
  d₁ * d₂ * d₃

theorem clause_response_exact
    (u₁ u₂ u₃ d₁ d₂ d₃ : ℤ) :
    clauseResponseDirect u₁ u₂ u₃ d₁ d₂ d₃ =
      clauseResponseExpanded u₁ u₂ u₃ d₁ d₂ d₃ := by
  unfold clauseResponseDirect clauseResponseExpanded
  ring

/-- Boolean-specialized clause response, derived from the encoded state. -/
def booleanClauseResponse
    (a b c negA negB negC dirA dirB dirC : Bool) : ℤ :=
  clauseResponseDirect
    (bitValue (literalValue a negA))
    (bitValue (literalValue b negB))
    (bitValue (literalValue c negC))
    (literalDelta a negA dirA)
    (literalDelta b negB dirB)
    (literalDelta c negC dirC)

theorem boolean_clause_response_expands
    (a b c negA negB negC dirA dirB dirC : Bool) :
    booleanClauseResponse a b c negA negB negC dirA dirB dirC =
      clauseResponseExpanded
        (bitValue (literalValue a negA))
        (bitValue (literalValue b negB))
        (bitValue (literalValue c negC))
        (literalDelta a negA dirA)
        (literalDelta b negB dirB)
        (literalDelta c negC dirC) := by
  unfold booleanClauseResponse
  exact clause_response_exact _ _ _ _ _ _

/-- A rotor state exposes only its step, scalar coordinate, and multiplier. -/
structure RotorState where
  step : Nat
  coordinate : ℚ
  multiplier : ℚ
  deriving DecidableEq, Repr

/--
A trajectory certificate is parameterized by the actual elliptical-manifold
predicate.  The predicate is intentionally supplied by the concrete geometry
module; this file does not substitute a guessed ellipse equation.
-/
structure TrajectoryCertificate (onEllipticalM311 : ℚ → Prop) where
  state : Nat → RotorState
  update : Nat → RotorState → RotorState
  initial_state : state 0 = ⟨0, entryCoordinate, multiplierBefore⟩
  recurrence : ∀ n, n < answerStep →
    state (n + 1) = update n (state n)
  step_indexed : ∀ n, (state n).step = n
  on_manifold : ∀ n, n ≤ answerStep →
    onEllipticalM311 (state n).coordinate
  ordered_coordinate : ∀ n, n < answerStep →
    (state n).coordinate ≤ (state (n + 1)).coordinate
  crossing_step : Nat
  crossing_before_snap : crossing_step ≤ snapStep
  crossing_exact : (state crossing_step).coordinate = crossingCoordinate
  multiplier_change_step : Nat
  multiplier_change_in_snap_window :
    multiplier_change_step ∈ macroSnapSteps
  multiplier_before_exact :
    (state multiplier_change_step).multiplier = multiplierBefore
  multiplier_after_exact :
    (state (multiplier_change_step + 1)).multiplier = multiplierAfter
  snap_multiplier_exact : (state snapStep).multiplier = multiplierAfter
  answer_follows_snap : (state answerStep).step = answerStep

/-- The recorded macro-snap window is exactly steps 59 through 63. -/
theorem macro_snap_window_exact :
    macroSnapSteps = [59, 60, 61, 62, 63] := rfl

theorem snap_step_exact : snapStep = 63 := rfl
theorem answer_step_exact : answerStep = 64 := rfl
theorem answer_is_next_step : snapStep + 1 = answerStep := by decide
theorem channel_coordinate_exact : channel37 = 37 := rfl

theorem entry_coordinate_exact : entryCoordinate = (72 : ℚ) / 5 := by
  norm_num [entryCoordinate]

theorem crossing_coordinate_exact :
    crossingCoordinate = (2944 : ℚ) / 5 := by
  norm_num [crossingCoordinate]

theorem multiplier_before_exact : multiplierBefore = 32 := by
  norm_num [multiplierBefore]

theorem multiplier_after_exact : multiplierAfter = (67 : ℚ) / 2 := by
  norm_num [multiplierAfter]

theorem hysteresis_exact : hysteresisWidth = (1 : ℚ) / 20 := by
  norm_num [hysteresisWidth]

theorem release_coordinate_exact :
    releaseCoordinate = (11775 : ℚ) / 20 := by
  norm_num [releaseCoordinate, crossingCoordinate, hysteresisWidth]

/-- The crossing coordinate is not a maximum or stopping ceiling. -/
theorem crossing_is_not_a_ceiling :
    ∀ x : ℚ, crossingCoordinate ≤ x → ∃ y : ℚ, x < y := by
  intro x hx
  exact ⟨x + 1, by linarith⟩

theorem crossing_precedes_or_equals_snap
    (onEllipticalM311 : ℚ → Prop)
    (t : TrajectoryCertificate onEllipticalM311) :
    t.crossing_step ≤ snapStep := t.crossing_before_snap

theorem trajectory_starts_at_14_4
    (onEllipticalM311 : ℚ → Prop)
    (t : TrajectoryCertificate onEllipticalM311) :
    (t.state 0).coordinate = entryCoordinate := by
  rw [t.initial_state]

theorem trajectory_crosses_588_8
    (onEllipticalM311 : ℚ → Prop)
    (t : TrajectoryCertificate onEllipticalM311) :
    (t.state t.crossing_step).coordinate = crossingCoordinate :=
  t.crossing_exact

theorem trajectory_has_post_change_multiplier_at_snap
    (onEllipticalM311 : ℚ → Prop)
    (t : TrajectoryCertificate onEllipticalM311) :
    (t.state snapStep).multiplier = multiplierAfter :=
  t.snap_multiplier_exact

theorem trajectory_answer_is_step_64
    (onEllipticalM311 : ℚ → Prop)
    (t : TrajectoryCertificate onEllipticalM311) :
    (t.state answerStep).step = 64 := by
  rw [t.answer_follows_snap]
  rfl

end Ashlynn.M311.FlattenedRotorBridge
