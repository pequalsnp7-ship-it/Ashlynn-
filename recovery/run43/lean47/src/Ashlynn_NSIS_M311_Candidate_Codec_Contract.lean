import Ashlynn_NSIS_Finite_Assignment_Bridge

/-!
Ashlynn NSIS / M-311 — candidate encoding/decoder refinement contract.

This module deliberately separates three statements that older reports tended
to conflate:

1. the independent Boolean verifier is correct for the finite CNF AST;
2. a candidate codec can represent every finite assignment if it has a proved
   decode-after-encode round trip;
3. an actual M-311 state implementation must instantiate that codec contract.

No actual M-311/Newton-Rotor/SEB codec is supplied here. The abstract codec
contract is a conditional interface, not a proof that the current geometric
encoder implements it. An identity codec is included only as a semantic test
fixture. The Plucker counterexample at the end records that variety closure
alone does not imply satisfiability of an unrelated CNF.

Candidate generation/ranking is not imported. The verifier consumes only the
exact parsed CNF and the decoded assignment. No target/hash-derived input or
gradient mechanism appears in this module.
-/

namespace AshlynnNSIS.M311Codec

open AshlynnNSIS
open AshlynnNSIS.DIMACS

/-- Independent verification of a finite-domain CNF and assignment. -/
def verifyFiniteCNF {n : Nat} (φ : FiniteCNF n) (a : FiniteAssignment n) : Bool :=
  verifyAssignment (toGeneralCNF φ) (extendFiniteAssignment a)

/-- The finite verifier is equivalent to the finite recursive CNF semantics. -/
theorem verifyFiniteCNF_iff {n : Nat}
    (φ : FiniteCNF n) (a : FiniteAssignment n) :
    verifyFiniteCNF φ a = true ↔ FiniteFormulaSat a φ := by
  change verifyAssignment (toGeneralCNF φ) (extendFiniteAssignment a) = true ↔
    FiniteFormulaSat a φ
  exact (verifyAssignment_iff _ _).trans (finiteFormulaSat_general_iff a φ).symm

/--
A codec contract for a candidate state representation.

`decode_encode` is the central obligation: encoding any finite Boolean
assignment and decoding it must recover exactly that assignment. An actual
M-311 implementation must prove this field from its concrete state and
quantization/decoder equations; it may not assume it without evidence.
-/
structure CandidateCodec (n : Nat) where
  State : Type
  encode : FiniteAssignment n → State
  decode : State → Option (FiniteAssignment n)
  decode_encode : ∀ a, decode (encode a) = some a

/-- Fail-closed verifier: undecodable states are rejected. -/
def verifyDecoded {n : Nat} (codec : CandidateCodec n)
    (φ : FiniteCNF n) (state : codec.State) : Bool :=
  match codec.decode state with
  | none => false
  | some assignment => verifyFiniteCNF φ assignment

/-- Acceptance is exactly existence of a decoded assignment satisfying φ. -/
theorem verifyDecoded_iff {n : Nat} (codec : CandidateCodec n)
    (φ : FiniteCNF n) (state : codec.State) :
    verifyDecoded codec φ state = true ↔
      ∃ a, codec.decode state = some a ∧ FiniteFormulaSat a φ := by
  cases hdecode : codec.decode state with
  | none => simp [verifyDecoded, hdecode]
  | some a =>
      simp [verifyDecoded, hdecode, verifyFiniteCNF_iff]

/-- Any accepted decoded candidate is a witness for the supplied finite CNF. -/
theorem acceptedDecodedCandidate_sound {n : Nat}
    (codec : CandidateCodec n) (φ : FiniteCNF n) (state : codec.State)
    (h : verifyDecoded codec φ state = true) :
    ∃ a, codec.decode state = some a ∧ FiniteFormulaSat a φ :=
  (verifyDecoded_iff codec φ state).mp h

/-- Malformed or undecodable states fail closed; they are not UNSAT evidence. -/
theorem decodeFailure_rejects {n : Nat} (codec : CandidateCodec n)
    (φ : FiniteCNF n) (state : codec.State)
    (h : codec.decode state = none) :
    verifyDecoded codec φ state = false := by
  simp [verifyDecoded, h]

/-- The round-trip contract makes the encoder injective. -/
theorem encode_injective {n : Nat} (codec : CandidateCodec n) :
    Function.Injective codec.encode := by
  intro a b h
  have hdecode := congrArg codec.decode h
  rw [codec.decode_encode a, codec.decode_encode b] at hdecode
  cases hdecode
  rfl

/--
For any codec satisfying `decode_encode`, the encoded state of every
satisfying assignment is accepted by the independent verifier.
This is representation completeness, not a reachability theorem about a
population transition.
-/
theorem encode_satisfyingAssignment_verified {n : Nat}
    (codec : CandidateCodec n) (φ : FiniteCNF n)
    (a : FiniteAssignment n) (hSat : FiniteFormulaSat a φ) :
    verifyDecoded codec φ (codec.encode a) = true := by
  rw [verifyDecoded_iff]
  exact ⟨a, codec.decode_encode a, hSat⟩

/--
Satisfiability of φ is equivalent to existence of an accepted codec state.
The forward direction depends on the codec's explicit round-trip field; the
reverse direction is only verifier soundness. This says nothing about whether
an algorithm can find that state or how much work it takes.
-/
theorem codec_satisfiability_iff {n : Nat}
    (codec : CandidateCodec n) (φ : FiniteCNF n) :
    (∃ a, FiniteFormulaSat a φ) ↔
      ∃ state : codec.State, verifyDecoded codec φ state = true := by
  constructor
  · rintro ⟨a, hSat⟩
    exact ⟨codec.encode a, encode_satisfyingAssignment_verified codec φ a hSat⟩
  · rintro ⟨state, hAccepted⟩
    obtain ⟨a, _, hSat⟩ := (verifyDecoded_iff codec φ state).mp hAccepted
    exact ⟨a, hSat⟩

/--
Bind the codec verifier to the parser's exact successful String source.
`ParsedDimacs raw` stores `sourceText = raw` and `parseDimacsCore raw = some core`.
The raw-byte/UTF-8 decoder still has to construct the exact-byte witness from
`Ashlynn_NSIS_Byte_Exactness_Spec`.
-/
def verifyParsedCandidate {raw : String} (parsed : ParsedDimacs raw)
    (codec : CandidateCodec parsed.core.variableCount)
    (state : codec.State) : Bool :=
  verifyDecoded codec parsed.core.clauses state

/-- Exact parsed-source acceptance implies satisfaction of the parsed CNF. -/
theorem acceptedParsedCandidate_sound {raw : String}
    (parsed : ParsedDimacs raw)
    (codec : CandidateCodec parsed.core.variableCount)
    (state : codec.State)
    (h : verifyParsedCandidate parsed codec state = true) :
    ∃ a, codec.decode state = some a ∧
      FiniteFormulaSat a parsed.core.clauses := by
  exact (verifyDecoded_iff codec parsed.core.clauses state).mp h

/-- A satisfying parsed assignment has a representable accepted codec state. -/
theorem parsedCodec_satisfiability_iff {raw : String}
    (parsed : ParsedDimacs raw)
    (codec : CandidateCodec parsed.core.variableCount) :
    (∃ a, FiniteFormulaSat a parsed.core.clauses) ↔
      ∃ state : codec.State, verifyParsedCandidate parsed codec state = true := by
  exact codec_satisfiability_iff codec parsed.core.clauses

/-- Finite exhaustive decision oracle over the original Boolean assignment
    domain. It is complete by finite enumeration, but its search space has
    exactly `2^n` assignments and is not a polynomial-time result. -/
def exhaustiveSatDecision {n : Nat} (φ : FiniteCNF n) : Bool :=
  decide (∃ a : FiniteAssignment n, FiniteFormulaSat a φ)

theorem exhaustiveSatDecision_iff {n : Nat} (φ : FiniteCNF n) :
    exhaustiveSatDecision φ = true ↔
      ∃ a : FiniteAssignment n, FiniteFormulaSat a φ := by
  classical
  simp [exhaustiveSatDecision]

theorem exhaustiveUnsat_sound {n : Nat} (φ : FiniteCNF n)
    (h : exhaustiveSatDecision φ = false) :
    ¬ ∃ a : FiniteAssignment n, FiniteFormulaSat a φ := by
  intro hSat
  have hTrue : exhaustiveSatDecision φ = true :=
    (exhaustiveSatDecision_iff φ).2 hSat
  simp [h] at hTrue

/-- Identity codec used only to test the interface against finite assignments. -/
def identityCodec (n : Nat) : CandidateCodec n where
  State := FiniteAssignment n
  encode := id
  decode := some
  decode_encode := by intro a; rfl

/-- The identity fixture satisfies the codec round-trip contract definitionally. -/
theorem identityCodec_satisfiability_iff {n : Nat} (φ : FiniteCNF n) :
    (∃ a, FiniteFormulaSat a φ) ↔
      ∃ state : (identityCodec n).State,
        verifyDecoded (identityCodec n) φ state = true :=
  codec_satisfiability_iff (identityCodec n) φ

end AshlynnNSIS.M311Codec

namespace AshlynnNSIS.M311Codec.GeometryAudit

open AshlynnNSIS.DIMACS

/-- Exact integer Plucker coordinates; no floating-point residual is used. -/
structure Plucker6Z where
  p12 : Int
  p13 : Int
  p14 : Int
  p23 : Int
  p24 : Int
  p34 : Int
  deriving DecidableEq, Repr

/-- Gr(2,4) Plucker quadratic relation in the stated coordinate convention. -/
def pluckerResidual (p : Plucker6Z) : Int :=
  p.p12 * p.p34 - p.p13 * p.p24 + p.p14 * p.p23

def PluckerValid (p : Plucker6Z) : Prop := pluckerResidual p = 0

def zeroPlucker : Plucker6Z :=
  ⟨0, 0, 0, 0, 0, 0⟩

theorem zeroPlucker_valid : PluckerValid zeroPlucker := by
  decide

/-- Contradictory positive/negative unit clauses over one finite variable. -/
def contradictoryUnitCNF : FiniteCNF 1 :=
  [[(⟨0, by decide⟩, true)], [(⟨0, by decide⟩, false)]]

theorem contradictoryUnitCNF_unsat :
    ¬ ∃ a : FiniteAssignment 1, FiniteFormulaSat a contradictoryUnitCNF := by
  rintro ⟨a, hSat⟩
  have hPos : finiteEvalLit a (⟨0, by decide⟩, true) = true := by
    simpa [contradictoryUnitCNF, FiniteFormulaSat, FiniteClauseSat] using hSat.1
  have hNeg : finiteEvalLit a (⟨0, by decide⟩, false) = true := by
    simpa [contradictoryUnitCNF, FiniteFormulaSat, FiniteClauseSat] using hSat.2.1
  have hPosValue : a ⟨0, by decide⟩ = true := of_decide_eq_true hPos
  have hNegValue : a ⟨0, by decide⟩ = false := of_decide_eq_true hNeg
  have hFalse : true = false := hPosValue.symm.trans hNegValue
  cases hFalse

/--
A zero Plucker point is geometrically valid while this CNF is unsatisfiable.
Thus the Plucker quadric equation by itself is not a SAT encoding theorem.
-/
theorem pluckerClosure_does_not_imply_CNF_satisfiable :
    PluckerValid zeroPlucker ∧
      ¬ ∃ a : FiniteAssignment 1, FiniteFormulaSat a contradictoryUnitCNF :=
  ⟨zeroPlucker_valid, contradictoryUnitCNF_unsat⟩

end AshlynnNSIS.M311Codec.GeometryAudit
