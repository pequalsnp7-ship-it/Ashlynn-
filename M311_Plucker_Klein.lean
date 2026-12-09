import Mathlib

namespace M311
namespace Geometry

/-!
Concrete six-coordinate Plücker representation for Gr(2,4).

This module retains the original integer-coordinate API and adds the reusable
bilinear wedge encoder used by the protein/geometry bridge. The six coordinates
are explicit, and the Klein relation is proved from the minors by ring
normalization. The same theorem is instantiated over the M-311 residue ring.

Scope: exact algebraic encoding and coordinate predicates. This does not prove
that a physical system follows these coordinates, that a SAT population reaches
a witness, or that M-311 changes SHA-256d/Bitcoin consensus.
-/

/-- Legacy integer-coordinate record retained for downstream compatibility. -/
structure PluckerCoordinates where
  p12 : ℤ
  p13 : ℤ
  p14 : ℤ
  p23 : ℤ
  p24 : ℤ
  p34 : ℤ
  deriving DecidableEq, Repr

/-- The Plücker relation in the project's fixed sign convention. -/
def KleinRelation (p : PluckerCoordinates) : Prop :=
  p.p12 * p.p34 - p.p13 * p.p24 + p.p14 * p.p23 = 0

instance (p : PluckerCoordinates) : Decidable (KleinRelation p) := by
  unfold KleinRelation
  infer_instance

/-- Scaling all six integer Plücker coordinates preserves the Klein relation. -/
def scale (c : ℤ) (p : PluckerCoordinates) : PluckerCoordinates :=
  ⟨c*p.p12, c*p.p13, c*p.p14, c*p.p23, c*p.p24, c*p.p34⟩

theorem klein_relation_scale
    (c : ℤ) (p : PluckerCoordinates)
    (h : KleinRelation p) :
    KleinRelation (scale c p) := by
  unfold KleinRelation scale at *
  calc
    (c * p.p12) * (c * p.p34) -
        (c * p.p13) * (c * p.p24) +
        (c * p.p14) * (c * p.p23)
      = c * c * (p.p12 * p.p34 - p.p13 * p.p24 + p.p14 * p.p23) := by ring
    _ = 0 := by rw [h]; ring

theorem zero_on_klein :
    KleinRelation ⟨0, 0, 0, 0, 0, 0⟩ := by
  simp [KleinRelation]

theorem basis12_on_klein :
    KleinRelation ⟨1, 0, 0, 0, 0, 0⟩ := by
  simp [KleinRelation]

/-! ## Reusable Gr(2,4) wedge encoder -/

abbrev Vec4 (R : Type*) := Fin 4 → R

/-- Generic six-coordinate bivector, ordered p12,p13,p14,p23,p24,p34. -/
structure Plucker6 (R : Type*) where
  p12 : R
  p13 : R
  p14 : R
  p23 : R
  p24 : R
  p34 : R
  deriving DecidableEq, Repr

/-- The Klein equation over any commutative ring. -/
def KleinEquation [CommRing R] (p : Plucker6 R) : Prop :=
  p.p12 * p.p34 - p.p13 * p.p24 + p.p14 * p.p23 = 0

/-- Extensionality for the six explicitly stored Plücker coordinates. -/
@[ext] theorem Plucker6.ext {R : Type*} {p q : Plucker6 R}
    (h12 : p.p12 = q.p12) (h13 : p.p13 = q.p13)
    (h14 : p.p14 = q.p14) (h23 : p.p23 = q.p23)
    (h24 : p.p24 = q.p24) (h34 : p.p34 = q.p34) : p = q := by
  cases p
  cases q
  simp_all

/-- The six 2x2 minors of the two spanning vectors u and v. -/
def pluckerEncode [CommRing R] (u v : Vec4 R) : Plucker6 R where
  p12 := u 0 * v 1 - u 1 * v 0
  p13 := u 0 * v 2 - u 2 * v 0
  p14 := u 0 * v 3 - u 3 * v 0
  p23 := u 1 * v 2 - u 2 * v 1
  p24 := u 1 * v 3 - u 3 * v 1
  p34 := u 2 * v 3 - u 3 * v 2

theorem pluckerEncode_p12 [CommRing R] (u v : Vec4 R) :
    (pluckerEncode u v).p12 = u 0 * v 1 - u 1 * v 0 := rfl

theorem pluckerEncode_p13 [CommRing R] (u v : Vec4 R) :
    (pluckerEncode u v).p13 = u 0 * v 2 - u 2 * v 0 := rfl

theorem pluckerEncode_p14 [CommRing R] (u v : Vec4 R) :
    (pluckerEncode u v).p14 = u 0 * v 3 - u 3 * v 0 := rfl

theorem pluckerEncode_p23 [CommRing R] (u v : Vec4 R) :
    (pluckerEncode u v).p23 = u 1 * v 2 - u 2 * v 1 := rfl

theorem pluckerEncode_p24 [CommRing R] (u v : Vec4 R) :
    (pluckerEncode u v).p24 = u 1 * v 3 - u 3 * v 1 := rfl

theorem pluckerEncode_p34 [CommRing R] (u v : Vec4 R) :
    (pluckerEncode u v).p34 = u 2 * v 3 - u 3 * v 2 := rfl

/-- Every encoded wedge is on the Klein quadric. -/
theorem pluckerEncode_klein [CommRing R] (u v : Vec4 R) :
    KleinEquation (pluckerEncode u v) := by
  simp only [KleinEquation, pluckerEncode]
  ring

/-- A six-coordinate bivector is decomposable when it is a single wedge. -/
def Decomposable [CommRing R] (p : Plucker6 R) : Prop :=
  ∃ u v : Vec4 R, pluckerEncode u v = p

theorem decomposable_implies_klein [CommRing R]
    (p : Plucker6 R) (h : Decomposable p) :
    KleinEquation p := by
  rcases h with ⟨u, v, huv⟩
  rw [← huv]
  exact pluckerEncode_klein u v

/-- Swapping spanning vectors negates all six wedge coordinates. -/
theorem pluckerEncode_swap [CommRing R] (u v : Vec4 R) :
    pluckerEncode v u =
      { p12 := -(pluckerEncode u v).p12
        p13 := -(pluckerEncode u v).p13
        p14 := -(pluckerEncode u v).p14
        p23 := -(pluckerEncode u v).p23
        p24 := -(pluckerEncode u v).p24
        p34 := -(pluckerEncode u v).p34 } := by
  ext <;> simp [pluckerEncode] <;> ring

/-- Scaling the second spanning vector scales the resulting bivector. -/
theorem pluckerEncode_scale_right [CommRing R]
    (u v : Vec4 R) (c : R) :
    pluckerEncode u (fun i => c * v i) =
      { p12 := c * (pluckerEncode u v).p12
        p13 := c * (pluckerEncode u v).p13
        p14 := c * (pluckerEncode u v).p14
        p23 := c * (pluckerEncode u v).p23
        p24 := c * (pluckerEncode u v).p24
        p34 := c * (pluckerEncode u v).p34 } := by
  ext <;> simp [pluckerEncode] <;> ring

/-- Linearly dependent spanning vectors encode the zero bivector. -/
theorem pluckerEncode_dependent_zero [CommRing R]
    (u : Vec4 R) (c : R) :
    pluckerEncode u (fun i => c * u i) =
      { p12 := 0, p13 := 0, p14 := 0,
        p23 := 0, p24 := 0, p34 := 0 } := by
  ext <;> simp [pluckerEncode] <;> ring

/-! ## M-311 residue-ring instantiation -/

/-- The specified M-311 modulus P* = 2^311 - 45. -/
def m311Modulus : Nat := 2 ^ 311 - 45

/-- Residues modulo P*. This is a quotient commutative ring;
    no primality claim is made by this definition. -/
abbrev M311Residue := ZMod m311Modulus

/-- The same six-minor encoder over ZMod P*. -/
def pluckerEncodeM311 (u v : Vec4 M311Residue) :
    Plucker6 M311Residue :=
  pluckerEncode u v

theorem pluckerEncodeM311_klein
    (u v : Vec4 M311Residue) :
    KleinEquation (pluckerEncodeM311 u v) :=
  pluckerEncode_klein u v

/-! ## Homogeneous coordinate bridge -/

/-- Integer homogeneous lift [10x : 10y : 10z : 10]. -/
def homogeneousLift (x y z : ℤ) : Vec4 ℤ :=
  fun i =>
    match i.val with
    | 0 => 10 * x
    | 1 => 10 * y
    | 2 => 10 * z
    | _ => 10

/-- Plücker coordinates of the line generated by two homogeneous lifts. -/
def homogeneousPairPlucker
    (a b : ℤ × ℤ × ℤ) : Plucker6 ℤ :=
  pluckerEncode
    (homogeneousLift a.1 a.2.1 a.2.2)
    (homogeneousLift b.1 b.2.1 b.2.2)

theorem homogeneousPairPlucker_klein
    (a b : ℤ × ℤ × ℤ) :
    KleinEquation (homogeneousPairPlucker a b) := by
  exact pluckerEncode_klein _ _

/-! ## Protein/contact threshold bridge -/

/-- Squared Euclidean distance after the project's 10-units-per-Å scaling. -/
def scaledDistanceSquared
    (x y : Fin 3 → ℤ) : ℤ :=
  ∑ i : Fin 3, (10 * x i - 10 * y i) ^ 2

/-- The 8 Å contact cutoff at scale 10 is the exact integer bound 80²=6400. -/
def proteinContact8A (x y : Fin 3 → ℤ) : Prop :=
  scaledDistanceSquared x y ≤ 6400

instance proteinContact8A_decidable
    (x y : Fin 3 → ℤ) :
    Decidable (proteinContact8A x y) := by
  unfold proteinContact8A scaledDistanceSquared
  infer_instance

/-- Six coordinates remain explicitly available for independent comparison. -/
def pluckerCoordinatesAgree
    (p q : Plucker6 ℤ) : Prop :=
  p.p12 = q.p12 ∧ p.p13 = q.p13 ∧ p.p14 = q.p14 ∧
  p.p23 = q.p23 ∧ p.p24 = q.p24 ∧ p.p34 = q.p34

theorem pluckerCoordinatesAgree_refl (p : Plucker6 ℤ) :
    pluckerCoordinatesAgree p p := by
  simp [pluckerCoordinatesAgree]

end Geometry
end M311
