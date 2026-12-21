import Mathlib

/-!
# Bitcoin compact-target decoding

This module formalizes the compact nBits representation used in Bitcoin block
headers. It keeps the mantissa, exponent, sign, and overflow checks explicit.
The network proof-of-work limit is checked separately from the compact format.
-/ 

namespace M311
namespace Bitcoin
namespace CompactTarget

/-- The compact field is exactly the unsigned 32-bit nBits header field. -/
def compactBitsFitsUInt32 (bits : Nat) : Prop := bits < 2^32

def compactSize (bits : Nat) : Nat := bits / 2^24

def compactWord (bits : Nat) : Nat := bits % 2^24

def compactMantissa (bits : Nat) : Nat := compactWord bits % 2^23

def compactNegative (bits : Nat) : Bool :=
  compactMantissa bits != 0 && compactWord bits / 2^23 != 0

def compactOverflow (bits : Nat) : Bool :=
  let size := compactSize bits
  let word := compactMantissa bits
  word != 0 &&
    (size > 34 || (word > 255 && size > 33) ||
      (word > 65535 && size > 32))

/-- Expand the unsigned mantissa according to Bitcoin's compact exponent. -/
def expandedTarget (bits : Nat) : Nat :=
  let size := compactSize bits
  let word := compactMantissa bits
  if size <= 3 then
    word / 2^(8*(3-size))
  else
    word * 2^(8*(size-3))

/-- A valid network target must be a uint32 compact field, nonnegative,
nonoverflowing, positive, and no greater than that network's powLimit. -/
def compactTargetValid (bits powLimit : Nat) : Prop :=
  compactBitsFitsUInt32 bits ∧
  compactNegative bits = false ∧
  compactOverflow bits = false ∧
  0 < expandedTarget bits ∧
  expandedTarget bits ≤ powLimit

/-- Mainnet's difficulty-one compact nBits value. -/
def mainnetDifficultyOneBits : Nat := 486604799

/-- Mainnet's difficulty-one target, written exactly as an integer. -/
def mainnetPowLimit : Nat := 65535 * 2^208

theorem mainnet_difficulty_one_components :
    compactSize mainnetDifficultyOneBits = 29 ∧
    compactWord mainnetDifficultyOneBits = 65535 ∧
    compactMantissa mainnetDifficultyOneBits = 65535 := by
  norm_num [mainnetDifficultyOneBits, compactSize, compactWord,
    compactMantissa]

theorem mainnet_difficulty_one_fits_uint32 :
    compactBitsFitsUInt32 mainnetDifficultyOneBits := by
  norm_num [compactBitsFitsUInt32, mainnetDifficultyOneBits]

theorem mainnet_difficulty_one_not_negative :
    compactNegative mainnetDifficultyOneBits = false := by
  norm_num [compactNegative, compactWord, compactMantissa,
    mainnetDifficultyOneBits]

theorem mainnet_difficulty_one_no_overflow :
    compactOverflow mainnetDifficultyOneBits = false := by
  norm_num [compactOverflow, compactSize, compactWord,
    compactMantissa, mainnetDifficultyOneBits]

theorem mainnet_difficulty_one_expands_exactly :
    expandedTarget mainnetDifficultyOneBits = mainnetPowLimit := by
  norm_num [expandedTarget, compactSize, compactWord,
    compactMantissa, mainnetDifficultyOneBits, mainnetPowLimit]

theorem mainnet_difficulty_one_target_valid :
    compactTargetValid mainnetDifficultyOneBits mainnetPowLimit := by
  refine ⟨mainnet_difficulty_one_fits_uint32,
    mainnet_difficulty_one_not_negative,
    mainnet_difficulty_one_no_overflow, ?_, ?_⟩
  · rw [mainnet_difficulty_one_expands_exactly, mainnetPowLimit]
    positivity
  · rw [mainnet_difficulty_one_expands_exactly]

theorem mainnet_pow_limit_below_256_bits :
    mainnetPowLimit < 2^256 := by
  norm_num [mainnetPowLimit]

/-- Zero compact mantissa is rejected rather than accepted as a target. -/
theorem zero_compact_target_rejected :
    ¬ compactTargetValid 0 mainnetPowLimit := by
  norm_num [compactTargetValid, compactBitsFitsUInt32, compactNegative,
    compactOverflow, compactSize, compactWord, compactMantissa,
    expandedTarget, mainnetPowLimit]

/-- A set compact sign bit with nonzero mantissa is rejected. -/
theorem negative_compact_target_rejected :
    ¬ compactTargetValid (29 * 2^24 + 2^23 + 65535) mainnetPowLimit := by
  norm_num [compactTargetValid, compactBitsFitsUInt32, compactNegative,
    compactOverflow, compactSize, compactWord, compactMantissa,
    expandedTarget, mainnetPowLimit]

/-- The Bitcoin Core exponent overflow boundary is rejected. -/
theorem overflowing_compact_target_rejected :
    ¬ compactTargetValid (35 * 2^24 + 1) mainnetPowLimit := by
  norm_num [compactTargetValid, compactBitsFitsUInt32, compactNegative,
    compactOverflow, compactSize, compactWord, compactMantissa,
    expandedTarget, mainnetPowLimit]

/-- Values outside the 32-bit header field are rejected. -/
theorem non_uint32_compact_field_rejected :
    ¬ compactTargetValid (2^32) mainnetPowLimit := by
  norm_num [compactTargetValid, compactBitsFitsUInt32, mainnetPowLimit]

/-- A positive, well-formed compact value above mainnet powLimit is rejected. -/
theorem above_mainnet_pow_limit_rejected :
    ¬ compactTargetValid (30 * 2^24 + 65535) mainnetPowLimit := by
  norm_num [compactTargetValid, compactBitsFitsUInt32, compactNegative,
    compactOverflow, compactSize, compactWord, compactMantissa,
    expandedTarget, mainnetPowLimit]

end CompactTarget
end Bitcoin
end M311
