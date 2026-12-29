# Ashlynn1 hybrid Bitcoin problem-space encoding

This is a chunked specification, not a claim that every chunk is implemented or
verified. Each chunk has explicit inputs, Boolean predicates, invariants, and
an evidence boundary. Unknown facts are represented as unknown, never silently
coerced to false.

## Encoding discipline

Each proposition is represented by two Boolean bits: `known` and `value`.
- (known=0, value=0): unknown
- (known=1, value=0): known false
- (known=1, value=1): known true
- (known=0, value=1): invalid encoding

This prevents missing telemetry from being misreported as a negative result.
The encoding preserves Bitcoin consensus semantics; M-311 geometry may rank
or organize states but cannot alter SHA-256d, target, serialization, or node
acceptance rules.

## Ten independent chunks

| ID | Chunk | Boolean predicates / invariants | Evidence boundary |
|---|---|---|---|
| C01 | Network identity | `is_bitcoin`, `is_mainnet`, `chain_identity_matches` | RPC chain identity, not URL text |
| C02 | Chainstack template | `template_received`, `template_fresh`, `segwit_rule_active`, `template_fields_complete` | Parsed GBT response |
| C03 | Header serialization | `header_is_80_bytes`, `field_endianness_correct`, `header_matches_template` | Exact 80-byte serialization |
| C04 | SHA-256d / target | `sha256d_concrete`, `target_compact_valid`, `digest_le_target` | Existing Lean SHA-256d/PoW kernel theorem plus candidate-specific evaluation |
| C05 | Stratum job | `stratum_connected`, `job_received`, `job_not_stale`, `asic_configured` | Protocol handshake and job messages |
| C06 | Share validation | `share_meets_pool_target`, `share_accepted`, `share_rejected` | Pool response; share target is distinct from network target |
| C07 | Block construction | `coinbase_valid`, `tx_merkle_root_valid`, `witness_commitment_valid`, `block_serialized` | Full transaction/block construction |
| C08 | Consensus validation | `header_pow_valid`, `all_transactions_valid`, `block_rules_valid` | Independent Bitcoin node validation |
| C09 | Submission | `block_submitted`, `node_accepted`, `pool_block_accepted` | Explicit submit result / pool block event |
| C10 | Governor and receipt | `governor_tier_valid`, `telemetry_complete`, `lean_receipt_available` | Run ledger; no inferred success |

## Dependency graph

- C01 gates interpretation of C02 and C05.
- C02 supplies network context to C03 and C07.
- C03 feeds C04.
- C05 feeds C06; C06 is not a substitute for C04 or C08.
- C04 and C07 feed C08.
- C08 gates C09.
- C10 observes all chunks but cannot promote an unknown or failed predicate.

## Required distinctions

1. Chainstack GBT and HashSolo Stratum are separate job streams. A template
   from Chainstack is not automatically a Stratum job accepted by HashSolo.
2. Pool share target is generally easier than the network target. An accepted
   share is evidence of contributed work, not a found block.
3. A valid 80-byte header is not a complete block. Coinbase, transactions,
   Merkle root, witness commitment, and consensus checks are required.
4. A null `submitblock` response is commonly the Bitcoin Core no-rejection
   response; preserve the raw result and corroborate chain inclusion rather
   than treating every transport success as confirmed reward.
5. A Lean theorem proves the stated mathematical property. It does not prove
   the external pool accepted a share or a node accepted a block.

## M-311 mapping

Boolean atom encoding precedes the geometry:
Boolean state -> PHG -> Gr(2,4) -> IHO -> SEB -> Newton Rotor.
Population fitness may use validated operational signals, but unknown values
must not earn a positive score. Consensus predicates remain hard constraints.
The 0.8935 / 1787:2000 architecture-alignment condition is not a Bitcoin
consensus predicate and must never replace any C01-C09 check.

## Status convention

- VERIFIED: independently reproduced by the named test, node, pool, or Lean
  kernel check and tied to an exact commit/run.
- IMPLEMENTED: code exists but the external or formal verification has not
  completed.
- USER_CONFIGURED: configured by the operator but not independently tested.
- UNKNOWN: evidence unavailable.
- FAILED: a check ran and returned a failure.

Never label a chunk VERIFIED solely because its code was committed.
