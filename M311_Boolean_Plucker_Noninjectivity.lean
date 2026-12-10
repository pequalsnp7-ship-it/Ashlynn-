import M311_Unified_Boolean_Plucker_IHO_SEB

/-!
# Boolean-to-Pluecker projection: explicit information-loss counterexample

The current Boolean-to-Gr(2,4) map sends the first four assignment bits to
one vector and the last four to another, then stores their six wedge minors.
If the first vector is zero, every wedge coordinate is zero regardless of
the second vector. Thus this six-coordinate projection is not injective.
This is a concrete limitation, not a claim that no richer encoding is possible.
-/

namespace M311
namespace Unified

open M311.Complexity.SAT
open M311.Geometry
open M311.Encoding

/-- Assignment with every bit false. -/
def allFalseAssignment : Assignment 8 := fun _ => false

/-- Assignment differing only in its final Boolean bit. -/
def finalBitAssignment : Assignment 8 :=
  fun i => decide (i.val = 7)

/-- The two source Boolean assignments are distinct. -/
theorem allFalse_ne_finalBit :
    allFalseAssignment ≠ finalBitAssignment := by
  intro h
  have hh := congrFun h ⟨7, by omega⟩
  simp [allFalseAssignment, finalBitAssignment] at hh

/-- Nevertheless, their six Pluecker minors coincide: the left vector is
zero in both cases, so the wedge vanishes independently of the right vector. -/
theorem boolean_plucker_projection_collision :
    assignmentPlucker allFalseAssignment =
      assignmentPlucker finalBitAssignment := by
  funext i
  fin_cases i <;>
    simp [assignmentPlucker, assignmentLeft, assignmentRight,
      boolResidue, allFalseAssignment, finalBitAssignment,
      M311.Geometry.pluckerEncode, M311.Encoding.packPlucker] <;> norm_num

/-- The Boolean-to-Pluecker projection is not injective on 8-bit assignments. -/
theorem boolean_plucker_projection_not_injective :
    ∃ a b : Assignment 8, a ≠ b ∧
      assignmentPlucker a = assignmentPlucker b := by
  exact ⟨allFalseAssignment, finalBitAssignment,
    allFalse_ne_finalBit, boolean_plucker_projection_collision⟩

end Unified
end M311
