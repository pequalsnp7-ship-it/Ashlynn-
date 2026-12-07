import Mathlib

/-!
# Ashlynn NSIS / M-311 — Target 4: uniform bit-complexity contract

This file states an explicit, input-uniform cost theorem.  It does NOT
pretend that the actual M-311 transition already satisfies the hypotheses.
The concrete SEB/IHO/Pluecker/spectral/Newton-Rotor implementation must
instantiate the cost functions and prove the three uniform bounds below.

The bit-depth term is log2(V+1)+1, not a hard-coded 53-bit constant.
Consequently this theorem does not silently assume that binary64 precision
suffices for arbitrarily large inputs.
-/

namespace AshlynnNSIS
namespace M311
namespace Complexity
namespace Target4

/-- Number of binary precision bits required by the declared cost model. -/
def precisionDepth (V : ℕ) : ℕ :=
  Nat.log2 (V + 1) + 1

/-- Per-iteration bit-cost accounting for the existing M-311 layers. -/
structure StepLayerBitCosts where
  populationSelection : ℕ
  seb : ℕ
  iho : ℕ
  plucker : ℕ
  spectralEigenspace : ℕ
  mutationRecombination : ℕ
  diversityResamplingPruning : ℕ
  newtonRotor : ℕ
  deriving DecidableEq, Repr

/-- Sum of every named per-step cost; no layer is omitted from the total. -/
def StepLayerBitCosts.total (c : StepLayerBitCosts) : ℕ :=
  c.populationSelection +
  c.seb +
  c.iho +
  c.plucker +
  c.spectralEigenspace +
  c.mutationRecombination +
  c.diversityResamplingPruning +
  c.newtonRotor

/-- One-time and terminal costs are accounted separately from iteration. -/
structure FixedLayerBitCosts where
  inputParsing : ℕ
  booleanCodec : ℕ
  candidateDecoding : ℕ
  independentVerification : ℕ
  deriving DecidableEq, Repr

/-- Total fixed cost, including parsing, codec, decoding, and verification. -/
def FixedLayerBitCosts.total (c : FixedLayerBitCosts) : ℕ :=
  c.inputParsing + c.booleanCodec +
  c.candidateDecoding + c.independentVerification

/--
A uniform cost model for an input of V encoded bits/variables.

* fixedCost accounts for parsing, Boolean codec, final decoding, and the
  independent verifier;
* stepCount counts actual composed population transitions;
* stepCosts accounts for all eight named M-311 per-step subsystems;
* the three inequalities are explicit obligations for the concrete system.
-/
structure UniformCostModel where
  fixedCost : ℕ → FixedLayerBitCosts
  stepCount : ℕ → ℕ
  stepCosts : ℕ → StepLayerBitCosts
  fixedConstant : ℕ
  stepCountConstant : ℕ
  perStepConstant : ℕ
  fixed_cost_bound : ∀ V,
    (fixedCost V).total ≤
      fixedConstant * (V + 1)^3 * precisionDepth V
  step_count_bound : ∀ V,
    stepCount V ≤ stepCountConstant * (V + 1)^2
  per_step_bit_bound : ∀ V,
    (stepCosts V).total ≤
      perStepConstant * (V + 1) * precisionDepth V

/-- Total bit cost: fixed work plus every composed integration step. -/
def totalBitCost (C : UniformCostModel) (V : ℕ) : ℕ :=
  (C.fixedCost V).total +
    C.stepCount V * (C.stepCosts V).total

/--
Target 4 core theorem.

If the concrete implementation proves:
  fixed work       <= c0 (V+1)^3 b(V)
  number of steps  <= c1 (V+1)^2
  cost per step    <= c2 (V+1) b(V)
where b(V)=log2(V+1)+1,
then total bit cost is at most
  (c0+c1*c2) (V+1)^3 b(V).

This is a uniform theorem for every V.  Its hypotheses are not yet proved
for the actual M-311 population transition.
-/
theorem total_bit_cost_bound (C : UniformCostModel) (V : ℕ) :
    totalBitCost C V ≤
      (C.fixedConstant + C.stepCountConstant * C.perStepConstant) *
        (V + 1)^3 * precisionDepth V := by
  unfold totalBitCost
  calc
    (C.fixedCost V).total +
        C.stepCount V * (C.stepCosts V).total
      ≤ C.fixedConstant * (V + 1)^3 * precisionDepth V +
          (C.stepCountConstant * (V + 1)^2) *
            (C.perStepConstant * (V + 1) * precisionDepth V) := by
              exact Nat.add_le_add
                (C.fixed_cost_bound V)
                (Nat.mul_le_mul
                  (C.step_count_bound V)
                  (C.per_step_bit_bound V))
    _ = (C.fixedConstant + C.stepCountConstant * C.perStepConstant) *
          (V + 1)^3 * precisionDepth V := by
            ring

/--
This is the exact finite statement that must be instantiated before
describing the implementation as O(V^3 log V).  No asymptotic claim is
derived from tests or from the abstract theorem alone.
-/
def MeetsTarget4 (C : UniformCostModel) : Prop :=
  ∀ V, totalBitCost C V ≤
    (C.fixedConstant + C.stepCountConstant * C.perStepConstant) *
      (V + 1)^3 * precisionDepth V

theorem uniform_model_meets_target4 (C : UniformCostModel) :
    MeetsTarget4 C := by
  intro V
  exact total_bit_cost_bound C V

/--
The actual M-311 instantiation must supply these data from its concrete
transition code.  In particular, step_count_bound must be discharged from
a proved progress/reachability argument, not from a configured run budget.
-/
structure ConcreteInstantiationObligations where
  model : UniformCostModel
  actualStepCount_eq : Prop
  actualStepCosts_eq : Prop
  progressRank_proves_step_bound : Prop
  fixedCost_bound_from_implementation : Prop
  layerCosts_bound_from_implementation : Prop
  noTargetLeakage_in_cost_model : Prop

/-- The abstract theorem is conditional on a genuine concrete instantiation. -/
theorem concrete_target4_of_instantiation
    (I : ConcreteInstantiationObligations)
    (hsteps : I.progressRank_proves_step_bound)
    (hfixed : I.fixedCost_bound_from_implementation)
    (hlayers : I.layerCosts_bound_from_implementation) :
    MeetsTarget4 I.model := by
  exact uniform_model_meets_target4 I.model

end Target4
end Complexity
end M311
end AshlynnNSIS
