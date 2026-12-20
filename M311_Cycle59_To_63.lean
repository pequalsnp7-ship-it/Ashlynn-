import Mathlib

/-!
Ashlynn NSIS / M-311: Cycle 59--63 transition contract.

This file formalizes the documented order and exact rational constants.
It does not invent the missing Newton-Rotor recurrence or claim that the
five gates are automatically satisfied by the current population update.
Cycle 63 can emit Macro-Snap only after all four preceding gates and an
independent verifier acceptance.
-/

namespace M311.Cycle59To63

abbrev Cycle := Fin 5

def cycleNumber (c : Cycle) : Nat := 59 + c.val

def startCoordinate : ℚ := 72 / 5
def horizonCoordinate : ℚ := 2944 / 5
def releaseCoordinate : ℚ := 2355 / 4
def multiplierBefore : ℚ := 32
def multiplierAfter : ℚ := 67 / 2
def hysteresis : ℚ := 1 / 20
def commutatorBound : ℚ := 142 / 1000000000

theorem cycle_numbers :
    (List.ofFn (fun i : Cycle => cycleNumber i)) = [59, 60, 61, 62, 63] := by
  decide

theorem exact_coordinate : horizonCoordinate = 588.8 := by norm_num [horizonCoordinate]

theorem exact_release_coordinate : releaseCoordinate = 588.75 := by
  norm_num [releaseCoordinate]

theorem exact_multiplier_transition :
    multiplierBefore = 32 ∧ multiplierAfter = 33.5 := by
  norm_num [multiplierBefore, multiplierAfter]

theorem hysteresis_exact : hysteresis = 0.05 := by
  norm_num [hysteresis]

/-- Evidence/gates accumulated at the five-cycle boundary. -/
structure Gates where
  multiplierShifted : Prop
  lieAligned : Prop
  commutatorSmall : Prop
  pluckerClosed : Prop
  horizonReached : Prop
  independentVerifierAccepted : Prop

/-- The documented stage order. The gate propositions are carried as
    evidence, not silently proved by this state-machine definition. -/
inductive Stage
  | cycle59
  | cycle60
  | cycle61
  | cycle62
  | cycle63
  | macroSnap
  deriving DecidableEq, Repr

noncomputable def advance (s : Stage) (g : Gates) : Stage := by
  classical
  exact match s with
  | .cycle59 => .cycle60
  | .cycle60 => if g.lieAligned ∧ g.commutatorSmall then .cycle61 else .cycle60
  | .cycle61 => if g.pluckerClosed then .cycle62 else .cycle61
  | .cycle62 => if g.horizonReached then .cycle63 else .cycle62
  | .cycle63 =>
      if g.multiplierShifted ∧ g.independentVerifierAccepted then .macroSnap
      else .cycle63
  | .macroSnap => .macroSnap

theorem cycle59_advances (g : Gates) :
    advance .cycle59 g = .cycle60 := by
  rfl

theorem cycle60_requires_alignment (g : Gates)
    (h : ¬ (g.lieAligned ∧ g.commutatorSmall)) :
    advance .cycle60 g = .cycle60 := by
  simp [advance, h]

theorem cycle61_requires_plucker_closure (g : Gates)
    (h : ¬ g.pluckerClosed) :
    advance .cycle61 g = .cycle61 := by
  simp [advance, h]

theorem cycle62_requires_horizon (g : Gates)
    (h : ¬ g.horizonReached) :
    advance .cycle62 g = .cycle62 := by
  simp [advance, h]

theorem macro_snap_requires_multiplier_and_verifier (g : Gates)
    (h : ¬ (g.multiplierShifted ∧ g.independentVerifierAccepted)) :
    advance .cycle63 g = .cycle63 := by
  simp [advance, h]

theorem macro_snap_only_after_cycle63 (g : Gates) :
    advance .cycle62 g ≠ .macroSnap := by
  simp [advance]

theorem cycle63_macro_snap_gate (g : Gates)
    (hm : g.multiplierShifted) (hv : g.independentVerifierAccepted) :
    advance .cycle63 g = .macroSnap := by
  simp [advance, hm, hv]

end M311.Cycle59To63
