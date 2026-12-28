import M311_Plucker_Klein

namespace M311
namespace Geometry

/--
The six Plücker coordinates obtained from two vectors in a free
four-dimensional module. This is the decomposable-bivector construction,
not an arbitrary six-tuple.
-/
def pluckerFromVectors (u v : Fin 4 → ℤ) : PluckerCoordinates :=
  ⟨u 0 * v 1 - u 1 * v 0,
   u 0 * v 2 - u 2 * v 0,
   u 0 * v 3 - u 3 * v 0,
   u 1 * v 2 - u 2 * v 1,
   u 1 * v 3 - u 3 * v 1,
   u 2 * v 3 - u 3 * v 2⟩

/-- Every decomposable bivector satisfies the Gr(2,4) Klein equation. -/
theorem decomposable_plucker_coordinates_obey_klein
    (u v : Fin 4 → ℤ) :
    KleinRelation (pluckerFromVectors u v) := by
  unfold KleinRelation pluckerFromVectors
  ring

/--
The non-standard product [14][23] straightens by the Gr(2,4)
Plücker relation to [13][24] - [12][34].
-/
theorem plucker_degree_two_straightening
    (p : PluckerCoordinates)
    (h : KleinRelation p) :
    p.p14 * p.p23 = p.p13 * p.p24 - p.p12 * p.p34 := by
  unfold KleinRelation at h
  linarith

/-- The straightening identity is equivalent to the Klein relation. -/
theorem plucker_degree_two_straightening_iff
    (p : PluckerCoordinates) :
    p.p14 * p.p23 = p.p13 * p.p24 - p.p12 * p.p34
      ↔ KleinRelation p := by
  unfold KleinRelation
  constructor <;> intro h <;> linarith

/-- The degree-two straightening identity holds for actual decomposable data. -/
theorem decomposable_degree_two_straightening
    (u v : Fin 4 → ℤ) :
    (pluckerFromVectors u v).p14 * (pluckerFromVectors u v).p23 =
      (pluckerFromVectors u v).p13 * (pluckerFromVectors u v).p24 -
      (pluckerFromVectors u v).p12 * (pluckerFromVectors u v).p34 := by
  exact plucker_degree_two_straightening
    (pluckerFromVectors u v)
    (decomposable_plucker_coordinates_obey_klein u v)

end Geometry
end M311
