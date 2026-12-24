import M311_SAT_Witness_Verifier
import M311_SAT_Scalable_Register

/-!
# M-311 Escape-or-UNSAT contract (interface, not a claimed solver)

This file fixes the state representation and the exact obligations for a
formula-derived transition. It deliberately does not provide a fake proof of
universal reachability, a fake UNSAT certificate, or an engine instance.

A state is an n-register M-311 bank. Each register is a 311-bit word.
The represented state size is therefore exactly 311*n bits. This is a
representation bound only; the number of possible banks remains exponential.
-/ 

namespace M311
namespace Complexity
namespace SAT
namespace EscapeContract

open Scalable

/-- Formula-indexed M-311 state: one register per Boolean variable. -/
structure M311State (n : ℕ) where
  registers : RegisterBank n

/-- Decode a state through the established lossless Boolean register codec. -/
def decode {n : ℕ} (X : M311State n) : Assignment n :=
  decodeAssignment X.registers

/-- Exact fixed-width storage cost of the current register representation. -/
def bitSize (n : ℕ) (_X : M311State n) : ℕ := 311 * n

theorem bitSize_exact (n : ℕ) (X : M311State n) :
    bitSize n X = 311 * n := rfl

/-- Encoding any Boolean assignment produces a well-formed M-311 state. -/
def encode {n : ℕ} (a : Assignment n) : M311State n :=
  ⟨encodeAssignment a⟩

theorem decode_encode {n : ℕ} (a : Assignment n) :
    decode (encode a) = a := by
  exact decode_encode_assignment a

/-- Every state decodes to an ordinary Boolean assignment. -/
theorem decoded_state_is_assignment {n : ℕ} (X : M311State n) :
    ∃ a : Assignment n, decode X = a :=
  ⟨decode X, rfl⟩

/-- A proposed UNSAT proof is finite data; its checker is supplied separately. -/
structure UnsatCert where
  payload : List Bool
  deriving Repr

/-- A state-space cycle set is explicit data, not inferred from stagnation. -/
abbrev CycleSet (State : Type) := Set State

/-- A certified escape leaves the declared cycle set. -/
def BreaksCycle {State : Type} (cycles : CycleSet State)
    (next : State) : Prop :=
  next ∉ cycles

/-- The three possible outcomes are disjoint by construction. -/
inductive StepOutcome (n : ℕ) (f : CNF n)
    (measure : M311State n → ℕ)
    (cycles : CycleSet (M311State n))
    (checkUnsatCert : CNF n → UnsatCert → Bool)
    (X : M311State n) where
  | Witness
      (hWitness : checkWitness f (decode X) = true)
  | Advance
      (next : M311State n)
      (hProgress : measure next < measure X ∨ BreaksCycle cycles next)
  | Unsat
      (cert : UnsatCert)
      (hAccepted : checkUnsatCert f cert = true)

/-- Reachability counts actual Advance outcomes of one engine. -/
inductive ReachableIn {n : ℕ} {f : CNF n}
    (measure : M311State n → ℕ)
    (cycles : CycleSet (M311State n))
    (checkUnsatCert : CNF n → UnsatCert → Bool)
    (step : (X : M311State n) →
      StepOutcome n f measure cycles checkUnsatCert X) :
    ℕ → M311State n → M311State n → Prop where
  | refl (X : M311State n) :
      ReachableIn measure cycles checkUnsatCert step 0 X X
  | advance {k : ℕ} {X Y Z : M311State n}
      (hstep : ∃ hProgress : measure Y < measure X ∨ BreaksCycle cycles Y,
        step X = StepOutcome.Advance Y hProgress)
      (hreach : ReachableIn measure cycles checkUnsatCert step k Y Z) :
      ReachableIn measure cycles checkUnsatCert step (k + 1) X Z

/-- Formula-derived initialization must be a function of the formula alone. -/
abbrev Initializer (n : ℕ) := CNF n → M311State n

/-- The exact SAT-side no-silent-trap obligation. It is intentionally a
proposition to be discharged by a concrete engine, not an axiom or theorem
proved from the current potential bound. -/
def NoSilentTrap {n : ℕ} (f : CNF n)
    (measure : M311State n → ℕ)
    (cycles : CycleSet (M311State n))
    (checkUnsatCert : CNF n → UnsatCert → Bool)
    (step : (X : M311State n) →
      StepOutcome n f measure cycles checkUnsatCert X)
    (stepBudget : ℕ) : Prop :=
  ∀ X : M311State n,
    IsSAT f →
    checkWitness f (decode X) = false →
    ∃ k ≤ stepBudget, ∃ X',
      ReachableIn measure cycles checkUnsatCert step k X X' ∧
      (measure X' < measure X ∨
        checkWitness f (decode X') = true)

/-- Polynomially bounded state size and per-step bit cost are separate
requirements; this record does not assert either for an unimplemented step. -/
structure BitCostObligations (n : ℕ) where
  inputSize : ℕ
  stateBound : ℕ
  stepCostBound : ℕ
  stateFits : ∀ X : M311State n, bitSize n X ≤ stateBound
  stateBoundPolynomial : Prop
  stepCostPolynomial : Prop

/-- A concrete engine must supply all three transition outcomes, a formula-only
initializer, a sound independent UNSAT checker, and the no-silent-trap proof. -/
structure EngineContract (n : ℕ) (f : CNF n) where
  measure : M311State n → ℕ
  cycles : CycleSet (M311State n)
  initialize : Initializer n
  checkUnsatCert : CNF n → UnsatCert → Bool
  step : (X : M311State n) →
    StepOutcome n f measure cycles checkUnsatCert X
  stepBudget : ℕ
  unsatSound : ∀ {g : CNF n} {π : UnsatCert},
    checkUnsatCert g π = true → ¬ IsSAT g
  noSilentTrap : NoSilentTrap f measure cycles checkUnsatCert step stepBudget
  cost : BitCostObligations n

/-- The theorem requested for a concrete engine, exposed as a named result
once its NoSilentTrap field has actually been proved. -/
theorem escape_or_cert_of_non_witness
    {n : ℕ} {f : CNF n} (E : EngineContract n f)
    (X : M311State n)
    (hSat : IsSAT f)
    (hNot : checkWitness f (decode X) = false) :
    ∃ k ≤ E.stepBudget, ∃ X',
      ReachableIn E.measure E.cycles E.checkUnsatCert E.step k X X' ∧
      (E.measure X' < E.measure X ∨
        checkWitness f (decode X') = true) :=
  E.noSilentTrap X hSat hNot


/-- The formula-only initial state obeys the engine's explicit state bound. -/
theorem initial_state_fits_bound
    {n : ℕ} {f : CNF n} (E : EngineContract n f) :
    bitSize n (E.initialize f) ≤ E.cost.stateBound :=
  E.cost.stateFits (E.initialize f)

/-- Any certificate accepted by a concrete engine's independent checker
really proves UNSAT; fixed-point status is not an input to this theorem. -/
theorem accepted_unsat_certificate_is_sound
    {n : ℕ} {f : CNF n} (E : EngineContract n f)
    (π : UnsatCert) (h : E.checkUnsatCert f π = true) :
    ¬ IsSAT f :=
  E.unsatSound h

end EscapeContract
end SAT
end Complexity
end M311
