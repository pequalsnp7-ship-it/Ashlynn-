import M311_SAT_Witness_Verifier

/-!
# M-311 lossless Boolean chunk encoding

A problem is partitioned into ordered clause chunks. The reassembly proof is
part of the data, so no clause can be silently omitted, duplicated, or
reordered. A Boolean state is still one assignment to the original variables.
Chunk-local truth values are diagnostics; acceptance is defined by the
reassembled original CNF and the independent witness semantics.
-/

namespace M311
namespace Complexity
namespace SAT
namespace BooleanChunks

/-- Ordered clause chunks together with a proof that they reassemble exactly. -/
structure ChunkedProblem (n : Nat) where
  source : CNF n
  chunks : List (CNF n)
  reassemble : chunks.flatten = source

/-- The complete Boolean state for the original variable set. -/
structure BooleanState (n : Nat) where
  bits : Assignment n

/-- A local truth value for each encoded clause chunk. -/
def chunkTruthVector {n : Nat} (problem : ChunkedProblem n)
    (state : BooleanState n) : List Bool :=
  problem.chunks.map (evalCNF state.bits)

/-- Authoritative acceptance evaluates the complete reassembled formula. -/
def accepts {n : Nat} (problem : ChunkedProblem n)
    (state : BooleanState n) : Bool :=
  evalCNF state.bits problem.chunks.flatten

/-- The chunk encoding preserves the original formula exactly. -/
theorem accepts_iff_source {n : Nat} (problem : ChunkedProblem n)
    (state : BooleanState n) :
    accepts problem state = evalCNF state.bits problem.source := by
  simp [accepts, problem.reassemble]

/-- The ordered chunk representation preserves the exact clause count. -/
theorem chunk_clause_count_exact {n : Nat} (problem : ChunkedProblem n) :
    problem.chunks.flatten.length = problem.source.length := by
  rw [problem.reassemble]

/-- Every accepted chunked state is an original-CNF satisfying witness. -/
theorem chunked_witness_sound {n : Nat} (problem : ChunkedProblem n)
    (state : BooleanState n) (h : accepts problem state = true) :
    CNFSatisfied state.bits problem.source := by
  apply (evalCNF_correct state.bits problem.source).mp
  simpa [accepts_iff_source] using h

/-- Every original satisfying state is accepted by the chunked representation. -/
theorem chunked_witness_complete {n : Nat} (problem : ChunkedProblem n)
    (state : BooleanState n)
    (h : CNFSatisfied state.bits problem.source) :
    accepts problem state = true := by
  rw [accepts_iff_source]
  exact (evalCNF_correct state.bits problem.source).mpr h

/-- A singleton chunk is the canonical base representation. Runtime chunkers
    may replace it with any partition carrying the same reassembly proof. -/
def singleton (source : CNF n) : ChunkedProblem n where
  source := source
  chunks := [source]
  reassemble := by simp

#print axioms accepts_iff_source
#print axioms chunk_clause_count_exact
#print axioms chunked_witness_sound
#print axioms chunked_witness_complete

end BooleanChunks
end SAT
end Complexity
end M311
