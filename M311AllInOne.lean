import Mathlib.Data.Real.Basic
import Mathlib.Analysis.Calculus.Deriv.Basic
import Mathlib.Tactic.Positivity

namespace M311AllInOne

/-! ## 1. CNF / SAT Spec & Conditional Soundness -/

structure Variable where
  id : Nat
  deriving DecidableEq, Repr

structure Literal where
  var : Variable
  polarity : Bool
  deriving DecidableEq, Repr

abbrev Clause := List Literal
abbrev CNFFormula := List Clause
abbrev Assignment := Variable → Bool

def evalLiteral (a : Assignment) (l : Literal) : Bool :=
  if l.polarity then a l.var else !(a l.var)

def evalClause (a : Assignment) (c : Clause) : Bool :=
  c.any (evalLiteral a)

def evalCNF (a : Assignment) (phi : CNFFormula) : Bool :=
  phi.all (evalClause a)

def IsSatisfiable (phi : CNFFormula) : Prop :=
  ∃ a : Assignment, evalCNF a phi = true

def continuousLiteralEval (val : ℝ) (polarity : Bool) : ℝ :=
  if polarity then val else (1 - val)

def clausePenalty (vals : Variable → ℝ) (c : Clause) : ℝ :=
  c.foldl (fun acc lit => acc * (1 - continuousLiteralEval (vals lit.var) lit.polarity)) 1

def totalEnergy (vals : Variable → ℝ) (phi : CNFFormula) : ℝ :=
  phi.foldl (fun acc c => acc + clausePenalty vals c) 0

opaque M311State : Type
opaque g : CNFFormula → M311State
opaque F : Nat → M311State → M311State
opaque snap : M311State → Assignment

def lieGroupFlowStep (k : Nat) (rho : M311State) : M311State :=
  F k rho

def applySnapSequence (rho_55 : M311State) : M311State :=
  let rho_56 := lieGroupFlowStep 55 rho_55
  let rho_57 := lieGroupFlowStep 56 rho_56
  let rho_58 := lieGroupFlowStep 57 rho_57
  let rho_59 := lieGroupFlowStep 58 rho_58
  let rho_60 := lieGroupFlowStep 59 rho_59
  let rho_61 := lieGroupFlowStep 60 rho_60
  let rho_62 := lieGroupFlowStep 61 rho_61
  lieGroupFlowStep 62 rho_62

theorem nsis_m311_soundness
    (phi : CNFFormula)
    (h_snap_valid : evalCNF (snap (applySnapSequence (g phi))) phi = true) :
    IsSatisfiable phi :=
  ⟨snap (applySnapSequence (g phi)), h_snap_valid⟩

/-! ## 2. Progress Contract -/

section ProgressContract

universe u

def ValidProgressStep
    {State : Type u}
    (step : State → State → Prop)
    (rank : State → Nat)
    (s t : State) : Prop :=
  step s t ∧ rank t < rank s

theorem valid_progress_not_stationary
    {State : Type u}
    (step : State → State → Prop)
    (rank : State → Nat)
    (s : State) :
    ¬ ValidProgressStep step rank s s := by
  rintro ⟨_, hRankLt⟩
  exact Nat.lt_irrefl (rank s) hRankLt

theorem no_valid_progress_from_stuck_state
    {State : Type u}
    (step : State → State → Prop)
    (rank : State → Nat)
    (s : State)
    (hNoStep : ¬ ∃ t, ValidProgressStep step rank s t) :
    ∀ t, ¬ ValidProgressStep step rank s t := by
  intro t hStep
  exact hNoStep ⟨t, hStep⟩

theorem nat_lt_wellFounded : WellFounded (fun a b : Nat => a < b) :=
  Nat.lt_wfRel.wf

theorem lex_nat_wellFounded :
    WellFounded (Prod.Lex (fun a b : Nat => a < b) (fun a b : Nat => a < b)) :=
  WellFounded.prod_lex Nat.lt_wfRel.wf Nat.lt_wfRel.wf

theorem list_getElem_lt_bound {α : Type _} (xs : List α) (i : Nat) (hi : i < xs.length) :
    ∃ x : α, xs[i]'hi = x :=
  ⟨xs[i]'hi, rfl⟩

theorem adjacent_indices_valid {α : Type _} (xs : List α) (i : Nat) (hi : i + 1 < xs.length) :
    i < xs.length ∧ i + 1 < xs.length :=
  ⟨by omega, hi⟩

end ProgressContract

/-! ## 3. Plücker / Klein Invariant -/

@[ext]
structure Plucker6 where
  p01 : Int
  p02 : Int
  p03 : Int
  p23 : Int
  p31 : Int
  p12 : Int
  deriving DecidableEq, Repr

def Plucker6.kleinResidual (p : Plucker6) : Int :=
  p.p01 * p.p23 + p.p02 * p.p31 + p.p03 * p.p12

def Plucker6.onKleinQuadric (p : Plucker6) : Prop :=
  p.kleinResidual = 0

def Plucker6.scale (k : Int) (p : Plucker6) : Plucker6 where
  p01 := k * p.p01
  p02 := k * p.p02
  p03 := k * p.p03
  p23 := k * p.p23
  p31 := k * p.p31
  p12 := k * p.p12

theorem kleinResidual_scale (k : Int) (p : Plucker6) :
    (p.scale k).kleinResidual = k * k * p.kleinResidual := by
  dsimp [Plucker6.scale, Plucker6.kleinResidual]
  ring

theorem onKleinQuadric_scale (k : Int) (p : Plucker6) (hp : p.onKleinQuadric) :
    (p.scale k).onKleinQuadric := by
  unfold Plucker6.onKleinQuadric at hp ⊢
  rw [kleinResidual_scale, hp, mul_zero]

theorem scale_one (p : Plucker6) : p.scale 1 = p := by
  ext <;> dsimp [Plucker6.scale] <;> ring

/-! ## 4. SAT Register Bridge -/

abbrev BoolRegister (n : Nat) := Fin n → Bool

instance instDecidableEqBoolRegister (n : Nat) : DecidableEq (BoolRegister n) :=
  inferInstance

def registerToAssignment {n : Nat} (r : BoolRegister n) : Fin n → Bool := r
def assignmentToRegister {n : Nat} (a : Fin n → Bool) : BoolRegister n := a

theorem assignment_register_roundtrip {n : Nat} (a : Fin n → Bool) :
    registerToAssignment (assignmentToRegister a) = a :=
  rfl

theorem eval_congr_of_ext {n : Nat} (eval : (Fin n → Bool) → Bool)
    (a b : Fin n → Bool) (hExt : ∀ i : Fin n, a i = b i) :
    eval a = eval b := by
  have hEq : a = b := funext hExt
  subst hEq
  rfl

/-! ## 5. Merkle Pruning -/

structure CandidateNode where
  id : Nat
  depth : Nat
  score : Int
  digest : Nat
  deriving DecidableEq, Repr

def hashPair (left right : Nat) : Nat :=
  (left * 1000003 + right * 9176 + 17) % (2 ^ 64)

inductive MerkleTree where
  | empty : MerkleTree
  | leaf (node : CandidateNode) : MerkleTree
  | branch (left right : MerkleTree) : MerkleTree
  deriving DecidableEq, Repr

def merkleRoot : MerkleTree → Nat
  | .empty => 0
  | .leaf n => n.digest
  | .branch l r => hashPair (merkleRoot l) (merkleRoot r)

def nodeCount : MerkleTree → Nat
  | .empty => 0
  | .leaf _ => 1
  | .branch l r => nodeCount l + nodeCount r

def shouldPrune (maxDepth : Nat) (minScore : Int) (n : CandidateNode) : Bool :=
  decide (n.depth ≥ maxDepth ∧ n.score < minScore)

def deepPrune (maxDepth : Nat) (minScore : Int) : MerkleTree → MerkleTree
  | .empty => .empty
  | .leaf n => if shouldPrune maxDepth minScore n then .empty else .leaf n
  | .branch l r =>
      match deepPrune maxDepth minScore l, deepPrune maxDepth minScore r with
      | .empty, .empty => .empty
      | .empty, r' => r'
      | l', .empty => l'
      | l', r' => .branch l' r'

theorem deepPrune_nodeCount_le (maxDepth : Nat) (minScore : Int) (t : MerkleTree) :
    nodeCount (deepPrune maxDepth minScore t) ≤ nodeCount t := by
  induction t with
  | empty => simp [deepPrune, nodeCount]
  | leaf n =>
      simp only [deepPrune, nodeCount]
      by_cases h : shouldPrune maxDepth minScore n <;> simp [h, nodeCount]
  | branch l r ihl ihr =>
      simp only [deepPrune, nodeCount]
      cases hL : deepPrune maxDepth minScore l <;>
        cases hR : deepPrune maxDepth minScore r <;>
        simp [nodeCount, hL, hR] at ihl ihr ⊢ <;>
        omega

end M311AllInOne
