import M311_Bitcoin_Scalable_Population
import M311_Bitcoin_Boolean_Encoding

/-!
# M-311 population to Bitcoin SHA-256d consensus bridge

This bridge reuses the source-backed 640-bit header state and the existing
synchronous M-311 population transition. It serializes the six Bitcoin header
fields in consensus order, then applies the locally defined SHA-256d function
and the compact-target predicate from the Boolean encoding layer.

The mask and next frequency/IHO coordinates remain explicit transition
inputs, exactly as in the recovered population source. This module does not
invent a closed-loop policy for deriving those inputs.
-/

namespace M311
namespace Bitcoin
namespace PopulationSHA256Bridge

open BooleanState
open BooleanEncoding
open BlockCertificate
open SHA256
open Population

/-- Interpret eight consecutive Boolean coordinates as one wire byte,
with the least-significant bit first inside that byte. -/
def headerByte (header : HeaderBits) (byteIndex : Fin 80) : UInt8 :=
  UInt8.ofNat
    (∑ bit : Fin 8,
      if header ⟨byteIndex.val * 8 + bit.val, by omega⟩
      then 2 ^ bit.val else 0)

/-- Recover the six fixed-width Bitcoin header fields from the 640 Boolean
coordinates. Byte ranges are version [0,4), previous hash [4,36), merkle root
[36,68), time [68,72), nBits [72,76), and nonce [76,80). -/
def headerFieldsOfBits (header : HeaderBits) : HeaderFields :=
  { version := fun i => headerByte header ⟨i.val, by omega⟩
    previousBlockHash := fun i => headerByte header ⟨4 + i.val, by omega⟩
    merkleRoot := fun i => headerByte header ⟨36 + i.val, by omega⟩
    time := fun i => headerByte header ⟨68 + i.val, by omega⟩
    nBits := fun i => headerByte header ⟨72 + i.val, by omega⟩
    nonce := fun i => headerByte header ⟨76 + i.val, by omega⟩ }

/-- The exact wire serialization of a 640-bit Boolean header. -/
def headerBitsToBytes (header : HeaderBits) : List UInt8 :=
  serializeHeader (headerFieldsOfBits header)

/-- The six-field serialization always produces exactly 80 wire bytes. -/
theorem headerBitsToBytes_length (header : HeaderBits) :
    (headerBitsToBytes header).length = 80 := by
  exact serializeHeader_length (headerFieldsOfBits header)

/-- Each version byte is read from its corresponding eight Boolean bits. -/
theorem version_byte_slice (header : HeaderBits) (i : Fin 4) :
    (headerFieldsOfBits header).version i =
      headerByte header ⟨i.val, by omega⟩ := rfl

/-- Each previous-hash byte is read from wire offsets 4 through 35. -/
theorem previous_hash_byte_slice (header : HeaderBits) (i : Fin 32) :
    (headerFieldsOfBits header).previousBlockHash i =
      headerByte header ⟨4 + i.val, by omega⟩ := rfl

/-- Each merkle-root byte is read from wire offsets 36 through 67. -/
theorem merkle_root_byte_slice (header : HeaderBits) (i : Fin 32) :
    (headerFieldsOfBits header).merkleRoot i =
      headerByte header ⟨36 + i.val, by omega⟩ := rfl

/-- Each timestamp byte is read from wire offsets 68 through 71. -/
theorem timestamp_byte_slice (header : HeaderBits) (i : Fin 4) :
    (headerFieldsOfBits header).time i =
      headerByte header ⟨68 + i.val, by omega⟩ := rfl

/-- Each compact-target byte is read from wire offsets 72 through 75. -/
theorem compact_target_byte_slice (header : HeaderBits) (i : Fin 4) :
    (headerFieldsOfBits header).nBits i =
      headerByte header ⟨72 + i.val, by omega⟩ := rfl

/-- Each nonce byte is read from wire offsets 76 through 79. -/
theorem nonce_byte_slice (header : HeaderBits) (i : Fin 4) :
    (headerFieldsOfBits header).nonce i =
      headerByte header ⟨76 + i.val, by omega⟩ := rfl

/-- Independent mainnet consensus check over the serialized Boolean header:
the nBits field must decode to a valid mainnet target and the local SHA-256d
digest, interpreted with Bitcoin's little-endian PoW byte order, must not
exceed that target. -/
def independentlyCheckMainnetHeader (header : HeaderBits) : Bool :=
  mainnetHeaderPowPredicate (headerFieldsOfBits header)

/-- The Boolean result is equivalent to the exact compact-target and
SHA-256d consensus proposition. -/
theorem independentlyCheckMainnetHeader_correct (header : HeaderBits) :
    independentlyCheckMainnetHeader header = true ↔
      headerMainnetTargetValid (headerFieldsOfBits header) ∧
      sha256dInteger (serializeHeader (headerFieldsOfBits header)) ≤
        headerExpandedTarget (headerFieldsOfBits header) := by
  simp [independentlyCheckMainnetHeader, mainnetHeaderPowPredicate]

/-- Independently check one logical population member after one actual
synchronous M-311 population transition. -/
def populationAgentMainnetCheck
    (p : PopulationState)
    (masks : LogicalAgent → HeaderBits)
    (nextFrequency nextIho : LogicalAgent → ℚ)
    (i : LogicalAgent) : Bool :=
  independentlyCheckMainnetHeader
    ((advancePopulation p masks nextFrequency nextIho).member i).header

/-- The population transition changes the selected member's header by its
source-defined Boolean mask, without altering the serialization contract. -/
theorem population_transition_updates_header
    (p : PopulationState)
    (masks : LogicalAgent → HeaderBits)
    (nextFrequency nextIho : LogicalAgent → ℚ)
    (i : LogicalAgent) :
    ((advancePopulation p masks nextFrequency nextIho).member i).header =
      applyMask (p.member i).header (masks i) :=
  advancePopulation_header p masks nextFrequency nextIho i

/-- The post-transition verifier checks the exact header produced by the
actual population update; it does not verify a stale pre-transition header. -/
theorem population_transition_check_recomputes_header
    (p : PopulationState)
    (masks : LogicalAgent → HeaderBits)
    (nextFrequency nextIho : LogicalAgent → ℚ)
    (i : LogicalAgent) :
    populationAgentMainnetCheck p masks nextFrequency nextIho i =
      independentlyCheckMainnetHeader
        (applyMask (p.member i).header (masks i)) := by
  simp [populationAgentMainnetCheck, population_transition_updates_header]

/-- Soundness of the independent consensus check on the actual post-update
population member. -/
theorem population_transition_mainnet_sound
    (p : PopulationState)
    (masks : LogicalAgent → HeaderBits)
    (nextFrequency nextIho : LogicalAgent → ℚ)
    (i : LogicalAgent)
    (hcheck : populationAgentMainnetCheck p masks nextFrequency nextIho i = true) :
    headerMainnetTargetValid
        (headerFieldsOfBits (applyMask (p.member i).header (masks i))) ∧
      sha256dInteger
        (serializeHeader
          (headerFieldsOfBits (applyMask (p.member i).header (masks i)))) ≤
        headerExpandedTarget
          (headerFieldsOfBits (applyMask (p.member i).header (masks i))) := by
  rw [population_transition_check_recomputes_header] at hcheck
  exact (independentlyCheckMainnetHeader_correct
    (applyMask (p.member i).header (masks i))).mp hcheck

end PopulationSHA256Bridge
end Bitcoin
end M311
