import M311_SAT_Witness_Verifier

/-!
# M-311 coordinated-resonance regression: exact Boolean proof

This is the previously recorded three-variable, seven-clause regression.
It proves an instance-specific fact: the initial assignment has one
violated clause; every single-coordinate flip still has one violated
clause; flipping x and z together yields a satisfying assignment.

This file does NOT claim universal SAT reachability, a polynomial bound,
or a causal IHO/Pluecker coupling law. It isolates the exact Boolean
escape obligation so the result can be checked by Lean's kernel.
-/

namespace M311
namespace Complexity
namespace SAT
namespace CoordinatedRegression

abbrev A := Assignment 3

private def x : Literal 3 := ⟨⟨0, by omega⟩, true⟩
private def y : Literal 3 := ⟨⟨1, by omega⟩, true⟩
private def z : Literal 3 := ⟨⟨2, by omega⟩, true⟩
private def nx : Literal 3 := ⟨⟨0, by omega⟩, false⟩
private def ny : Literal 3 := ⟨⟨1, by omega⟩, false⟩
private def nz : Literal 3 := ⟨⟨2, by omega⟩, false⟩

/-- The exact seven-clause regression CNF:
(¬y ∨ x ∨ x) ∧ (x ∨ z ∨ ¬z) ∧ (z ∨ ¬z ∨ ¬z) ∧
(y ∨ ¬x ∨ ¬x) ∧ (y ∨ ¬y ∨ z) ∧
(¬z ∨ ¬x ∨ ¬z) ∧ (x ∨ y ∨ x). -/
def regressionCNF : CNF 3 :=
  [[ny, x, x],
   [x, z, nz],
   [z, nz, nz],
   [y, nx, nx],
   [y, ny, z],
   [nz, nx, nz],
   [x, y, x]]

/-- Recorded local-trap assignment (x,y,z)=(0,1,1). -/
def initial : A := fun i => if i.val = 0 then false else true

/-- Flip exactly one Boolean coordinate. -/
def flip (a : A) (i : Fin 3) : A :=
  fun j => if j = i then !(a j) else a j

/-- Coordinated flip of x and z, leaving y unchanged. -/
def flipXZ (a : A) : A :=
  fun j => if j.val = 0 ∨ j.val = 2 then !(a j) else a j

/-- Exact number of unsatisfied clauses in this finite instance. -/
def violationCount (a : A) : Nat :=
  (regressionCNF.filter fun c => !(evalClause a c)).length

theorem initial_has_one_violation : violationCount initial = 1 := by
  decide

theorem x_single_flip_keeps_one_violation :
    violationCount (flip initial ⟨0, by omega⟩) = 1 := by
  decide

theorem y_single_flip_keeps_one_violation :
    violationCount (flip initial ⟨1, by omega⟩) = 1 := by
  decide

theorem z_single_flip_keeps_one_violation :
    violationCount (flip initial ⟨2, by omega⟩) = 1 := by
  decide

/-- No single-coordinate flip strictly reduces Boolean violation energy
from the recorded initial state. -/
theorem no_single_flip_reduces_energy :
    ∀ i : Fin 3,
      ¬ violationCount (flip initial i) < violationCount initial := by
  intro i
  fin_cases i <;> norm_num [initial_has_one_violation,
    x_single_flip_keeps_one_violation,
    y_single_flip_keeps_one_violation,
    z_single_flip_keeps_one_violation]

/-- The coordinated x-and-z flip is (1,1,0) and has zero violations. -/
theorem coordinated_xz_reaches_zero_energy :
    violationCount (flipXZ initial) = 0 := by
  decide

/-- The independent SAT witness checker accepts the coordinated state. -/
theorem coordinated_xz_is_verified_sat :
    checkWitness regressionCNF (flipXZ initial) = true := by
  decide

/-- The escape is strictly improving in Boolean violation energy. -/
theorem coordinated_escape_strictly_improves :
    violationCount (flipXZ initial) < violationCount initial := by
  rw [coordinated_xz_reaches_zero_energy, initial_has_one_violation]
  decide

end CoordinatedRegression
end SAT
end Complexity
end M311
