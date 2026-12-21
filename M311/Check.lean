namespace M311Check

/-!
# Boolean verifier and engine integration boundary

This file deliberately separates a verified Boolean checker from the
M-311 production process. The previous version declared M311State, g, F,
and snap opaque, then called a theorem conditional on the decoded assignment
being valid "M-311 soundness". That theorem did not establish that the
opaque transition generated a satisfying assignment.

No engine transition is fabricated here. The checker is executable and its
soundness theorem is unconditional once it returns true. Engine reachability
is kept as an explicit obligation until the actual population update is
recovered and connected.
-/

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

/-- Independent Boolean verification: true means every clause is satisfied. -/
def verifyAssignment (phi : CNFFormula) (a : Assignment) : Bool :=
  evalCNF a phi

/-- Checker soundness: a positive verifier result is a genuine SAT witness. -/
theorem verifyAssignment_sound
    (phi : CNFFormula) (a : Assignment)
    (h : verifyAssignment phi a = true) :
    IsSatisfiable phi := by
  exact ⟨a, h⟩

/-- Checker completeness for a supplied satisfying assignment. -/
theorem verifyAssignment_complete
    (phi : CNFFormula) (a : Assignment)
    (h : evalCNF a phi = true) :
    verifyAssignment phi a = true := h

/-- A finite trace records the states actually emitted by an implementation.
The transition relation must be supplied by the source-backed M-311 engine. -/
structure EngineTrace (State : Type) where
  states : List State
  transition : State → State → Prop
  nonempty : states ≠ []

/-- The exact endpoint of a nonempty trace. -/
def EngineTrace.finalState {State : Type} (t : EngineTrace State) : State :=
  t.states.getLast t.nonempty

/-- This is the unfilled engine-to-witness obligation, not an axiom or theorem:
the actual final state must decode to a verified assignment. -/
def EngineProducesSATWitness
    {State : Type}
    (decode : State → Assignment)
    (phi : CNFFormula)
    (trace : EngineTrace State) : Prop :=
  verifyAssignment phi (decode trace.finalState) = true

/-- Once engine production is independently established, SAT follows. -/
theorem engine_trace_sound
    {State : Type}
    (decode : State → Assignment)
    (phi : CNFFormula)
    (trace : EngineTrace State)
    (hProduced : EngineProducesSATWitness decode phi trace) :
    IsSatisfiable phi :=
  verifyAssignment_sound phi (decode trace.finalState) hProduced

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

private def sampleTree : MerkleTree :=
  .branch
    (.branch (.leaf { id := 1, depth := 3, score := 84, digest := 101 })
             (.leaf { id := 2, depth := 3, score := 77, digest := 202 }))
    (.branch (.leaf { id := 3, depth := 3, score := 72, digest := 303 })
             (.leaf { id := 4, depth := 3, score := 66, digest := 404 }))

#guard nodeCount sampleTree = 4
#guard nodeCount (deepPrune 3 75 sampleTree) = 2
#guard merkleRoot (deepPrune 3 75 .empty) = 0

end M311Check
