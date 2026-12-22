# Ashlynn NSIS / M-311 — Bitcoin proof history
## 2026-12-21 UTC audit

This record preserves the exact state of the five-stage Bitcoin proof effort. It distinguishes authored Lean source, CI execution, kernel verification, and unproved obligations.

## Scope: five proof stages

| Stage | Required result | Current artifact/evidence | Status |
|---|---|---|---|
| 1. Compact target | Exact Bitcoin compact `nBits` decoding, negative/overflow/zero rejection, expansion, and network `powLimit` check | `M311_Bitcoin_Compact_Target.lean`; mainnet difficulty-one arithmetic plus uint32, zero, sign, overflow, and above-powLimit rejection theorems authored; initial version compiled in 100-lane run | **Initial module kernel-checked; expanded edge-case version pending next run** |
| 2. SHA-256 | Exact SHA-256 compression, message schedule, padding, and digest semantics in Lean | No complete Lean implementation in this branch | **Open** |
| 3. SHA-256d/genesis | Double-hash the exact 80-byte genesis header and match the published digest with Bitcoin byte order | Existing block certificate serializes an 80-byte header, but current frequency/Boolean modules abstract the hash; no Lean SHA-256d proof | **Open** |
| 4. M-311 coupling | Feed the independently computed digest and exact target comparison into the actual M-311 state transition | Current engine module has a controller-admissibility theorem and a consensus-hit structure; it does not yet prove the actual transition produces a valid hit | **Open** |
| 5. Reachability/termination | Prove a valid consensus hit is reachable from specified initial states and establish a sound termination bound, without assuming the conclusion | Existing `ReachedConsensusHit` requires reachability as a field; no unconditional reachability theorem is present | **Open** |

## Repository actions

- Repository: `pequalsnp7-ship-it/Ashlynn-`
- Working branch: `btc-sha256d-kernel-repair-20261221`
- No changes were made to repository visibility or access settings.
- No changes were made to `main`.

### Commit 1 — compact-target source

- Commit: `7bdce12fc8469c5db974c87240cf567d6debeadf`
- Added `M311_Bitcoin_Compact_Target.lean`.
- Registered the module in `lakefile.lean` and aggregate `M311.lean`.
- Added a direct compact-target command to `.github/workflows/lean-kernel.yml`.
- The module encodes the compact size, word, mantissa, sign and overflow checks; exact target expansion; a network `powLimit` predicate; and mainnet difficulty-one arithmetic theorems.

### CI attempt — direct kernel workflow

- Run ID: `50927929147` (workflow run number 4)
- Tested commit: `7bdce12fc8469c5db974c87240cf567d6debeadf`
- Outcome: **failed before theorem compilation**.
- Exact failure: `No lake-manifest.json found. Run lake update to generate manifest`.
- Interpretation: this is a CI setup/configuration failure, not a Lean theorem counterexample and not a kernel rejection of Stage 1.
- Lean installation itself succeeded; project configuration stopped before build and all direct theorem checks were skipped.

### CI repair

- Commit: `13d25b93bae54dfc75ee9cd4c69e91335871ed05`
- Updated `.github/workflows/lean-kernel.yml` to install the pinned Lean 4.19.0 toolchain and run `lake update` before invoking `leanprover/lean-action`.
- This is a workflow repair only. It is not mathematical proof evidence until a subsequent run completes successfully.

### Parallel extended verification

- Run ID: `50927929021` (workflow run number 790)
- Tested commit: `7bdce12fc8469c5db974c87240cf567d6debeadf`
- Last observed state: Lean installation and `lake update` completed; Mathlib cache retrieval was in progress. The final build/kernel result was not available at the time of this record.
- Python multivector regression tests and Bitcoin SHA256d/compact-target known-answer tests completed successfully in this run. These Python tests are supporting regression evidence, not a Lean kernel proof.



### 100-lane verification campaign — successful

- Run ID: `50928264194` (extended workflow run #792)
- Tested commit: `35242cef02f07b3866be1e86dafdc5a32a3edddf`
- Outcome: **success**.
- `LANES_REQUESTED=100`; `TARGETS_CHECKED=14`; `TARGETS_NOT_CHECKED=0`.
- All 14 registered Lean targets reported `KERNEL_CHECKED` with exit code 0, including `M311_Bitcoin_Compact_Target`, `M311_Bitcoin_Block_Certificate`, `M311_Bitcoin_Boolean_Encoding`, `M311_Bitcoin_Engine_Reachability`, and aggregate `M311`.
- The campaign's final `lake build` and `lake build M311` completed successfully; `lake env lean M311.lean` also completed successfully in that campaign.
- The campaign still listed six open obligations, including actual SHA-256d integration, a concrete M-311 Bitcoin population transition, a decreasing rank for that transition, complete efficient reachability, polynomial worst-case runtime, and polynomial UNSAT decision.
- This is proof checking of the existing declarations, not proof of those open obligations.

### Direct workflow import-path correction

- Run ID: `50928264228` (direct workflow run #6)
- Tested commit: `35242cef02f07b3866be1e86dafdc5a32a3edddf`
- `lake build` passed, but the following standalone aggregate import failed because the default build had not populated the root module oleans in the Lean search path.
- Exact error: `unknown module prefix 'M311_Egan_Minkowski_Foundation'`.
- This is a workflow target-ordering/configuration issue. The successful 100-lane run independently built `M311` and checked the aggregate successfully.
- Workflow correction prepared: explicitly run `lake build M311` before the standalone aggregate import.

### Compact-target hardening in progress

- Added a uint32 compact-field boundary to the validity predicate.
- Added exact rejection theorems for zero target, negative compact encoding, exponent overflow, values outside uint32, and a target above mainnet powLimit.
- These expanded theorems are authored but are not marked kernel-checked until the next campaign runs.



### Bitcoin digest byte-order formalization — authored

- Commit: `7273d5913cd173df6aa592731a4dbf8fd49ff6d8`
- Added `littleEndianBytesToNat` to `M311_Bitcoin_Block_Certificate.lean`.
- Added a kernel-checkable two-byte example: raw bytes [01, 02] map to integer 513, plus the defining cons equation.
- This formalizes the little-endian interpretation rule at the byte-list boundary. It does not yet connect a SHA-256d output to a 256-bit digest or prove the genesis-header known-answer vector.
- Status: **authored; kernel check pending**.

### Updated verification runs after compact-target hardening

- Direct workflow run `50928977896` (run #9), on the hardened branch: in progress at last poll; manifest generation was still running, with build and direct Lean checks pending.
- Extended 100-lane workflow run `50928977717` (run #795), on the hardened branch: in progress at last poll. Python multivector and Bitcoin SHA256d/compact-target known-answer steps passed; Mathlib dependency resolution was still running, so no Lean lane/kernel result was yet available.
- The previous completed 100-lane campaign `50928264194` checked 14 targets successfully on the earlier source commit. Do not transfer that pass to the newer compact-target and digest-byte-order edits; they require their own kernel run.

## Proof integrity rules

1. No SHA-256 or SHA-256d claim until Lean contains the actual algorithm, not a stub or uninterpreted hash.
2. No Bitcoin proof-of-work claim until byte order, compact-target rules, serialization, and exact integer comparison match consensus.
3. No M-311 reachability claim if the theorem assumes the desired reachability implication or stores it as a field.
4. No termination or polynomial-cost claim from a generic rank contract unless the actual M-311 transition is proved to decrease that rank and the bit-cost bound is instantiated.
5. No `sorry`, placeholder hash, unproved axiom, `native_decide` shortcut, or conditional bridge may be presented as a completed proof.
6. Keep mathematical status separate from CI/infrastructure status.
7. Preserve the owner's previously designated completed M-311 workstreams; this Bitcoin-specific five-stage audit does not reopen them.

## Next action

Run the 100-lane campaign on the hardened compact-target source and corrected aggregate build order. Then proceed to an actual Lean SHA-256 compression and padding implementation, using known-answer vectors as regression checks and the genesis header as the end-to-end SHA-256d target.


### SHA-256 implementation foundation — authored

- Added `M311_Bitcoin_SHA256.lean`, registered it as a Lake library, and imported it into aggregate `M311.lean`.
- Source commit sequence: `58103df` (initial file), `b6418d7` (removed an unfinished theorem placeholder), `02a074f` (Lake registration), `ba76d17` (aggregate import).
- The module defines exact modulo-`2^32` word arithmetic, XOR/AND/complement, rotate-right, logical shift, SHA-256 choice/majority and sigma functions, the 64 round constants, big-endian 32-bit block-word decoding, and the 64-word message-schedule recurrence.
- A small kernel theorem checks that the round-constant list has exactly 64 entries; the initial schedule size theorem is also included.
- **Scope boundary:** compression rounds, standard SHA-256 padding, final digest serialization, SHA-256d, genesis known-answer proof, and the M-311 transition connection are not implemented by this foundation yet.
- Status: **source authored and wired into aggregate; Lean kernel status pending**. No claim of a complete SHA-256 implementation is made.
- The temporary unfinished theorem placeholder was removed before proceeding; the new source contains no `sorry` declaration.


### SHA-256 / SHA-256d implementation and Bitcoin predicate integration — authored

- New module: `M311_Bitcoin_SHA256.lean` (registered in `lakefile.lean`, imported by aggregate `M311.lean`).
- Source commits: `58103df` (initial word/schedule draft), `b6418d7` (cleanup), `02a074f` (Lake registration), `ba76d17` (aggregate import), `2a77c5c` (compression/padding/digest implementation), `5565bc3` and `87cee63` (genesis vector and corrected little-endian integer), `5f73ee3` and `95b40c6` (remove unfinished schedule theorem; module contains no `sorry`/ `admit` declarations).
- Definitions now include: modulo-2^32 words; XOR/AND/complement; rotate and shift; choice, majority and sigma functions; all 64 FIPS round constants; big-endian word decoding; 64-word message schedule; 64 compression rounds and feed-forward; SHA-256 padding and length encoding; block processing; digest serialization; SHA-256d; Bitcoin little-endian digest integer.
- Added the exact 80-byte Bitcoin genesis header, expected raw SHA-256d bytes, and kernel-computation theorem statements for the genesis digest, little-endian integer, and difficulty-one target comparison.
- Independent Python reference check of the supplied genesis header: 80 bytes; raw SHA256d digest begins `6fe28c0a...` and equals the recorded 32-byte vector; little-endian integer is `10628944869218562084050143519444549580389464591454674019345556079`, below mainnet difficulty-one target `26959535291011309493156476344723991336010898738574164086137773096960`. This is a reference cross-check, not a Lean kernel result.
- Boolean integration: `M311_Bitcoin_Boolean_Encoding.lean` now imports the concrete SHA-256 and compact-target modules, defines the SHA256d-based proof-of-work predicate, decodes nBits from the four header bytes in Bitcoin little-endian order, validates mainnet compact target against `mainnetPowLimit`, and proves encode/decode witness-equivalence statements for the concrete predicate.
- Latest integration commits: `afc797b` (concrete SHA256d nonce predicate) and `04af4d4` (compact nBits / mainnet target binding).
- Current source scan: neither `M311_Bitcoin_SHA256.lean` nor `M311_Bitcoin_Boolean_Encoding.lean` contains a `sorry` or `admit` command.
- **Status: authored, not yet Lean-kernel verified.** The `decide` genesis known-answer proofs are claims in source until the Lean kernel checks them. The Python vector check does not replace that check.
- Remaining Bitcoin work: compile and kernel-check these modules; prove block-schedule/state invariants; connect the actual M-311 population transition (not a caller-supplied relation) to header evolution; prove reachability/termination and a resource bound without assuming a target hit.


### Kernel build diagnosis and correction

- Direct Lean workflow `50929346421` completed with **failure** at commit `a4cb632`.
- The failure was isolated to the new two-byte little-endian example in `M311_Bitcoin_Block_Certificate.lean`: `norm_num` left the closed goal `UInt8.toNat 1 + 512 = 513`.
- The same run's initial `lake build` succeeded, but the subsequent aggregate `lake build M311` correctly exposed that proof error. This is a genuine kernel-build failure, not a stale campaign summary.
- Corrected the closed example to use `by decide` in commit `d0c7f2d`. The direct workflow has not yet been rerun on that corrected commit.
- Extended campaign `50929346405` and `50929600510` were cancelled before their Lean 100-lane campaigns began; do not count either as a proof pass or as a source-level failure.
- The SHA-256 module's remaining placeholder theorem was removed in `95b40c6`; current scan found no `sorry` or `admit` commands in the SHA-256 or Boolean integration modules.
- Newest source integration commits include `04af4d4` (mainnet nBits decoding and compact-target validation) and `4425284` (this history entry). Kernel verification remains pending for all changes after the failed `a4cb632` build.


### Boolean integration source correction — 2026-12-21

- Commit `f3d1be2` corrected two accidentally opened module-documentation comment markers in `M311_Bitcoin_Boolean_Encoding.lean`.
- Before correction, the newly inserted concrete SHA256d and mainnet-target declarations were inside a nested block comment rather than active Lean declarations. The source now places those declarations in the namespace body and retains the final explicit-obligations module note.
- This correction is source-level only. It has not yet been kernel-verified.
- Current working branch remains `btc-sha256d-kernel-repair-20261221`; no changes to `main), no merge, and no repository visibility change.


### First aggregate kernel build diagnosis — 2026-12-21

- Direct workflow `50930019801` used Lean 4.19.0 and completed the base `lake build) successfully, but `lake build M311` failed while compiling `M311_Bitcoin_SHA256.lean`.
- Exact compiler diagnostics:
  1. `padded_message_block_aligned` was not discharged by the current `simp; omega` proof.
  2. `genesis_header_length` evaluated false: the source header contained 76 bytes, because the previous-hash field had only 28 zero bytes instead of 32.
  3. The genesis SHA256d and integer `decide` proofs exceeded Lean's default recursion-depth limit.
- Source correction commit: `0c454c4`.
  - Added the four missing zero bytes to the previous-hash field, restoring the 80-byte header layout.
  - Removed the unproved generic padding-alignment lemma rather than weakening it or using an axiom. The empty-message padding theorem remains.
  - Raised recursion depth and disabled heartbeat limits locally for the two concrete genesis computation theorems; they still use kernel `decide`, not `native_decide`.
- The failure was a real source/kernel compile failure, not an infrastructure cancellation. The prior statement that the SHA module had been built was too broad: the earlier successful `lake build` did not build every registered root. The aggregate build specifically found and reported the SHA module errors.
- Status after `0c454c4`: correction authored; no new successful Lean kernel run yet. Genesis digest KAT remains unverified until the updated aggregate build passes.


### Source-backed population-transition audit — 2026-12-22

- Inspected the complete tracked Lean source tree on the working branch at commit `1c3861f7212c0dfc616d2def101653e87ab2965c`.
- `M311_SAT_Population_Bridge.lean` defines a finite reference population of all assignments and filters it with the independent witness verifier. Its own module documentation explicitly says this construction has (2^n) individuals and is not a polynomial-time M-311 harmonic-dynamics solver.
- `M311_SAT_Symbolic_Population.lean` defines an intensional set by the witness-verifier predicate. Its documentation explicitly says deciding nonemptiness is still SAT and this is not an efficient executable solver.
- `M311_Progress_Rank_Contract.lean` proves a generic strict-descent contract but does not instantiate it with an actual population transition.
- `M311_Bitcoin_Engine_Reachability.lean` currently uses an abstract caller-supplied state function in `Reaches`; it does not define the population update. Its own documentation states that the actual M-311 population transition and its header connection remain obligations.
- The complete tracked Lean source tree on this branch contains no source module named `M311_Coupled_Population_Dynamics.lean`, `M311_Coordinated_Resonance_Escape.lean`, or `M311_Unified_State_Commuting_Bridge.lean`. These paths returned 404 on the exact branch; no replacement transition equation was inferred.
- Therefore no artificial Bitcoin population step was added. The next valid integration action is to recover the actual owner-designated M-311 population-update definition and its already-proved transition facts, then connect its state decoding to the exact 80-byte header and independent SHA256d predicate. This Bitcoin branch's missing bridge does not downgrade the owner's separately designated completed M-311 workstreams.
- The genesis header literal was independently counted from the exact branch source after commit `0c454c4`: 80 bytes total; version 4, previous hash 32, merkle root 32, timestamp 4, nBits 4, nonce 4. This is a structural source check, not a SHA256d kernel result.


### Population transition / independent SHA-256d integration — 2026-12-22

- Recovered the source-backed Bitcoin Boolean and population modules from branch `m311-sha256d-kernel-integration-20261220` rather than inventing a new update:
  - `M311_Bitcoin_Boolean_State.lean`, source blob `dcf3b36`, restored on this branch in commit `c6298bf`.
  - `M311_Bitcoin_Scalable_Population.lean`, source blob `55fd46f`, restored on this branch in commit `a6706fa`.
- The recovered transition is exactly:
  `advancePopulation p masks nextFrequency nextIho`.
  For each logical agent it applies the source-defined `applyMask` header update and `advanceController` SEB update. It also preserves the 77-trillion logical address space and the 1–1000 physical-agent bound.
- The source itself explicitly states that per-agent masks, next frequency, and next IHO coordinates are supplied inputs. The closed-loop derivation of those inputs from population/SEB/IHO state remains open. This work does not invent that missing recurrence.
- Added `M311_Bitcoin_Population_SHA256_Bridge.lean` in commit `3064b89`.
  - Converts the 640 Boolean header coordinates into the six exact fixed-width fields in Bitcoin wire order: version, previous hash, merkle root, time, nBits, nonce.
  - Proves the resulting serialization is exactly 80 bytes and records byte-slice correspondence for all six fields.
  - Defines an independent mainnet verifier using the local SHA-256d implementation, Bitcoin little-endian digest integer, and compact-target validity/expansion.
  - Proves that the verifier checks the header produced by the actual population transition, not the pre-transition header, and that a positive result entails the exact mainnet target predicate.
- Registered the restored modules and bridge in `lakefile.lean` (commit `9ac1708`) and aggregate `M311.lean` (commit `2bc44f9`).
- Extended `M311_Bitcoin_Engine_Reachability.lean` in commit `5059a7d`, then removed a vacuous placeholder declaration in cleanup commit `c1271d2`.
  - Adds an explicit `TransitionInputs` structure and deterministic `step` using the recovered `advancePopulation`.
  - Defines an orbit over an explicit input schedule, proves epoch advancement and per-agent mask/header update, and defines independent post-transition mainnet verification.
  - Proves any reported orbit hit carries the exact compact-target and SHA-256d consensus proposition.
  - Does not claim that an orbit must reach a hit, and does not claim the external input schedule is a derived closed-loop M-311 policy.
- Verification for these new modules and the corrected SHA-256 genesis computations is pending on a workflow for the final source commit. Python reference checks remain supporting evidence only.


### Priority-1 closed-loop proof audit and Lean build repair — 2026-12-22

- User designated the unconditional closed-loop M-311 population theorem as priority number one.
- Re-ran the direct verification evidence for run `50931590029` (run #830 predecessor): registered library build passed, but aggregate `lake build M311` failed. This is a real source failure, not a CI setup failure.
- Exact aggregate diagnostics from job `157225041237`:
  1. `M311_Bitcoin_Boolean_State.lean:53`: no synthesized `Decidable (Entry11.EntryAdmissible s)`.
  2. `M311_Bitcoin_Boolean_State.lean:74`: unknown identifier `and_eq_true`, leaving the Boolean correctness theorem unsolved; Lean's error recovery displayed a synthetic `sorry ()` in the goal. The source itself did not contain a literal `sorry` token.
  3. `M311_Bitcoin_SHA256.lean:214,222`: stacked `set_option ... in` syntax was rejected before the genesis computation theorems.
- Corrections committed on the working branch:
  - `714770c6c4bf3ba6ce0c21dd5ac83e3cceeac9c4`: removed the invalid `and_eq_true` simp argument.
  - `bb33f36beffdd15c8ca2973c6d4b92fda03d7abe`: changed the SHA theorem option declarations to command-scoped `set_option` syntax.
  - `1b0c5179ee766110f02daabd590c077214e85743`: made the rational controller decision explicitly classical/noncomputable to resolve the missing Decidable instance. This repairs the proposition-level Boolean specification if Lean accepts the proof, but it is not an executable mining controller; a computable rational comparison implementation remains necessary for executable use.
- New direct Lean workflow automatically triggered for commit `1b0c5179ee766110f02daabd590c077214e85743`: run ID `50932377959` (run #830), job `157227732587). At the time of this entry it was queued; no kernel result is claimed.
- Mathematical boundary confirmed from the source: `advancePopulation` still takes externally supplied per-agent masks, next frequency, and next IHO coordinates. The current SEB relation permits a stationary self-loop, and the generic progress-rank module does not instantiate strict decrease for the population transition. Therefore no unconditional closed-loop reachability or termination theorem can be honestly claimed from the current declarations.
- Next proof actions: obtain the run #830 diagnostics; repair all actual compile errors; replace any noncomputable controller predicate if an executable checker is required; recover or specify the authoritative state-derived M-311 control law without target leakage; then prove its invariants, strict progress, and exact independent SHA256d/compact-target soundness. Do not claim universal PoW reachability or polynomial complexity absent those theorems.
