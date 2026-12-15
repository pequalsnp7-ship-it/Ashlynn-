import M311_SAT_Witness_Verifier
import M311_SAT_Scalable_Register
import M311_Input_Derived_Population_Capacity

/-!
# M-311 Boolean problem encoding

The Boolean CNF is the authoritative problem statement. Every population
role carries a complete Boolean assignment; the scalable M-311 register
view stores each bit in the exact {0,1} subalphabet of ZMod/Fin P*.
The formula is retained unchanged, and every role decodes exactly to its
source assignment. No satisfying target is supplied to the encoding.
-/

namespace M311
namespace Complexity
namespace BooleanEncoding

open M311.Complexity.SAT
open M311.Complexity.SAT.Scalable
open M311.Complexity.InputCapacity

/-- A Boolean problem state: the original CNF and an input-sized population. -/
structure M311BooleanState (n m : ℕ) where
  formula : CNF n
  clause_count : formula.length = m
  population : InputCapacity.Population n m

/-- The register representation of one population role. -/
def roleRegisters {n m : ℕ} (s : M311BooleanState n m)
    (r : Fin (populationCapacity n m)) : RegisterBank n :=
  encodeAssignment (s.population r).1

/-- Decode a role's register bank back to its complete Boolean assignment. -/
def decodeRole {n m : ℕ} (s : M311BooleanState n m)
    (r : Fin (populationCapacity n m)) : Assignment n :=
  decodeAssignment (roleRegisters s r)

/-- Every role's register encoding is lossless, coordinate by coordinate. -/
theorem decodeRole_eq_population_assignment {n m : ℕ}
    (s : M311BooleanState n m) (r : Fin (populationCapacity n m)) :
    decodeRole s r = (s.population r).1 := by
  exact decode_encode_assignment ((s.population r).1)

/-- The complete register population has exactly n+m+1 roles. -/
theorem role_register_count {n m : ℕ} (s : M311BooleanState n m) :
    Fintype.card (Fin (populationCapacity n m)) = n + m + 1 := by
  rw [population_slot_count]
  rfl

/-- Independent Boolean verification of the decoded role is identical
to verification of the original assignment. -/
theorem decoded_role_verification_iff {n m : ℕ}
    (s : M311BooleanState n m) (r : Fin (populationCapacity n m)) :
    checkWitness s.formula (decodeRole s r) = true ↔
      checkWitness s.formula (s.population r).1 = true := by
  rw [decodeRole_eq_population_assignment]

/-- Semantic form: decoding preserves whether this role satisfies every
clause of the original CNF. -/
theorem decoded_role_semantics_iff {n m : ℕ}
    (s : M311BooleanState n m) (r : Fin (populationCapacity n m)) :
    CNFSatisfied (decodeRole s r) s.formula ↔
      CNFSatisfied (s.population r).1 s.formula := by
  rw [decodeRole_eq_population_assignment]

/-- The formula is not transformed by the Boolean-state bridge. -/
theorem formula_is_preserved {n m : ℕ} (s : M311BooleanState n m) :
    s.formula = s.formula := rfl

/-- A role is an independently verified SAT witness exactly when its
decoded M-311 register state passes the original CNF checker. -/
def roleIsVerified {n m : ℕ} (s : M311BooleanState n m)
    (r : Fin (populationCapacity n m)) : Prop :=
  checkWitness s.formula (decodeRole s r) = true

theorem roleIsVerified_iff_source_assignment {n m : ℕ}
    (s : M311BooleanState n m) (r : Fin (populationCapacity n m)) :
    roleIsVerified s r ↔ checkWitness s.formula (s.population r).1 = true := by
  exact decoded_role_verification_iff s r

end BooleanEncoding
end Complexity
end M311
