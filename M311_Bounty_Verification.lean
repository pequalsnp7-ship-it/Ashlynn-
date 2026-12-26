/-!
# Ashlynn NSIS / M-311: Bug-bounty evidence bridge

This module formalizes the boundary between scanner indicators and a
reportable, independently validated security finding. It does not claim
that static symbol matches establish vulnerabilities, and it does not
formalize a cryptographic hash implementation.
-/

namespace Ashlynn
namespace M311
namespace Bounty

/-- Boolean evidence emitted by the external static-analysis pipeline. -/
structure Finding where
  symbolIndicator : Bool
  scopeAuthorized : Bool
  reproduced : Bool
  evidenceComplete : Bool
  impactEstablished : Bool
  digestMatches : Bool
  deriving DecidableEq, Repr

/-- M-311 state encoding: a fixed-order Boolean vector. -/
def encode (f : Finding) : List Bool :=
  [ f.symbolIndicator
  , f.scopeAuthorized
  , f.reproduced
  , f.evidenceComplete
  , f.impactEstablished
  , f.digestMatches
  ]

theorem encode_length (f : Finding) : (encode f).length = 6 := by
  rfl

/-- Eligibility requires every independent validation gate. -/
def bountyEligible (f : Finding) : Prop :=
  f.symbolIndicator = true ∧
  f.scopeAuthorized = true ∧
  f.reproduced = true ∧
  f.evidenceComplete = true ∧
  f.impactEstablished = true ∧
  f.digestMatches = true

theorem eligible_requires_authorization
    (f : Finding) (h : bountyEligible f) :
    f.scopeAuthorized = true := h.2.1

theorem eligible_requires_reproduction
    (f : Finding) (h : bountyEligible f) :
    f.reproduced = true := h.2.2.1

theorem eligible_requires_complete_evidence
    (f : Finding) (h : bountyEligible f) :
    f.evidenceComplete = true := h.2.2.2.1

theorem eligible_requires_established_impact
    (f : Finding) (h : bountyEligible f) :
    f.impactEstablished = true := h.2.2.2.2.1

theorem eligible_requires_matching_digest
    (f : Finding) (h : bountyEligible f) :
    f.digestMatches = true := h.2.2.2.2.2

/-- A symbol match by itself does not satisfy bounty eligibility. -/
theorem symbol_indicator_alone_is_insufficient :
    ∃ f : Finding,
      f.symbolIndicator = true ∧
      ¬ bountyEligible f := by
  refine ⟨
    { symbolIndicator := true
      scopeAuthorized := false
      reproduced := false
      evidenceComplete := false
      impactEstablished := false
      digestMatches := false },
    rfl, ?_⟩
  intro h
  simp [bountyEligible] at h

/-- An out-of-scope result can never be bounty-eligible. -/
theorem out_of_scope_not_eligible
    (f : Finding) (h : f.scopeAuthorized = false) :
    ¬ bountyEligible f := by
  intro eligible
  rcases eligible with ⟨_, hs, _, _, _, _⟩
  simp [h] at hs

/-- A candidate is not promoted unless every gate is satisfied. -/
def classification (f : Finding) : String :=
  if h : bountyEligible f then "REPORTABLE_CANDIDATE"
  else "REVIEW_REQUIRED"

theorem classification_reportable_iff
    (f : Finding) :
    classification f = "REPORTABLE_CANDIDATE" ↔ bountyEligible f := by
  by_cases h : bountyEligible f <;> simp [classification, h]

end Bounty
end M311
end Ashlynn
