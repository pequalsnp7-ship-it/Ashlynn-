import Mathlib

namespace M311Merkle

/-- Abstract binary Merkle tree. Leaf payloads are already cryptographic digests. -/
inductive Tree where
  | empty
  | leaf (digest : Nat)
  | branch (left right : Tree)
  deriving DecidableEq, Repr

/-- Abstract node-compression function. Concrete SHA-256 is not modeled here. -/
def compress (left right : Nat) : Nat := left * 1000003 + right * 9176 + 17

def root : Tree → Nat
  | .empty => 0
  | .leaf d => d
  | .branch l r => compress (root l) (root r)

inductive Side where
  | siblingOnLeft
  | siblingOnRight
  deriving DecidableEq, Repr

structure Step where
  sibling : Nat
  side : Side
  deriving DecidableEq, Repr

def replay (leafDigest : Nat) : List Step → Nat
  | [] => leafDigest
  | s :: ss =>
      let next := match s.side with
        | .siblingOnLeft => compress s.sibling leafDigest
        | .siblingOnRight => compress leafDigest s.sibling
      replay next ss

/-- Each path step deterministically applies exactly one parent compression. -/
theorem replay_cons (d : Nat) (s : Step) (p : List Step) :
    replay d (s :: p) =
      replay
        (match s.side with
         | .siblingOnLeft => compress s.sibling d
         | .siblingOnRight => compress d s.sibling) p := by
  rfl

/-- Empty path verifies precisely to the supplied leaf digest. -/
theorem replay_nil (d : Nat) : replay d [] = d := by
  rfl

/-- A structural branch root is the compression of its child roots. -/
theorem branch_root (l r : Tree) :
    root (.branch l r) = compress (root l) (root r) := by
  rfl

/-- Root construction is deterministic for structurally equal trees. -/
theorem root_congr (t₁ t₂ : Tree) (h : t₁ = t₂) :
    root t₁ = root t₂ := by
  rw [h]

/-- Explicitly states the assumption needed to infer payload equality from
    equal compressed digests; this is an assumption, not a Lean theorem about SHA. -/
def CollisionFree (f : Nat → Nat → Nat) : Prop :=
  ∀ a b c d, f a b = f c d → a = c ∧ b = d

theorem compression_pair_injective
    (hcf : CollisionFree compress) (a b c d : Nat)
    (h : compress a b = compress c d) :
    a = c ∧ b = d :=
  hcf a b c d h

/-- Compact descriptors represent a contiguous identity interval exactly. -/
def RepresentsRange (start stop count : Nat) : Prop :=
  start ≤ stop ∧ stop - start = count

theorem range_descriptor_correct (start count : Nat) :
    RepresentsRange start (start + count) count := by
  unfold RepresentsRange
  omega

/-- Descriptor count for partitioning N identities into chunks of positive size S. -/
def shardCount (n s : Nat) : Nat := (n + s - 1) / s

theorem shardCount_zero (s : Nat) (hs : 0 < s) :
    shardCount 0 s = 0 := by
  unfold shardCount\n  simp only [Nat.zero_add]\n  have hlt : s - 1 < s := by omega\n  exact Nat.div_eq_of_lt hlt

end M311Merkle
