import Mathlib
import Ashlynn_NSIS_M311_Candidate_Codec_Contract

/-!
Ashlynn NSIS / M-311 — exact Plücker-coordinate embedding for Gr(2,4).

This extends the existing `M311Codec.GeometryAudit.Plucker6Z` record and
therefore uses the same integer coordinate object already present in the
candidate-codec contract. Coordinate order is fixed as (12,13,14,23,24,34).
A pair of integer row vectors in Z^4 is embedded by its six 2x2 minors.

The theorem establishes the Grassmann–Plücker identity exactly. It does not
identify Plücker closure with Boolean satisfiability, nor does it claim that
the current M-311 population update preserves this embedding. Those require
separate encoder and transition-refinement theorems.
-/

namespace AshlynnNSIS.M311Codec.GeometryAudit

/-- Six-slot M-311 integer bivector, ordered (12,13,14,23,24,34). -/
abbrev BivectorInt := Fin 6 → ℤ

def i12 : Fin 6 := ⟨0, by decide⟩
def i13 : Fin 6 := ⟨1, by decide⟩
def i14 : Fin 6 := ⟨2, by decide⟩
def i23 : Fin 6 := ⟨3, by decide⟩
def i24 : Fin 6 := ⟨4, by decide⟩
def i34 : Fin 6 := ⟨5, by decide⟩

/-- Pack the existing named-coordinate structure into M-311's six slots. -/
def toBivector (p : Plucker6Z) : BivectorInt := fun i =>
  if i.val = 0 then p.p12 else
  if i.val = 1 then p.p13 else
  if i.val = 2 then p.p14 else
  if i.val = 3 then p.p23 else
  if i.val = 4 then p.p24 else p.p34

/-- Recover the named Plücker coordinates from the six-slot representation. -/
def ofBivector (v : BivectorInt) : Plucker6Z :=
  ⟨v i12, v i13, v i14, v i23, v i24, v i34⟩

def bivectorResidual (v : BivectorInt) : ℤ := pluckerResidual (ofBivector v)

def BivectorPluckerValid (v : BivectorInt) : Prop := bivectorResidual v = 0

@[simp] theorem ofBivector_toBivector (p : Plucker6Z) :
    ofBivector (toBivector p) = p := by
  cases p
  simp [ofBivector, toBivector, i12, i13, i14, i23, i24, i34]

@[simp] theorem bivectorResidual_toBivector (p : Plucker6Z) :
    bivectorResidual (toBivector p) = pluckerResidual p := by
  simp [bivectorResidual]

/-- Six exact Plücker coordinates: the 2x2 minors of two rows in Z^4. -/
def fromRows (a b : Fin 4 → ℤ) : Plucker6Z :=
  { p12 := a 0 * b 1 - a 1 * b 0
    p13 := a 0 * b 2 - a 2 * b 0
    p14 := a 0 * b 3 - a 3 * b 0
    p23 := a 1 * b 2 - a 2 * b 1
    p24 := a 1 * b 3 - a 3 * b 1
    p34 := a 2 * b 3 - a 3 * b 2 }

/-- Exact Grassmann–Plücker identity for every wedge a ∧ b. -/
theorem fromRows_plucker_valid (a b : Fin 4 → ℤ) :
    PluckerValid (fromRows a b) := by
  simp [PluckerValid, pluckerResidual, fromRows]
  ring

/-- Same identity directly in the six-slot M-311 bivector representation. -/
theorem fromRows_bivector_plucker_valid (a b : Fin 4 → ℤ) :
    BivectorPluckerValid (toBivector (fromRows a b)) := by
  rw [bivectorResidual_toBivector]
  exact fromRows_plucker_valid a b

/-- Scaling all six coordinates by c scales the quadratic residual by c^2. -/
def scalePlucker (c : ℤ) (p : Plucker6Z) : Plucker6Z :=
  ⟨c * p.p12, c * p.p13, c * p.p14,
   c * p.p23, c * p.p24, c * p.p34⟩

theorem pluckerResidual_scale (c : ℤ) (p : Plucker6Z) :
    pluckerResidual (scalePlucker c p) = c ^ 2 * pluckerResidual p := by
  simp [pluckerResidual, scalePlucker]
  ring

theorem scalePlucker_preserves_validity (c : ℤ) (p : Plucker6Z)
    (h : PluckerValid p) : PluckerValid (scalePlucker c p) := by
  change pluckerResidual (scalePlucker c p) = 0
  rw [pluckerResidual_scale, h]
  simp

/-- The zero Plücker point is valid; geometric closure alone is not SAT. -/
theorem zeroPlucker_valid_exact : PluckerValid zeroPlucker := by
  decide

/-- A nonzero decomposable point obtained from the first two basis vectors. -/
def e1 : Fin 4 → ℤ := fun i => if i.val = 0 then 1 else 0
def e2 : Fin 4 → ℤ := fun i => if i.val = 1 then 1 else 0

theorem basisWedge_coordinates :
    fromRows e1 e2 = ⟨1, 0, 0, 0, 0, 0⟩ := by
  ext <;> norm_num [fromRows, e1, e2]

theorem basisWedge_nonzero : fromRows e1 e2 ≠ zeroPlucker := by
  intro h
  have h12 := congrArg Plucker6Z.p12 h
  norm_num [basisWedge_coordinates, zeroPlucker] at h12

end AshlynnNSIS.M311Codec.GeometryAudit
