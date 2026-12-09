import M311_Bitcoin_Boolean_State

/-!
# M-311 structured Bitcoin block-header candidate space

A Bitcoin header is not an arbitrary 640-bit string when it is to be submitted
as a valid block. It has six consensus-defined fields. This structure keeps
those fields separate so candidate generation cannot silently mutate arbitrary
bits and call the result a valid block header.

This module specifies the field-level search domain. It does not yet implement
the byte serializer, transaction/Merkle construction, or SHA-256d refinement.
-/ 

namespace M311
namespace Bitcoin
namespace HeaderModel

/-- The 32-bit nonce field as an exact finite domain. -/
abbrev Nonce := Fin (2 ^ 32)

/-- The six logical fields of an 80-byte Bitcoin block header. -/
structure HeaderFields where
  version : UInt32
  previousBlock : Fin 32 → UInt8
  merkleRoot : Fin 32 → UInt8
  timestamp : UInt32
  nBits : UInt32
  nonce : Nonce

/-- Roll only the nonce while holding the block template fields fixed. -/
def withNonce (header : HeaderFields) (nonce : Nonce) : HeaderFields :=
  { header with nonce := nonce }

/-- Nonce rolling preserves the version field. -/
theorem withNonce_version (h : HeaderFields) (n : Nonce) :
    (withNonce h n).version = h.version := rfl

/-- Nonce rolling preserves the previous-block commitment. -/
theorem withNonce_previousBlock (h : HeaderFields) (n : Nonce) :
    (withNonce h n).previousBlock = h.previousBlock := rfl

/-- Nonce rolling preserves the Merkle-root commitment. -/
theorem withNonce_merkleRoot (h : HeaderFields) (n : Nonce) :
    (withNonce h n).merkleRoot = h.merkleRoot := rfl

/-- Nonce rolling preserves the timestamp. -/
theorem withNonce_timestamp (h : HeaderFields) (n : Nonce) :
    (withNonce h n).timestamp = h.timestamp := rfl

/-- Nonce rolling preserves the compact target field. -/
theorem withNonce_nBits (h : HeaderFields) (n : Nonce) :
    (withNonce h n).nBits = h.nBits := rfl

/-- Nonce rolling installs exactly the requested nonce. -/
theorem withNonce_nonce (h : HeaderFields) (n : Nonce) :
    (withNonce h n).nonce = n := rfl

/-- Distinct nonce values produce distinct structured headers for one template. -/
theorem withNonce_injective (h : HeaderFields) :
    Function.Injective (withNonce h) := by
  intro n₁ n₂ hEq
  have hNonce := congrArg HeaderFields.nonce hEq
  exact hNonce

/-- Exactly 2^32 nonce choices exist for each fixed structured template. -/
theorem nonce_domain_cardinality :
    Fintype.card Nonce = 2 ^ 32 := by
  simp [Nonce]

/-- The nonce field alone provides a finite 2^32 candidate range. -/
theorem nonce_domain_exact :
    Fintype.card Nonce = 4_294_967_296 := by
  norm_num [Nonce]

/-- A fixed template is the five non-nonce fields. -/
structure BlockTemplate where
  version : UInt32
  previousBlock : Fin 32 → UInt8
  merkleRoot : Fin 32 → UInt8
  timestamp : UInt32
  nBits : UInt32

/-- Attach one nonce to a fixed template. -/
def instantiate (template : BlockTemplate) (nonce : Nonce) : HeaderFields :=
  { version := template.version
    previousBlock := template.previousBlock
    merkleRoot := template.merkleRoot
    timestamp := template.timestamp
    nBits := template.nBits
    nonce := nonce }

/-- For a fixed template, different nonces give different header records. -/
theorem instantiate_injective (template : BlockTemplate) :
    Function.Injective (instantiate template) := by
  intro n₁ n₂ hEq
  exact congrArg HeaderFields.nonce hEq

/-- This explicit predicate marks fields that are not changed by nonce rolling. -/
def SameTemplateFields (a b : HeaderFields) : Prop :=
  a.version = b.version ∧
  a.previousBlock = b.previousBlock ∧
  a.merkleRoot = b.merkleRoot ∧
  a.timestamp = b.timestamp ∧
  a.nBits = b.nBits

theorem nonce_roll_same_template (h : HeaderFields) (n : Nonce) :
    SameTemplateFields h (withNonce h n) := by
  exact ⟨rfl, rfl, rfl, rfl, rfl⟩

end HeaderModel
end Bitcoin
end M311
