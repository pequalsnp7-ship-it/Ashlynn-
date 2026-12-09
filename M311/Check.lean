namespace M311Check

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

opaque M311State : Type
opaque g : CNFFormula → M311State
opaque F : Nat → M311State → M311State
opaque snap : M311State → Assignment

def lieGroupFlowStep (k : Nat) (rho : M311State) : M311State :=
  F k rho

def applySnapSequence (rho55 : M311State) : M311State :=
  let rho56 := lieGroupFlowStep 55 rho55
  let rho57 := lieGroupFlowStep 56 rho56
  let rho58 := lieGroupFlowStep 57 rho57
  let rho59 := lieGroupFlowStep 58 rho58
  let rho60 := lieGroupFlowStep 59 rho59
  let rho61 := lieGroupFlowStep 60 rho60
  let rho62 := lieGroupFlowStep 61 rho61
  lieGroupFlowStep 62 rho62

theorem nsis_m311_soundness
    (phi : CNFFormula)
    (hSnapValid : evalCNF (snap (applySnapSequence (g phi))) phi = true) :
    IsSatisfiable phi :=
  ⟨snap (applySnapSequence (g phi)), hSnapValid⟩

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
