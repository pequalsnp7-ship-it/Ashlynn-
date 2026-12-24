# Ashlynn NSIS / M-311 — Chunked Boolean Header Encoding

## Purpose

This specification defines a deterministic, lossless chunked encoding of a Bitcoin 80-byte block header before any M-311 manifold operation. It is an input representation contract, not a claim that the Newton Rotor recurrence or deterministic snap has been recovered.

## Canonical field chunks

The serialized header is split by its Bitcoin wire-format fields, preserving the exact 80 input bytes and byte order:

| Chunk | Header field | Byte offset | Bytes | Boolean bits |
|---|---|---:|---:|---:|
| C0 | version | 0 | 4 | 32 |
| C1 | previous-block hash | 4 | 32 | 256 |
| C2 | Merkle root | 36 | 32 | 256 |
| C3 | timestamp | 68 | 4 | 32 |
| C4 | nBits | 72 | 4 | 32 |
| C5 | nonce | 76 | 4 | 32 |
| Total | serialized header | 0 | 80 | 640 |

Each byte is expanded MSB-first: for byte b, bit positions 0 through 7 are (b >> (7 - j)) & 1. The bit index within the complete 640-bit vector is 8 times the byte offset plus j. Chunks are concatenated in C0, C1, C2, C3, C4, C5 order. No byte reversal, integer reinterpretation, normalization, or field reordering is permitted in this Boolean codec.

## Word subdivision

For controller transport and bounded intermediate objects, each chunk may be subdivided into consecutive 32-bit words without changing the byte stream. C0, C3, C4 and C5 each contain one word. C1 and C2 each contain eight words. Within each word, the four original bytes remain in wire order and each byte remains MSB-first in the Boolean view. Word grouping is metadata only; SHA-256d must consume the original 80 serialized bytes.

## Required codec laws

Let encodeHeader map an 80-byte header to the six ordered Boolean chunks, and let decodeHeader reassemble them.

1. Totality: every input of exactly 80 bytes has an encoding.
2. Shape: the chunk bit lengths are exactly 32, 256, 256, 32, 32, and 32.
3. Round trip: decodeHeader (encodeHeader h) = h for every 80-byte header h.
4. Boolean fidelity: every output bit is exactly the corresponding input byte bit under the stated MSB-first index map.
5. Chunk concatenation: concatenating C0 through C5 yields exactly 640 bits and is identical to the flat reference encoding.
6. No hidden witness: encoding depends only on the supplied serialized header bytes.
7. Independent verification: the verifier hashes the reassembled original bytes with Bitcoin SHA-256d and applies the consensus target comparison; manifold/controller metadata cannot override it.

## M-311 handoff boundary

After these codec laws are implemented and tested, the six typed chunks can be passed to the source-backed M-311 state constructor. That constructor must preserve chunk identity and Boolean semantics. PHG / Grassmannian / Plücker / IHO / SEB / Information-Lagrangian / Newton Rotor stages must each have exact types, domains, constants, and transition equations. A typed placeholder interface is acceptable while source equations are missing; an invented recurrence is not.

The deterministic controller target is a uniquely defined transition for fixed input and fixed parameters, followed by a uniquely determined snap or a proved explicit no-snap result. The current repository source review does not establish the original Newton Rotor recurrence, unique snap, termination, or a polynomial bound.

## Bitcoin mining boundary

Chunked encoding is deterministic and lossless, but it does not itself find a valid proof-of-work nonce. The BM1370 performs SHA-256d hashing through the Stratum mining protocol. Any proposed M-311 candidate-generation influence must be source-backed, benchmarked, and checked by an independent Bitcoin consensus verifier. Accepted shares and found blocks are separate evidence.

## Implementation sequence

1. Implement the 80-byte field splitter and six chunk types.
2. Implement the MSB-first chunk encoder and exact inverse decoder.
3. Add exhaustive byte-position tests and known Bitcoin header vectors.
4. Prove the codec round-trip and concatenation laws in Lean.
5. Only then connect the typed chunks to the recovered M-311 manifold/rotor equations.
6. Keep the Gamma launcher as orchestration and telemetry; it must report which mathematical stages are genuinely implemented and verified.