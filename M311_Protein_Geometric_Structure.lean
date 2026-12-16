import Mathlib

/-!
# M-311 protein geometric structure: exact finite certificates

This module formalizes a small, exact-arithmetic geometric layer for protein
conformations. A conformation is a residue-indexed list of 3D rational
coordinates. Experimental distance restraints are checked independently.

The module proves algebraic identities and verifier soundness. It does NOT
predict a protein fold, prove that a proposed conformation is biologically
realized, or establish polynomial-time protein folding or P = NP.
-/

namespace M311
namespace ProteinGeometry

/-- Exact rational 3D coordinate. Rational coordinates make the certificate
and its verifier reproducible; measured data must be rationalized with an
explicit precision/error policy before entering this layer. -/
structure Point3 where
  x : ℚ
  y : ℚ
  z : ℚ
  deriving DecidableEq, Repr

/-- Squared Euclidean distance, avoiding square roots in exact certificates. -/
def distSq (a b : Point3) : ℚ :=
  (a.x - b.x)^2 + (a.y - b.y)^2 + (a.z - b.z)^2

/-- Translating both points by the same vector preserves squared distance. -/
theorem distSq_translation (a b t : Point3) :
    distSq
      ⟨a.x + t.x, a.y + t.y, a.z + t.z⟩
      ⟨b.x + t.x, b.y + t.y, b.z + t.z⟩ = distSq a b := by
  simp [distSq]
  ring

/-- A residue-pair distance restraint with a closed interval of allowed
squared distances. The interval is supplied by experimental or curated data. -/
structure DistanceRestraint where
  residueA : ℕ
  residueB : ℕ
  lowerSq : ℚ
  upperSq : ℚ
  interval_ok : lowerSq ≤ upperSq

/-- A finite conformation: one exact coordinate per residue index. -/
abbrev Conformation (residueCount : ℕ) := Fin residueCount → Point3

/-- Independent predicate for one restraint. -/
def satisfies (c : Conformation n) (r : DistanceRestraint) : Prop :=
  r.lowerSq ≤ distSq (c ⟨r.residueA, by omega⟩) (c ⟨r.residueB, by omega⟩) ∧
  distSq (c ⟨r.residueA, by omega⟩) (c ⟨r.residueB, by omega⟩) ≤ r.upperSq

/-- The finite restraint set is satisfied when every supplied measurement
constraint is met. -/
def satisfiesAll (c : Conformation n) (rs : List DistanceRestraint) : Prop :=
  ∀ r, r ∈ rs → satisfies c r

/-- A Boolean checker for rational distance restraints. -/
def checkRestraint (c : Conformation n) (r : DistanceRestraint) : Bool :=
  decide (satisfies c r)

/-- A true result from the independent restraint checker is sound. -/
theorem checkRestraint_sound (c : Conformation n) (r : DistanceRestraint)
    (h : checkRestraint c r = true) : satisfies c r := by
  exact of_decide_eq_true h

/-- A true result from the all-restraints checker certifies every restraint. -/
def checkAll (c : Conformation n) (rs : List DistanceRestraint) : Bool :=
  rs.all (checkRestraint c)

/-- Soundness of the finite independent restraint checker. -/
theorem checkAll_sound (c : Conformation n) (rs : List DistanceRestraint)
    (h : checkAll c rs = true) : satisfiesAll c rs := by
  intro r hr
  have hall : ∀ r ∈ rs, checkRestraint c r = true := by
    simpa [checkAll, List.all_eq_true] using h
  exact checkRestraint_sound c r (hall r hr)

/-! ## Grassmannian / Plücker algebraic invariant -/

/-- A four-dimensional rational vector, used for a decomposable bivector. -/
structure Vec4 where
  a₁ : ℚ
  a₂ : ℚ
  a₃ : ℚ
  a₄ : ℚ
  deriving DecidableEq, Repr

/-- The six Plücker coordinates of the simple bivector u ∧ v. -/
structure Plucker6 where
  p₁₂ : ℚ
  p₁₃ : ℚ
  p₁₄ : ℚ
  p₂₃ : ℚ
  p₂₄ : ℚ
  p₃₄ : ℚ
  deriving DecidableEq, Repr

def pluckerOf (u v : Vec4) : Plucker6 :=
  ⟨u.a₁*v.a₂-u.a₂*v.a₁,
   u.a₁*v.a₃-u.a₃*v.a₁,
   u.a₁*v.a₄-u.a₄*v.a₁,
   u.a₂*v.a₃-u.a₃*v.a₂,
   u.a₂*v.a₄-u.a₄*v.a₂,
   u.a₃*v.a₄-u.a₄*v.a₃⟩

/-- Every decomposable bivector satisfies the Klein quadric equation. -/
theorem plucker_klein (u v : Vec4) :
    let p := pluckerOf u v
    p.p₁₂*p.p₃₄ - p.p₁₃*p.p₂₄ + p.p₁₄*p.p₂₃ = 0 := by
  simp [pluckerOf]
  ring

/-- Exact rational state record joining a conformation to its Plücker chart.
The chart is metadata/certificate, not by itself a complete atomic fold. -/
structure GeometricState (residueCount : ℕ) where
  coordinates : Conformation residueCount
  chart : Plucker6

/-- The independent verifier accepts only if all supplied experimental
distance restraints are satisfied. Other checks (chirality, bond geometry,
steric clashes, density/NMR fit) must be added as separate validators. -/
def verifiedByRestraints (s : GeometricState n)
    (rs : List DistanceRestraint) : Bool :=
  checkAll s.coordinates rs

theorem verifiedByRestraints_sound (s : GeometricState n)
    (rs : List DistanceRestraint)
    (h : verifiedByRestraints s rs = true) :
    satisfiesAll s.coordinates rs := by
  exact checkAll_sound s.coordinates rs h

end ProteinGeometry
end M311
