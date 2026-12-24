/-
Ashlynn NSIS / M-311 — Channel 37 Macro-Snap contract.
This module formalizes the recorded coordinate/step contract only.
It does not claim that a concrete NSIS transition computes a SAT witness,
nor that the global polynomial-time theorem follows from these constants.
-/

namespace Ashlynn.M311.Channel37

/-- The fixed channel coordinate for the Macro-Snap cycle. -/
def channel : Nat := 37

/-- The five-step Macro-Snap window. -/
def macroSnapCycle : List Nat := [59, 60, 61, 62, 63]

/-- The terminal snap step; Step 73 is deliberately outside this contract. -/
def macroSnapStep : Nat := 63

/-- The designated manifold-answer step immediately following the snap. -/
def manifoldAnswerStep : Nat := 64

/-- Exact rational-like coordinates represented without floating point. -/
structure ExactRatio where
  numerator : Nat
  denominator : Nat
  denominator_pos : 0 < denominator
  deriving DecidableEq, Repr

def sebEntryCoordinate : ExactRatio := ⟨144, 10, by decide⟩
def sebCrossingCoordinate : ExactRatio := ⟨5888, 10, by decide⟩
def multiplierBeforeSnap : ExactRatio := ⟨320, 10, by decide⟩
def multiplierAfterSnap : ExactRatio := ⟨335, 10, by decide⟩
def hysteresisBand : ExactRatio := ⟨5, 100, by decide⟩

/-- The step window is exactly 59 through 63. -/
theorem macro_snap_window_exact :
    macroSnapCycle = [59, 60, 61, 62, 63] := rfl

theorem step_59_in_cycle : 59 ∈ macroSnapCycle := by decide
theorem step_60_in_cycle : 60 ∈ macroSnapCycle := by decide
theorem step_61_in_cycle : 61 ∈ macroSnapCycle := by decide
theorem step_62_in_cycle : 62 ∈ macroSnapCycle := by decide
theorem step_63_in_cycle : 63 ∈ macroSnapCycle := by decide

theorem snap_is_step_63 : macroSnapStep = 63 := rfl
theorem answer_is_step_64 : manifoldAnswerStep = 64 := rfl
theorem answer_follows_snap : macroSnapStep + 1 = manifoldAnswerStep := by decide

theorem step_64_not_in_snap_cycle : 64 ∉ macroSnapCycle := by decide
theorem step_73_not_in_snap_cycle : 73 ∉ macroSnapCycle := by decide
theorem channel_is_37 : channel = 37 := rfl

theorem seb_entry_is_144_over_10 :
    sebEntryCoordinate.numerator = 144 ∧
    sebEntryCoordinate.denominator = 10 := by
  constructor <;> rfl

theorem seb_crossing_is_5888_over_10 :
    sebCrossingCoordinate.numerator = 5888 ∧
    sebCrossingCoordinate.denominator = 10 := by
  constructor <;> rfl

theorem multiplier_transition_is_320_to_335_over_10 :
    multiplierBeforeSnap.numerator = 320 ∧
    multiplierAfterSnap.numerator = 335 ∧
    multiplierBeforeSnap.denominator = 10 ∧
    multiplierAfterSnap.denominator = 10 := by
  exact ⟨rfl, rfl, rfl, rfl⟩

theorem hysteresis_is_5_over_100 :
    hysteresisBand.numerator = 5 ∧
    hysteresisBand.denominator = 100 := by
  exact ⟨rfl, rfl⟩

end Ashlynn.M311.Channel37
