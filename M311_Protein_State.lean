import Mathlib

/-!
# M-311 protein input state

This module defines a typed, exact-integer input representation for protein
sequence and residue coordinates. It is an input/constraint layer only: it
does not claim to predict a native fold or establish physical accuracy.
-/

namespace M311
namespace Protein

/-- The 20 standard amino-acid residue types, represented by finite codes. -/
abbrev AminoAcid := Fin 20

/-- One residue with its sequence position and integer lattice coordinates. -/
structure Residue where
  index : Nat
  aminoAcid : AminoAcid
  x : Int
  y : Int
  z : Int
  deriving DecidableEq, Repr

/-- A finite protein input: ordered residues with explicit coordinates. -/
structure ProteinInput where
  residues : List Residue
  deriving DecidableEq, Repr

/-- Exact sequence projection; no floating-point conversion is involved. -/
def encodeSequence (input : ProteinInput) : List AminoAcid :=
  input.residues.map Residue.aminoAcid

/-- Exact integer squared Euclidean distance between two residue coordinates. -/
def squaredDistance (a b : Residue) : Int :=
  (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2

/-- A distance restraint is an exact equality on squared integer distances. -/
def DistanceRestraint (a b : Residue) (targetSquared : Int) : Prop :=
  squaredDistance a b = targetSquared

/-- A finite collection of pairwise distance restraints. -/
abbrev Restraints := List (Nat × Nat × Int)

/-- The encoded M-311 input state keeps sequence and geometry together. -/
structure EncodedState where
  sequence : List AminoAcid
  residues : List Residue
  restraints : Restraints
  deriving DecidableEq, Repr

/-- Encoding preserves the residue order and amino-acid labels exactly. -/
def encode (input : ProteinInput) (restraints : Restraints) : EncodedState :=
  { sequence := encodeSequence input
    residues := input.residues
    restraints := restraints }

/-- The sequence component of the encoded state is exactly the source sequence. -/
theorem encode_sequence_exact (input : ProteinInput) (restraints : Restraints) :
    (encode input restraints).sequence = encodeSequence input := rfl

/-- Encoding does not change the number or order of coordinate-bearing residues. -/
theorem encode_residues_exact (input : ProteinInput) (restraints : Restraints) :
    (encode input restraints).residues = input.residues := rfl

/-- Sequence length is preserved by the sequence projection. -/
theorem encodeSequence_length (input : ProteinInput) :
    (encodeSequence input).length = input.residues.length := by
  simp [encodeSequence]

end Protein
end M311
