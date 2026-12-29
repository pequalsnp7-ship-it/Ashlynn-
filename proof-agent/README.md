# Ashlynn NSIS Proof Agent
Python stdlib backend and React dashboard. Python 3.10+.
Run: python app.py ; open http://localhost:8787
CNF JSON: {"variables":3,"clauses":[[1,2],[-1,3],[-2,-3]]}. Signed integer literals, 1-based.
Endpoints GET /api/status,/api/tasks,/api/logs,/api/proofs,/api/health,/api/autonomous/status; POST /api/start,/api/stop,/api/resume,/api/checkpoint,/api/autonomous/start,/api/autonomous/stop.
SAT witnesses are independently checked. A bounded population run that finds no witness returns UNKNOWN; it does not infer UNSAT or fall back to exhaustive enumeration. Heuristic population is not a formal polynomial-time guarantee. Dashboard loads React/Babel from CDN.

## Lean 4 proof dashboard

From the repository root, run:

```bash
python3 proof-agent/app.py
```

Then open `http://127.0.0.1:8787` on the same device.

Use **Start** to launch the Lean verification campaign, **Stop** to pause it, and the plus/minus buttons to change the worker-lane count from 1 to 100. The worker lanes process the registered Lean 4 targets. Lake builds are serialized against the shared project build directory so concurrent workers do not corrupt the same build state.

The dashboard reports each target as queued, working, verified by Lean 4, or needing attention. It also lists the outstanding mathematical milestones in plain English. A checked module is not the same thing as a completed P=NP proof: the polynomial progress bound, complete efficient reachability, and polynomial UNSAT decision remain separate theorem-level goals.

The worker service uses the repository's Lean toolchain (see `lean-toolchain`) and requires Python 3.10+ plus Lean/Lake installed.


## Project authorship and credit

**Ashlynn NSIS / M-311 — Dylan Lawrence and Ailene Holmes.** Please retain this attribution in references to the project and its proof workbench. See the repository's [AUTHORS.md](../AUTHORS.md) and [CITATION.cff](../CITATION.cff). Existing third-party software and dependencies retain their own notices and licenses.


## Merkle-rooted autonomous campaign engine

The branch `feat/m311-merkle-autonomy-20261229` adds `merkle_autonomy.py`
and `autonomous_campaign.py`. The dashboard's **Run campaign** action now
dispatches the Lean targets, source-level scan, SAT proof obligations, and
Bitcoin proof obligations through a 100-lane scheduler. Lake builds are
serialized because they share the same build directory; non-build work can run
concurrently.

The engine records work events and result artifacts in a SHA3-256 Merkle ledger
(`proof-agent/m311-campaign-ledger.json`). Its Boolean population uses
selection, recombination, mutation, dithering, and diversity retention. The
deep-node pruner only removes exact duplicate partial states or a partial
assignment that explicitly falsifies a CNF clause; low fitness is never a
pruning certificate.

The advertised 77-trillion figure is a logical-capacity label, not 77 trillion
running processes. The 100 lanes are real schedulable workers, subject to the
host's CPU and memory. A found SAT assignment is independently checked.
Failure to find one within the configured generation budget is **UNKNOWN**,
never UNSAT; no exhaustive fallback is used by this engine.

The current campaign is an orchestration and verification engine, not a
completed polynomial-time SAT proof or complete Bitcoin consensus proof.
Polynomial worst-case complexity, efficient universal reachability, a
polynomial UNSAT certificate, SHA-256d/header/target correctness, and the full
Bitcoin block-validation bridge remain explicit open obligations. The Lean
workflow now runs a source scan even if compilation fails and runs an explicit
exported-theorem `#print axioms` audit when the Lean build succeeds.


### Run46 certified eigenspace participation

The SAT population now uses the recovered Run46/Run52 M-311 geometry path,
not an externally supplied scalar profile. Each member carries its explicit
Boolean assignment frames and a source-preserving Plücker factor chart. The
canonical additive-IHO operator uses exact integer weights: shared-variable
incidence plus shared-clause incidence, multiplied by one plus the absolute
integer bivector inner product; its diagonal is the exact weighted degree.

Jacobi computes only a proposed top eigenvector. The certificate checker
converts its binary64 coordinates to exact dyadic rationals, checks the
Rayleigh residual exactly, bounds the top eigenvalue with exact rational LDL
tests, and derives a conservative top-eigenspace angle/alignment lower bound
and spectral-separation lower bound. Candidate assignment/polarity signs are
projected onto that certified eigenspace. Failed/repeated/uncertified cases
fail closed and receive no positive spectral advantage.

Population survival is Pareto-based over clause violations (minimize), exact
IHO coupling energy (minimize), certified eigenspace alignment (maximize),
and spectral separation (maximize). Within each nondominated front the
alignment and separation bounds lead the rank key. The independent original
CNF verifier remains the only SAT acceptance gate. The Lean module
`M311_Spectral_Population_Ranking.lean` formalizes the Pareto/rank-key
contract; it does not yet prove the Python eigenspace-certificate checker
sound or refine Python execution into Lean.

Dense exact eigenspace certification is currently capped at 32 literal-factor
nodes to bound cost. Above that cap, the Boolean/IHO population still runs,
but spectral ranking is explicitly marked uncertified/inactive. This is an
engineering cap, not a polynomial-time theorem.


## Bitcoin mainnet RPC adapter (Ashlynn1)

The optional controller adapter in `bitcoin_mainnet_rpc.py` talks to a Bitcoin
mainnet JSON-RPC provider. Configure the endpoint as the environment variable
`ASHLYNN_BTC_RPC_URL`; never commit the URL or its access token. Run from this
directory with:

```bash
export ASHLYNN_BTC_RPC_URL='https://YOUR_BITCOIN_MAINNET_RPC_ENDPOINT'
python bitcoin_mainnet_rpc.py
python -m unittest test_bitcoin_mainnet_rpc.py
```

The adapter requests a SegWit block template using `getblocktemplate`, emits
credential-free template telemetry, and exposes `submit_block` for a complete
serialized candidate block produced by a separate hash worker. It checks the
candidate's 80-byte header and mainnet compact-target proof of work before
calling `submitblock`. It does not assemble the coinbase/transactions, perform
ASIC hashing, or independently validate every block-consensus rule.

The three-stage phone governor is MONITOR / PREPARE / ACTIVE. Its worker counts
are orchestration limits, not measured hash rate. A phone can supervise the
process; competitive mainnet hashing requires an external ASIC or pool/Stratum
worker. A JSON-RPC template endpoint alone does not provide that hashing
capacity. A Lean SHA-256d/PoW theorem receipt is a formal check of the hash and
target logic, not a proof that a submitted block is accepted by the network.


## Ashlynn1 hybrid Bitcoin supervisor

`bitcoin_hybrid.py` combines two separate mainnet paths without conflating them:

- **Chainstack Bitcoin RPC:** read-only `getblocktemplate` observer for height, previous block, nBits and transaction-count telemetry.
- **HashSolo Stratum V1:** ASIC job/share endpoint at `stratum.goover.dev:3333`. Configure the ASIC directly; this controller does not proxy or rewrite pool jobs.
- **Ashlynn1 governor:** `--tier 1` MONITOR, `--tier 2` PREPARE, or `--tier 3` ACTIVE. These control supervisor polling and whether the ASIC configuration is presented; they do not create hash rate.
- **Honest telemetry:** pool TCP reachability is not authentication; accepted shares are not a found block; only explicit node/pool block acceptance counts as acceptance.

Set secrets locally (never commit them):

```sh
export ASHLYNN_BTC_RPC_URL='https://<your-chainstack-bitcoin-mainnet-endpoint>'
export ASHLYNN_BTC_ADDRESS='<your-bitcoin-mainnet-payout-address>'
python3 proof-agent/bitcoin_hybrid.py --tier 2 --once
python3 proof-agent/bitcoin_hybrid.py --print-asic-config
```

Enter the printed Stratum URL, worker username and password into the ASIC's own configuration page. The worker username is `<ASHLYNN_BTC_ADDRESS>.Ashlynn1`. Keep the Chainstack token out of command history where possible; use a local environment manager or secret store.

**Important separation:** Chainstack GBT work is not automatically the same work issued by HashSolo. In this hybrid mode Chainstack independently observes the network while HashSolo supplies ASIC work. A future true self-hosted Stratum bridge would need its own job construction, coinbase/Merkle/witness handling, share-difficulty accounting, stale-job handling and block submission integration. Do not claim that bridge exists until implemented and tested.


## Chunked Boolean encoding of the hybrid Bitcoin problem space

See [ASHLYNN1_PROBLEM_SPACE.md](ASHLYNN1_PROBLEM_SPACE.md) for the ten chunk
contracts and [bitcoin_problem_chunks.py](bitcoin_problem_chunks.py) for the
tri-state Boolean encoder. Each proposition uses `known` and `value` bits:
unknown, false, and true remain distinct. Pool share acceptance is explicitly
not a block-acceptance predicate. Run offline tests with:

```sh
cd proof-agent
python3 -m unittest test_bitcoin_problem_chunks.py
```

These files implement the encoding and tests; they do not establish that live
network observations, ASIC shares, full-block construction, node acceptance,
or candidate-specific Lean receipts have passed. Map each chunk's evidence to
a real run ID before marking it VERIFIED.


## Ashlynn1 Solo three-stage governor

The Solo Bitcoin RPC path now reads its governor profile directly from
`solo_governor.py`; Ocean Pool mode remains a separate mode and is not
controlled by this Solo policy module.

| Tier | State | Lanes | Logical agents | Template poll | Solo behavior |
|---|---|---:|---:|---:|---|
| 1 | MONITOR | 1 | 50 | 30 s | Read-only monitoring; no hashing or submission |
| 2 | PREPARE | 25 | 250 | 10 s | Validate/stage work; no hashing or submission |
| 3 | ACTIVE | 100 | 500 | 2 s | Hashing and submission gates may open only with live evidence |

The ACTIVE hashing gate requires Bitcoin mainnet identity, a fresh template,
and a connected external hash worker. The guarded block-submission entry point
additionally requires a full block, candidate-specific valid PoW, and
independent node consensus validation. Unknown evidence fails closed. The
policy module does not create an ASIC connection or claim a miner is running.

Run the offline suite from this directory:

```sh
python -m unittest -v
```


## Full-precision Bitcoin broadcast records

`bitcoin_broadcast.py` provides lossless broadcast records. It emits the
complete 160-character 80-byte header, full 64-character SHA-256d display hash,
full 256-bit target, exact nonce and field encodings, complete block bytes,
full transaction IDs, the complete payout address, and satoshi/BTC values to
eight decimal places. It does not abbreviate large numbers or hashes.

`BitcoinMainnetRPC.submit_block_report(...)` submits a complete serialized
block, preserves the raw `submitblock` response, then queries
`getblockheader` for active-chain confirmation. A null `submitblock`
response alone is not labeled confirmed. Header-only input is explicitly
labeled `HEADER_ONLY_NOT_A_BLOCK` and cannot be submitted by the report path.

Offline regression tests:

```sh
python -m unittest -v test_bitcoin_broadcast.py test_bitcoin_mainnet_rpc.py
```

Full-precision formatting is implemented; live ASIC hashing, live block
submission, and active-chain confirmation still require a connected mainnet
node, external hash worker, and a real candidate block.


## Ashlynn1 mainnet mode boundary

The phone API now exposes an exclusive mode selector:
- `GET /api/bitcoin/status`
- `POST /api/bitcoin/mode` with `{"mode":"OCEAN_POOL"}` or `{"mode":"SOLO"}`
- `POST /api/bitcoin/preflight` with the selected mode
- `POST /api/bitcoin/stop`
- `POST /api/bitcoin/start` runs preflight and returns HTTP 409 until a real
  external worker bridge is connected. It does not falsely report mining.

Ocean Pool configuration is read from `ASHLYNN_OCEAN_STRATUM_URL` and
`ASHLYNN_BTC_ADDRESS`. The preflight reports TCP reachability separately
from Stratum authentication and accepted shares. Solo requires
`ASHLYNN_BTC_RPC_URL` and the payout address; the RPC endpoint alone is not
a hash worker. No credentials are stored in source control.

The M-311 model remains hardware-independent. BM1370 device constraints,
frequency and voltage are not inputs to the M-311 mathematical state model.
This controller does not alter ASIC frequency or voltage. Mainnet mining remains
blocked until the corresponding ASIC/job bridge reports real connection and
work telemetry. Ocean Pool and Solo are never active simultaneously.
