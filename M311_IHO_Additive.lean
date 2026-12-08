import Mathlib
import M311_Plucker_Klein

/-!
# Exact additive IHO operator on the six Plücker coordinates

The incidence term is additive: one unit for a shared variable plus one
unit for a shared clause. Thus a pair sharing both receives multiplicity 2.
All chart coordinates are explicit integers and each chart carries its
Klein-relation proof. The operator is the degree-diagonal signless layout
used by the M-311 IHO population coupling.
-/

namespace M311
namespace Geometry
namespace IHO

structure FactorSource where
  clauseIndex : Nat
  occurrenceIndex : Nat
  variableIndex : Nat
  positive : Bool
  deriving DecidableEq, Repr

structure FactorChart where
  source : FactorSource
  coordinates : PluckerCoordinates
  plucker_valid : KleinRelation coordinates

/-- Additive incidence multiplicity: 0, 1, or 2. -/
def incidenceMultiplicity (x y : FactorSource) : Int :=
  (if x.variableIndex = y.variableIndex then 1 else 0) +
  (if x.clauseIndex = y.clauseIndex then 1 else 0)

theorem incidenceMultiplicity_symmetric (x y : FactorSource) :
    incidenceMultiplicity x y = incidenceMultiplicity y x := by
  simp [incidenceMultiplicity, eq_comm]

theorem incidenceMultiplicity_bounds (x y : FactorSource) :
    0 ≤ incidenceMultiplicity x y ∧ incidenceMultiplicity x y ≤ 2 := by
  by_cases hv : x.variableIndex = y.variableIndex
  · by_cases hc : x.clauseIndex = y.clauseIndex
    · simp [incidenceMultiplicity, hv, hc]
    · simp [incidenceMultiplicity, hv, hc]
  · by_cases hc : x.clauseIndex = y.clauseIndex
    · simp [incidenceMultiplicity, hv, hc]
    · simp [incidenceMultiplicity, hv, hc]

/-- Exact integer dot product of all six ordered Plücker coordinates. -/
def pluckerDot (x y : PluckerCoordinates) : Int :=
  x.p12 * y.p12 + x.p13 * y.p13 + x.p14 * y.p14 +
  x.p23 * y.p23 + x.p24 * y.p24 + x.p34 * y.p34

theorem pluckerDot_symmetric (x y : PluckerCoordinates) :
    pluckerDot x y = pluckerDot y x := by
  unfold pluckerDot
  ring

/-- Exact additive IHO weight on a pair of source-aligned Plücker charts. -/
def ihoWeight (x y : FactorChart) : Int :=
  incidenceMultiplicity x.source y.source *
    (1 + (Int.natAbs (pluckerDot x.coordinates y.coordinates) : Int))

theorem ihoWeight_symmetric (x y : FactorChart) :
    ihoWeight x y = ihoWeight y x := by
  unfold ihoWeight
  rw [incidenceMultiplicity_symmetric]
  rw [pluckerDot_symmetric]

theorem ihoWeight_nonnegative (x y : FactorChart) :
    0 ≤ ihoWeight x y := by
  unfold ihoWeight
  have hinc : 0 ≤ incidenceMultiplicity x.source y.source :=
    (incidenceMultiplicity_bounds x.source y.source).1
  have hgeom :
      0 ≤ (1 : Int) + (Int.natAbs (pluckerDot x.coordinates y.coordinates) : Int) := by
    positivity
  exact mul_nonneg hinc hgeom

/-- Self-edges are zero; distinct charts use the exact IHO weight. -/
def edgeWeight {n : Nat} (charts : Fin n → FactorChart)
    (i j : Fin n) : Int :=
  if i = j then 0 else ihoWeight (charts i) (charts j)

/-- Weighted degree of one chart in the finite population graph. -/
def weightedDegree {n : Nat} (charts : Fin n → FactorChart)
    (i : Fin n) : Int :=
  ∑ j : Fin n, edgeWeight charts i j

/-- Degree-diagonal signless IHO operator. -/
def operatorEntry {n : Nat} (charts : Fin n → FactorChart)
    (i j : Fin n) : Int :=
  if i = j then weightedDegree charts i else ihoWeight (charts i) (charts j)

/-- Real matrix view for exact eigenpair certificates. -/
def operatorEntryReal {n : Nat} (charts : Fin n → FactorChart)
    (i j : Fin n) : ℝ :=
  (operatorEntry charts i j : ℝ)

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

theorem operatorEntryReal_symmetric {n : Nat} (charts : Fin n → FactorChart)
    (i j : Fin n) :
    operatorEntryReal charts i j = operatorEntryReal charts j i := by
  change ((operatorEntry charts i j : ℝ) = (operatorEntry charts j i : ℝ))
  exact_mod_cast operatorEntry_symmetric charts i j

theorem operatorEntryReal_nonnegative {n : Nat} (charts : Fin n → FactorChart)
    (i j : Fin n) : 0 ≤ operatorEntryReal charts i j := by
  change (0 : ℝ) ≤ (operatorEntry charts i j : ℝ)
  exact_mod_cast operatorEntry_nonnegative charts i j

theorem every_chart_is_klein_valid {n : Nat} (charts : Fin n → FactorChart)
    (i : Fin n) : KleinRelation (charts i).coordinates :=
  (charts i).plucker_valid

end IHO
end Geometry
end M311
