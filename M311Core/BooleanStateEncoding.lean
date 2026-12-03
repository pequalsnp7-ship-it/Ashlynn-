import Mathlib

/-!
Ashlynn NSIS / M-311 Boolean State Encoding bridge.

The executable representation is BitVec 311. getLsbD i is coordinate i,
so coordinate 0 is the least-significant bit, matching the Python tuple.
The admissible domain is [0, 2^311 - 45). This module proves only the
encoding contract; it does not prove SAT reachability, population convergence,
protein folding, P = NP, or Bitcoin mining.
-/

namespace M311Core.BooleanStateEncoding

abbrev Width : Nat := 311

def PStar : Nat := 2 ^ Width - 45

def Admissible (n : Nat) : Prop := n < PStar

def encode (n : Nat) : BitVec Width := BitVec.ofNat Width n

def decode (bits : BitVec Width) : Nat := bits.toNat

/-- Python-compatible little-endian coordinate lookup. -/
def coordinate (bits : BitVec Width) (i : Fin Width) : Bool :=
  bits.toNat.testBit i.val

/-- Every admissible state is strictly below the full 311-bit capacity. -/
theorem admissible_lt_capacity {n : Nat} (h : Admissible n) : n < 2 ^ Width := by
  unfold Admissible PStar at h
  omega

/-- The Lean BitVec decoder exactly recovers every admissible Python integer. -/
theorem decode_encode {n : Nat} (h : Admissible n) :
    decode (encode n) = n := by
  unfold decode encode
  rw [BitVec.toNat_ofNat]
  exact Nat.mod_eq_of_lt (admissible_lt_capacity h)

/-- The encoding is injective over the admissible domain. -/
theorem encode_injective {a b : Nat}
    (ha : Admissible a) (hb : Admissible b)
    (h : encode a = encode b) : a = b := by
  have hd := congrArg decode h
  rw [decode_encode ha, decode_encode hb] at hd
  exact hd

/-- A 311-bit coordinate agrees with the corresponding little-endian bit. -/
theorem coordinate_encode {n : Nat} (h : Admissible n) (i : Fin Width) :
    coordinate (encode n) i = n.testBit i.val := by
  unfold coordinate encode
  rw [BitVec.toNat_ofNat]
  rw [Nat.mod_eq_of_lt (admissible_lt_capacity h)]

/-- Pack the nonce in bits 0..31 and salt in bits 32..63. -/
def packNonceSalt (nonce salt : Nat) : Nat :=
  nonce + salt * 2 ^ 32

def recoverNonce (packed : Nat) : Nat := packed % 2 ^ 32

def recoverSalt (packed : Nat) : Nat := (packed / 2 ^ 32) % 2 ^ 32

def UInt32 (n : Nat) : Prop := n < 2 ^ 32

theorem packNonceSalt_lt_2_64 {nonce salt : Nat}
    (hn : UInt32 nonce) (hs : UInt32 salt) :
    packNonceSalt nonce salt < 2 ^ 64 := by
  unfold UInt32 packNonceSalt at *
  omega

theorem recoverNonce_pack {nonce salt : Nat}
    (hn : UInt32 nonce) (_hs : UInt32 salt) :
    recoverNonce (packNonceSalt nonce salt) = nonce := by
  unfold UInt32 recoverNonce packNonceSalt at *
  have hmod : nonce % 2 ^ 32 = nonce := Nat.mod_eq_of_lt hn
  simp [Nat.add_mod, Nat.mul_mod, hmod]

theorem recoverSalt_pack {nonce salt : Nat}
    (hn : UInt32 nonce) (hs : UInt32 salt) :
    recoverSalt (packNonceSalt nonce salt) = salt := by
  unfold UInt32 recoverSalt packNonceSalt at *
  have hdiv : (nonce + salt * 2 ^ 32) / 2 ^ 32 = salt := by
    omega
  rw [hdiv]
  exact Nat.mod_eq_of_lt hs

theorem packNonceSalt_admissible {nonce salt : Nat}
    (hn : UInt32 nonce) (hs : UInt32 salt) :
    Admissible (packNonceSalt nonce salt) := by
  have hpack := packNonceSalt_lt_2_64 hn hs
  unfold Admissible PStar Width
  have hcapacity : 2 ^ 64 < 2 ^ 311 - 45 := by norm_num
  omega

/-- End-to-end nonce/salt round-trip through the canonical 311-bit state. -/
theorem nonceSalt_round_trip {nonce salt : Nat}
    (hn : UInt32 nonce) (hs : UInt32 salt) :
    recoverNonce (decode (encode (packNonceSalt nonce salt))) = nonce ∧
    recoverSalt (decode (encode (packNonceSalt nonce salt))) = salt := by
  have hp := packNonceSalt_admissible hn hs
  rw [decode_encode hp]
  exact ⟨recoverNonce_pack hn hs, recoverSalt_pack hn hs⟩

end M311Core.BooleanStateEncoding
