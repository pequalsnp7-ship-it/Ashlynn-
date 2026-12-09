import Hash.Sha256.Verified

/-!
M-311 cryptographic dependency boundary.

This package deliberately uses the upstream, pinned FIPS-180-4 SHA-256
refinement rather than reimplementing SHA-256 or claiming that harmonic
population tuning changes SHA-256 preimage probability.

The upstream theorem states that its executable SHA-256 result agrees with
its byte-list specification for every ByteArray input. This module makes
that theorem part of the M-311 verification build's explicit dependency
closure. Bitcoin SHA256d (two applications), 80-byte header serialization,
endianness, and target comparison remain separate obligations.
-/

#check Hash.Sha256.sha256_spec
#print axioms Hash.Sha256.sha256_spec
