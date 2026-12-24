import Mathlib
import M311_Concrete_Transition
import M311_TopoGate

namespace M311.Obs2Soundness

open M311.ConcreteTransition
open M311.TopoGate

/-!
# Obs-2 Concrete Witness, Certificate & Invariant Preservation

Proof steps are unindexed data. The checker validates each step against the
currently accumulated clause database, so later resolution steps may use
clauses derived earlier in the same trace. The initial database is empty;
axiom clauses must occur in the input formula.
-/

def lookupVar (σ : Assignment) (v : VarId) : Bool :=
  match σ with
  | [] => false
  | (k, b) :: rest => if k = v then b else lookupVar rest v

def evalLit (σ : Assignment) (lit : Lit) : Bool :=
  if hPos : 0 < lit then
    lookupVar σ lit.toNat
  else if hNeg : lit < 0 then
    !(lookupVar σ (-lit).toNat)
  else
    false

def evalClause (σ : Assignment) (c : Clause) : Bool :=
  c.any (fun lit => evalLit σ lit)

def satisfiesFormula (σ : Assignment) (φ : Formula) : Bool :=
  φ.clauses.all (fun c => evalClause σ c)

def coversAllVars (σ : Assignment) (φ : Formula) : Prop :=
  ∀ v : VarId, 1 ≤ v → v ≤ φ.numVars → σ.any (fun p => p.1 == v) = true

def ValidSATWitness (φ : Formula) (w : Option Assignment) : Prop :=
  ∃ σ, w = some σ ∧ coversAllVars σ φ ∧ satisfiesFormula σ φ = true

/-- A proof step contains data only; validity is checked against the live database. -/
def conclusionOf : ProofStep → Clause
  | .axiomClause c => c
  | .resolve _ _ _ resolvent => resolvent

/-- Exact ordered resolvent used by this certificate format. -/
def resolutionResult (c1 c2 : Clause) (pivot : Lit) : Clause :=
  (c1.filter (· != pivot)) ++ (c2.filter (· != (-pivot)))

/-- A resolution step requires both parents already in the accumulated database,
    opposite pivot occurrences, a positive pivot, and the exact resolvent. -/
def stepLocallyValid (initial known : List Clause) : ProofStep → Bool
  | .axiomClause c => initial.contains c
  | .resolve c1 c2 pivot resolvent =>
      known.contains c1 &&
      known.contains c2 &&
      (0 < pivot) &&
      c1.contains pivot &&
      c2.contains (-pivot) &&
      resolvent == resolutionResult c1 c2 pivot

/-- Sequentially check a trace, extending the database after every valid step. -/
def checkProofTrace (initial : List Clause) :
    List Clause → List ProofStep → Option (List Clause)
  | known, [] => some known
  | known, step :: rest =>
      if stepLocallyValid initial known step then
        checkProofTrace initial (known ++ [conclusionOf step]) rest
      else
        none

def ClauseSat (σ : Assignment) (c : Clause) : Prop :=
  ∃ lit, lit ∈ c ∧ evalLit σ lit = true

def FormulaSat (σ : Assignment) (initial : List Clause) : Prop :=
  ∀ c, c ∈ initial → ClauseSat σ c

/-- A positive literal and its negative cannot both evaluate to true. -/
theorem evalLit_neg_of_pos (σ : Assignment) (p : Lit) (hp : 0 < p) :
    evalLit σ (-p) = !(evalLit σ p) := by
  have hneg : -p < 0 := Int.neg_lt_zero.mpr hp
  have hnot : ¬ 0 < -p := not_lt.mpr (le_of_lt hneg)
  simp [evalLit, hp, hnot, hneg]

/-- Resolution preserves clause satisfaction under every Boolean assignment. -/
theorem resolutionResult_sat
    (σ : Assignment) (c1 c2 : Clause) (p : Lit)
    (hp : 0 < p)
    (h1 : ClauseSat σ c1) (h2 : ClauseSat σ c2)
    (hp1 : p ∈ c1) (hp2 : -p ∈ c2) :
    ClauseSat σ (resolutionResult c1 c2 p) := by
  rcases h1 with ⟨l1, hl1, hev1⟩
  by_cases hEq1 : l1 = p
  · subst l1
    have hNegFalse : evalLit σ (-p) = false := by
      rw [evalLit_neg_of_pos σ p hp, hev1]
      rfl
    rcases h2 with ⟨l2, hl2, hev2⟩
    have hNe : l2 ≠ -p := by
      intro heq
      subst l2
      rw [hNegFalse] at hev2
      cases hev2
    have hMem : l2 ∈ c2.filter (· != (-p)) := by
      simp [hl2, hNe]
    exact ⟨l2, List.mem_append.mpr (Or.inr hMem), hev2⟩
  · have hMem : l1 ∈ c1.filter (· != p) := by
      simp [hl1, hEq1]
    exact ⟨l1, List.mem_append.mpr (Or.inl hMem), hev1⟩

/-- Every clause accumulated by an accepted trace is a logical consequence
    of the initial clauses. -/
theorem acceptedTrace_preserves_formulaSat
    (initial : List Clause) :
    ∀ (known : List Clause) (steps : List ProofStep) (derived : List Clause),
      (∀ c, c ∈ known → ∀ σ, FormulaSat σ initial → ClauseSat σ c) →
      checkProofTrace initial known steps = some derived →
      ∀ c, c ∈ derived → ∀ σ, FormulaSat σ initial → ClauseSat σ c := by
  intro known steps derived
  induction steps generalizing known derived with
  | nil =>
      intro hKnown hCheck c hc σ hSat
      simp [checkProofTrace] at hCheck
      subst derived
      exact hKnown c hc σ hSat
  | cons st rest ih =>
      intro hKnown hCheck c hc σ hSat
      simp only [checkProofTrace] at hCheck
      split at hCheck
      · rename_i hValid
        have hTail :
            checkProofTrace initial (known ++ [conclusionOf st]) rest = some derived := hCheck
        have hStepSound :
            ∀ τ, FormulaSat τ initial →
              ClauseSat τ (conclusionOf st) := by
          intro τ hInitial
          cases st with
          | axiomClause clause =>
              simp [stepLocallyValid] at hValid
              exact hInitial clause hValid
          | resolve c1 c2 pivot resolvent =>
              simp [stepLocallyValid, resolutionResult] at hValid
              rcases hValid with ⟨hC1, hRest⟩
              rcases hRest with ⟨hC2, hRest⟩
              rcases hRest with ⟨hPos, hRest⟩
              rcases hRest with ⟨hP1, hRest⟩
              rcases hRest with ⟨hP2, hRes⟩
              have hc1 : ClauseSat τ c1 := hKnown c1 hC1 τ hInitial
              have hc2 : ClauseSat τ c2 := hKnown c2 hC2 τ hInitial
              have hResEq : resolvent = resolutionResult c1 c2 pivot :=
                beq_iff_eq.mp hRes
              simpa [conclusionOf, hResEq] using
                (resolutionResult_sat τ c1 c2 pivot hPos hc1 hc2 hP1 hP2)
        have hKnown' :
            ∀ d, d ∈ known ++ [conclusionOf st] →
              ∀ τ, FormulaSat τ initial → ClauseSat τ d := by
          intro d hd τ hInitial
          rcases List.mem_append.mp hd with hOld | hNew
          · exact hKnown d hOld τ hInitial
          · simp only [List.mem_singleton] at hNew
            subst d
            exact hStepSound τ hInitial
        exact ih (known := known ++ [conclusionOf st]) (derived := derived) hKnown' hTail c hc σ hSat
      · simp at hCheck

def ValidUNSATCert (φ : Formula) (cert : List ProofStep) : Prop :=
  cert ≠ [] ∧
  ∃ derived,
    checkProofTrace φ.clauses [] cert = some derived ∧
    [] ∈ derived

/-- An accepted empty-clause refutation rules out every satisfying assignment. -/
theorem validUNSATCert_sound
    (φ : Formula) (cert : List ProofStep)
    (hCert : ValidUNSATCert φ cert) :
    ∀ σ, satisfiesFormula σ φ = true → False := by
  rcases hCert with ⟨_, derived, hCheck, hEmpty⟩
  intro σ hFormula
  have hInitial : FormulaSat σ φ.clauses := by
    intro c hc
    have hAll : ∀ d, d ∈ φ.clauses → evalClause σ d = true := by
      simpa [satisfiesFormula, List.all_eq_true] using hFormula
    have hClause : evalClause σ c = true := hAll c hc
    simpa [evalClause, ClauseSat, List.any_eq_true] using hClause
  have hKnown : ∀ c, c ∈ ([] : List Clause) →
      ∀ τ, FormulaSat τ φ.clauses → ClauseSat τ c := by
    simp
  have hDerived := acceptedTrace_preserves_formulaSat φ.clauses [] cert derived hKnown hCheck
  have hEmptySat : ClauseSat σ [] := hDerived [] hEmpty σ hInitial
  rcases hEmptySat with ⟨lit, hMem, _⟩
  simp at hMem

structure Obs2Invariant (φ : Formula) (s : EngineState) : Prop where
  formula_eq : s.formula = φ
  sat_sound_on_halt :
    ∀ σ, s.halted = true → s.satWitness = some σ →
      ValidSATWitness φ (some σ)
  unsat_sound_on_halt :
    ∀ cert, s.halted = true → s.unsatCertSteps = cert → cert ≠ [] →
      ValidUNSATCert φ cert

theorem obs2_preserves_formula
    (φ : Formula) (s s' : EngineState) (act : TransitionAction)
    (hStep : EngineStep φ s act s') :
    s'.formula = φ :=
  engine_step_preserves_formula φ s s' act hStep

theorem non_terminal_step_not_halted
    (s : EngineState) (act : TransitionAction)
    (hNotHalted : s.halted = false)
    (hNonTerm :
      act = .propagate ∨
      (∃ v b, act = .decide v b) ∨
      (∃ t, act = .prune t) ∨
      act = .restart ∨
      act = .tieBreak ∨
      act = .stall) :
    (stepEngine s act).halted = false := by
  rcases hNonTerm with h | ⟨v, b, h⟩ | ⟨t, h⟩ | h | h | h
  · subst act; simp [stepEngine, hNotHalted]
  · subst act; simp [stepEngine, hNotHalted]
  · subst act; simp [stepEngine, hNotHalted, applyPrune]
  · subst act; simp [stepEngine, hNotHalted, applyRestart]
  · subst act; simp [stepEngine, hNotHalted, applyTieBreak]
  · subst act; simp [stepEngine, hNotHalted]

theorem obs2_invariant_non_terminal
    (φ : Formula) (s s' : EngineState) (act : TransitionAction)
    (hStep : EngineStep φ s act s')
    (hNotHalted : s.halted = false)
    (hNonTerm :
      act = .propagate ∨
      (∃ v b, act = .decide v b) ∨
      (∃ t, act = .prune t) ∨
      act = .restart ∨
      act = .tieBreak ∨
      act = .stall) :
    Obs2Invariant φ s' := by
  have hFormula : s'.formula = φ := obs2_preserves_formula φ s s' act hStep
  have hHaltFalse : s'.halted = false := by
    cases hStep with
    | step_intro _ =>
      exact non_terminal_step_not_halted s act hNotHalted hNonTerm
  refine
    { formula_eq := hFormula
      sat_sound_on_halt := by
        intro σ hHalted _
        rw [hHaltFalse] at hHalted
        contradiction
      unsat_sound_on_halt := by
        intro cert hHalted _ _
        rw [hHaltFalse] at hHalted
        contradiction }

theorem emit_sat_witness_sound
    (φ : Formula) (s : EngineState)
    (hFormula : s.formula = φ)
    (hNotHalted : s.halted = false)
    (hCovers : coversAllVars s.assignment φ)
    (hSat : satisfiesFormula s.assignment φ = true) :
    (stepEngine s .emitSATWitness).halted = true ∧
    ValidSATWitness φ (stepEngine s .emitSATWitness).satWitness := by
  unfold stepEngine applyEmitSATWitness ValidSATWitness
  simp only [hNotHalted, ↓reduceIte]
  exact ⟨rfl, s.assignment, rfl, hCovers, hSat⟩

theorem topo_gate_independent_of_sat_witness
    (φ : Formula) (σ : Assignment) (r : ℚ)
    (_hGate : passesTopoGate r)
    (hNotSat : satisfiesFormula σ φ ≠ true) :
    ¬ ValidSATWitness φ (some σ) := by
  intro hValid
  rcases hValid with ⟨σ', hEq, _, hSat'⟩
  have hSame : σ' = σ := by
    cases hEq
    rfl
  rw [hSame] at hSat'
  exact hNotSat hSat'

end M311.Obs2Soundness
