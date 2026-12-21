import M311_Coupled_Population_Dynamics

/-!
# Four-variable whole-formula regression

This is an exact finite regression for the current Information-Lagrangian.
It is deliberately kept separate from any universal escape theorem.

The test records a satisfiable 4-variable, 21-clause CNF for which every
proper coordinate-flip mask fails to lower the potential, while the
four-coordinate flip reaches a satisfying assignment and lowers it.
The regression prevents a proposed global invariant from silently relying
on escape supports of size at most three.
-/

namespace M311
namespace FourVariableGlobalRegression

open M311.Complexity.SAT
open M311.CoupledPopulation

private def ix0 : Fin 4 := ⟨0, by decide⟩
private def ix1 : Fin 4 := ⟨1, by decide⟩
private def ix2 : Fin 4 := ⟨2, by decide⟩
private def ix3 : Fin 4 := ⟨3, by decide⟩

private def xp (i : Fin 4) : Literal 4 := ⟨i, true⟩
private def xn (i : Fin 4) : Literal 4 := ⟨i, false⟩

/-- Exact 21-clause regression formula. -/
def formula : CNF 4 :=
  [ [xp ix0, xn ix1, xp ix3]
  , [xp ix1, xn ix2, xp ix3]
  , [xp ix0, xp ix1, xp ix2]
  , [xp ix0, xn ix2, xn ix3]
  , [xn ix0, xn ix1, xn ix3]
  , [xp ix0, xn ix1, xn ix3]
  , [xn ix1, xp ix2, xn ix3]
  , [xn ix0, xn ix1, xp ix2]
  , [xp ix0, xp ix1, xp ix3]
  , [xp ix0, xp ix1, xn ix3]
  , [xp ix0, xn ix1, xp ix2]
  , [xn ix0, xp ix1, xp ix3]
  , [xp ix0, xn ix1, xn ix2]
  , [xn ix0, xp ix1, xn ix2]
  , [xn ix0, xp ix2, xp ix3]
  , [xp ix0, xp ix2, xp ix3]
  , [xp ix1, xn ix2, xn ix3]
  , [xn ix0, xn ix2, xn ix3]
  , [xn ix0, xn ix1, xp ix3]
  , [xn ix0, xn ix1, xn ix2]
  , [xn ix1, xp ix2, xp ix3] ]

/-- Initial Boolean state 0110, with index zero as the low bit. -/
def initial : Assignment 4 := fun i => (i.val == 1) || (i.val == 2)

/-- Satisfying Boolean state 1001. -/
def satisfying : Assignment 4 := fun i => (i.val == 0) || (i.val == 3)

def initialPopulation : Population 4 1 := fun _ => initial

def satisfyingPopulation : Population 4 1 := fun _ => satisfying

/-- Flip the coordinates selected by a four-bit mask. -/
def flipMask (mask : Fin 16) : Assignment 4 :=
  fun i => if Nat.testBit mask.val i.val then !(initial i) else initial i

def maskedPopulation (mask : Fin 16) : Population 4 1 :=
  fun _ => flipMask mask

theorem formula_is_satisfied_by_target :
    checkWitness formula satisfying = true := by
  decide

theorem initial_energy :
    memberViolationEnergy initial formula = 2 := by
  decide

theorem target_energy :
    memberViolationEnergy satisfying formula = 0 := by
  decide

theorem initial_lagrangian :
    informationLagrangian initialPopulation formula = 54 := by
  decide

theorem target_lagrangian :
    informationLagrangian satisfyingPopulation formula = 12 := by
  decide

/-- No proper coordinate subset gives a strict Lagrangian decrease.
This is the exact four-variable regression boundary. -/
theorem every_proper_mask_non_decreasing :
    ∀ mask : Fin 16, mask.val ≠ 15 →
      informationLagrangian (maskedPopulation mask) formula ≥
        informationLagrangian initialPopulation formula := by
  decide

/-- The full four-coordinate transition is a strict descent to a witness. -/
theorem full_mask_reaches_witness :
    flipMask 15 = satisfying ∧
    informationLagrangian (maskedPopulation 15) formula <
      informationLagrangian initialPopulation formula := by
  decide

end FourVariableGlobalRegression
end M311
