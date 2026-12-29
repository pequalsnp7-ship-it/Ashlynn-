import Ashlynn_NSIS_M311_Plucker_Embedding
import Ashlynn_NSIS_M311_Factor_Encoding

/-!
Ashlynn NSIS / M-311 — exact, reversible Plücker-chart transition.

The Python reference rejects equal source/target axes.  This Lean definition
makes that precondition explicit, so the formal transition cannot represent
the degenerate same-axis map as a unimodular shear.

For distinct axes, the inverse is the same shear with negated amount.  Every
chart recomputes its six coordinates from the updated integer frame, and the
immutable source factor remains attached.
-/

namespace AshlynnNSIS.M311PluckerTransition

open AshlynnNSIS.M311FactorEncoding
open AshlynnNSIS.M311Codec.GeometryAudit

/-- Integer column shear, with the same distinct-axis guard as Python. -/
def shearRow (row : Fin 4 → Int) (sourceAxis targetAxis : Fin 4)
    (hDistinct : sourceAxis ≠ targetAxis) (amount : Int) : Fin 4 → Int :=
  fun i => if i = targetAxis then row i + amount * row sourceAxis else row i

/-- The inverse shear exactly cancels the forward shear over the integers. -/
@[simp] theorem shearRow_cancel (row : Fin 4 → Int)
    (sourceAxis targetAxis : Fin 4) (hDistinct : sourceAxis ≠ targetAxis)
    (amount : Int) :
    shearRow (shearRow row sourceAxis targetAxis hDistinct amount)
      sourceAxis targetAxis hDistinct (-amount) = row := by
  funext i
  by_cases hi : i = targetAxis
  · subst i
    simp [shearRow, hDistinct]
    ring
  · simp [shearRow, hi]

/-- The integer row transformation is bijective; its inverse is amount ↦ -amount. -/
theorem shearRow_bijective (sourceAxis targetAxis : Fin 4)
    (hDistinct : sourceAxis ≠ targetAxis) (amount : Int) :
    Function.Bijective
      (fun row : Fin 4 → Int => shearRow row sourceAxis targetAxis hDistinct amount) := by
  constructor
  · intro x y hxy
    have hx := shearRow_cancel x sourceAxis targetAxis hDistinct amount
    have hy := shearRow_cancel y sourceAxis targetAxis hDistinct amount
    calc
      x = shearRow (shearRow x sourceAxis targetAxis hDistinct amount)
            sourceAxis targetAxis hDistinct (-amount) := hx.symm
      _ = shearRow (shearRow y sourceAxis targetAxis hDistinct amount)
            sourceAxis targetAxis hDistinct (-amount) := by rw [hxy]
      _ = y := hy
  · intro y
    refine ⟨shearRow y sourceAxis targetAxis hDistinct (-amount), ?_⟩
    simpa using shearRow_cancel y sourceAxis targetAxis hDistinct (-amount)

/-- A dynamic chart stores its immutable Boolean source and current integer frame. -/
structure DynamicChart where
  source : LiteralFactor
  row1 : Vec4
  row2 : Vec4
  coordinates : Plucker6Z
  coordinates_exact : coordinates = fromRows row1 row2

/-- Initial chart from the same factor frame used by the source encoder. -/
def initialChart (f : LiteralFactor) : DynamicChart :=
  let rows := factorRows f
  ⟨f, rows.1, rows.2, fromRows rows.1 rows.2, rfl⟩

/-- One guarded, exact integer column shear of a chart. -/
def shearChart (chart : DynamicChart) (sourceAxis targetAxis : Fin 4)
    (hDistinct : sourceAxis ≠ targetAxis) (amount : Int) : DynamicChart :=
  let a := shearRow chart.row1 sourceAxis targetAxis hDistinct amount
  let b := shearRow chart.row2 sourceAxis targetAxis hDistinct amount
  ⟨chart.source, a, b, fromRows a b, rfl⟩

@[simp] theorem shearChart_preserves_source (chart : DynamicChart)
    (i j : Fin 4) (h : i ≠ j) (amount : Int) :
    (shearChart chart i j h amount).source = chart.source := rfl

/-- Recomputing coordinates from the current rows keeps the chart decomposable. -/
theorem shearChart_plucker_valid (chart : DynamicChart)
    (i j : Fin 4) (h : i ≠ j) (amount : Int) :
    PluckerValid (shearChart chart i j h amount).coordinates := by
  rw [(shearChart chart i j h amount).coordinates_exact]
  exact fromRows_plucker_valid _ _

/-- Applying the inverse restores both exact integer frame rows. -/
theorem shearChart_cancel_rows (chart : DynamicChart)
    (i j : Fin 4) (h : i ≠ j) (amount : Int) :
    (shearChart (shearChart chart i j h amount) i j h (-amount)).row1 = chart.row1 ∧
    (shearChart (shearChart chart i j h amount) i j h (-amount)).row2 = chart.row2 := by
  constructor
  · change shearRow (shearRow chart.row1 i j h amount) i j h (-amount) = chart.row1
    exact shearRow_cancel chart.row1 i j h amount
  · change shearRow (shearRow chart.row2 i j h amount) i j h (-amount) = chart.row2
    exact shearRow_cancel chart.row2 i j h amount

/-- The inverse also restores all six Plücker coordinates exactly. -/
theorem shearChart_cancel_coordinates (chart : DynamicChart)
    (i j : Fin 4) (h : i ≠ j) (amount : Int) :
    (shearChart (shearChart chart i j h amount) i j h (-amount)).coordinates =
      chart.coordinates := by
  rcases shearChart_cancel_rows chart i j h amount with ⟨h1, h2⟩
  calc
    (shearChart (shearChart chart i j h amount) i j h (-amount)).coordinates =
        fromRows
          (shearRow (shearRow chart.row1 i j h amount) i j h (-amount))
          (shearRow (shearRow chart.row2 i j h amount) i j h (-amount)) := rfl
    _ = fromRows chart.row1 chart.row2 := by rw [h1, h2]
    _ = chart.coordinates := chart.coordinates_exact.symm

/-- The inverse restores the entire chart structure, including its source. -/
@[simp] theorem shearChart_cancel (chart : DynamicChart)
    (i j : Fin 4) (h : i ≠ j) (amount : Int) :
    shearChart (shearChart chart i j h amount) i j h (-amount) = chart := by
  cases chart with
  | mk source row1 row2 coordinates hcoords =>
      simp [shearChart, hcoords]

/-- Same-source recombination inherits one complete chart, never a splice of
    rows or Plücker coordinates from different literal factors. -/
def recombineChart (left right : DynamicChart)
    (sameSource : left.source = right.source) (chooseRight : Bool) : DynamicChart :=
  if chooseRight then { right with source := left.source } else left

theorem recombineChart_preserves_source (left right : DynamicChart)
    (sameSource : left.source = right.source) (chooseRight : Bool) :
    (recombineChart left right sameSource chooseRight).source = left.source := by
  cases chooseRight <;> simp [recombineChart]

theorem recombineChart_preserves_plucker (left right : DynamicChart)
    (sameSource : left.source = right.source) (chooseRight : Bool)
    (hLeft : PluckerValid left.coordinates)
    (hRight : PluckerValid right.coordinates) :
    PluckerValid (recombineChart left right sameSource chooseRight).coordinates := by
  cases chooseRight <;> simp [recombineChart, hLeft, hRight]

/-- Population geometry with exact source order. -/
structure DynamicState where
  charts : List DynamicChart
  source : List LiteralFactor
  source_order_exact : charts.map DynamicChart.source = source

def encodeState (factors : List LiteralFactor) : DynamicState :=
  ⟨factors.map initialChart, factors, by simp [initialChart]⟩

/-- Apply the same guarded chart mutation to every population chart. -/
def mutateState (state : DynamicState) (i j : Fin 4)
    (h : i ≠ j) (amount : Int) : DynamicState :=
  ⟨state.charts.map (fun chart => shearChart chart i j h amount),
   state.source, by simpa [shearChart] using state.source_order_exact⟩

/-- Applying the inverse guarded shear to the whole population geometry
    restores the exact original ordered chart list and source stream. -/
theorem mutateState_cancel (state : DynamicState) (i j : Fin 4)
    (h : i ≠ j) (amount : Int) :
    mutateState (mutateState state i j h amount) i j h (-amount) = state := by
  cases state with
  | mk charts source hsource =>
      simp [mutateState, shearChart_cancel]

theorem mutateState_source_exact (state : DynamicState) (i j : Fin 4)
    (h : i ≠ j) (amount : Int) :
    (mutateState state i j h amount).charts.map DynamicChart.source = state.source :=
  (mutateState state i j h amount).source_order_exact

theorem mutateState_all_plucker_valid (state : DynamicState) (i j : Fin 4)
    (h : i ≠ j) (amount : Int) :
    ∀ chart ∈ (mutateState state i j h amount).charts,
      PluckerValid chart.coordinates := by
  intro chart hmem
  simp only [mutateState, List.mem_map] at hmem
  rcases hmem with ⟨old, _, rfl⟩
  exact shearChart_plucker_valid old i j h amount

theorem encodeState_all_plucker_valid (factors : List LiteralFactor) :
    ∀ chart ∈ (encodeState factors).charts, PluckerValid chart.coordinates := by
  intro chart hmem
  simp only [encodeState, List.mem_map] at hmem
  rcases hmem with ⟨f, _, rfl⟩
  change PluckerValid (fromRows (factorRows f).1 (factorRows f).2)
  exact fromRows_plucker_valid _ _

end AshlynnNSIS.M311PluckerTransition
