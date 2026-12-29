import Mathlib
import Ashlynn_NSIS_M311_Factor_Encoding

/-!
Ashlynn NSIS / M-311 — canonical additive-incidence IHO operator.

This module matches the exact integer incidence multiplicity used by the
Run-16 Python SAT population and the C++ Grassmannian implementation:

  1[shared variable] + 1[shared clause] ∈ {0,1,2}.

The older `Ashlynn_NSIS_M311_SEB_IHO_Grassmannian.lean` remains preserved as a
legacy OR-incidence specification.  It is not silently treated as the same
operator.  This module proves exact symmetry and nonnegativity of the weight
and of the corresponding degree-diagonal operator.  It does not prove that
spectral data causes SAT progress or that the floating-point Jacobi routine
is certified.
-/

namespace AshlynnNSIS.M311IHOAdditive

open AshlynnNSIS.M311FactorEncoding

/-- Additive source-incidence multiplicity: zero, one, or two. -/
def incidenceMultiplicity (x y : LiteralFactor) : Int :=
  (if x.variableIndex = y.variableIndex then 1 else 0) +
  (if x.clauseIndex = y.clauseIndex then 1 else 0)

theorem incidenceMultiplicity_symmetric (x y : LiteralFactor) :
    incidenceMultiplicity x y = incidenceMultiplicity y x := by
  simp [incidenceMultiplicity, eq_comm]

theorem incidenceMultiplicity_bounds (x y : LiteralFactor) :
    0 ≤ incidenceMultiplicity x y ∧ incidenceMultiplicity x y ≤ 2 := by
  by_cases hv : x.variableIndex = y.variableIndex
  · by_cases hc : x.clauseIndex = y.clauseIndex
    · simp [incidenceMultiplicity, hv, hc]
    · simp [incidenceMultiplicity, hv, hc]
  · by_cases hc : x.clauseIndex = y.clauseIndex
    · simp [incidenceMultiplicity, hv, hc]
    · simp [incidenceMultiplicity, hv, hc]

/-- Exact integer inner product of the six ordered Plücker coordinates. -/
def pluckerDot (x y : Plucker6) : Int :=
  ∑ i : Fin 6, x i * y i

theorem pluckerDot_symmetric (x y : Plucker6) :
    pluckerDot x y = pluckerDot y x := by
  simp [pluckerDot, mul_comm]

/-- Exact Run-16 IHO edge weight, retaining both incidence contributions. -/
def ihoWeight (x y : FactorChart) : Int :=
  incidenceMultiplicity x.1 y.1 *
    (1 + (Int.natAbs (pluckerDot x.2 y.2) : Int))

theorem ihoWeight_symmetric (x y : FactorChart) :
    ihoWeight x y = ihoWeight y x := by
  change incidenceMultiplicity x.1 y.1 *
      (1 + (Int.natAbs (pluckerDot x.2 y.2) : Int)) =
    incidenceMultiplicity y.1 x.1 *
      (1 + (Int.natAbs (pluckerDot y.2 x.2) : Int))
  rw [incidenceMultiplicity_symmetric x.1 y.1]
  rw [pluckerDot_symmetric x.2 y.2]

theorem ihoWeight_nonnegative (x y : FactorChart) : 0 ≤ ihoWeight x y := by
  unfold ihoWeight
  have hinc : 0 ≤ incidenceMultiplicity x.1 y.1 :=
    (incidenceMultiplicity_bounds x.1 y.1).1
  have hgeom : 0 ≤ (1 : Int) + (Int.natAbs (pluckerDot x.2 y.2) : Int) := by
    positivity
  exact mul_nonneg hinc hgeom

/-- No self-edge: the diagonal is the sum of all other edge weights. -/
def edgeWeight {n : Nat} (charts : Fin n → FactorChart)
    (i j : Fin n) : Int :=
  if i = j then 0 else ihoWeight (charts i) (charts j)

def weightedDegree {n : Nat} (charts : Fin n → FactorChart)
    (i : Fin n) : Int :=
  ∑ j : Fin n, edgeWeight charts i j

/-- Exact integer matrix used by the Python/C++ signless-Laplacian layout. -/
def operatorEntry {n : Nat} (charts : Fin n → FactorChart)
    (i j : Fin n) : Int :=
  if i = j then weightedDegree charts i else ihoWeight (charts i) (charts j)

theorem edgeWeight_nonnegative {n : Nat} (charts : Fin n → FactorChart)
    (i j : Fin n) : 0 ≤ edgeWeight charts i j := by
  by_cases h : i = j
  · simp [edgeWeight, h]
  · simp [edgeWeight, h, ihoWeight_nonnegative]

theorem weightedDegree_nonnegative {n : Nat} (charts : Fin n → FactorChart)
    (i : Fin n) : 0 ≤ weightedDegree charts i := by
  unfold weightedDegree
  apply Finset.sum_nonneg
  intro j hj
  exact edgeWeight_nonnegative charts i j

theorem operatorEntry_nonnegative {n : Nat} (charts : Fin n → FactorChart)
    (i j : Fin n) : 0 ≤ operatorEntry charts i j := by
  by_cases h : i = j
  · simp [operatorEntry, h, weightedDegree_nonnegative]
  · simp [operatorEntry, h, ihoWeight_nonnegative]

theorem operatorEntry_symmetric {n : Nat} (charts : Fin n → FactorChart)
    (i j : Fin n) :
    operatorEntry charts i j = operatorEntry charts j i := by
  by_cases h : i = j
  · subst j
    simp [operatorEntry]
  · have hji : j ≠ i := Ne.symm h
    simp [operatorEntry, h, hji, ihoWeight_symmetric]

end AshlynnNSIS.M311IHOAdditive
