# Ashlynn NSIS Proof Agent
Python stdlib backend and React dashboard. Python 3.10+.
Run: python app.py ; open http://localhost:8787
CNF JSON: {"variables":3,"clauses":[[1,2],[-1,3],[-2,-3]]}. Signed integer literals, 1-based.
Endpoints GET /api/status,/api/tasks,/api/logs,/api/proofs,/api/health; POST /api/start,/api/stop,/api/resume,/api/checkpoint.
SAT certificates are independently checked. UNSAT is emitted only after exhaustive 2^n assignment coverage (complete, exponential). Stop/incomplete => UNKNOWN. Heuristic population is gradient-free but not a formal polynomial-time guarantee. Dashboard loads React/Babel from CDN.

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


## Encrypted execution receipts and host provenance

Receipts are **off by default**. To enable receipt creation when the proof-agent
server starts, set `ASHLYNN_EXECUTION_RECEIPT_ENABLED=1`. Configure the AES-256-GCM
key and SMTP credentials as environment secrets; never commit them:

- `ASHLYNN_RECEIPT_KEY_B64`: Base64 encoding of exactly 32 random bytes
- `ASHLYNN_SMTP_HOST`, `ASHLYNN_SMTP_USER`, `ASHLYNN_SMTP_PASSWORD`,
  `ASHLYNN_SMTP_FROM` (and optional `ASHLYNN_SMTP_PORT`)
- `ASHLYNN_RECEIPT_TO`: optional override; default is `peualsnp@gmail.com`

Host provenance is separately **off by default**. Set
`ASHLYNN_PROVENANCE_ENABLED=1` to include the local MAC address (when available)
and local/private IP in the encrypted receipt. This does not scan interfaces or
collect other devices' MAC addresses. MAC values are not reliable proof of identity.

Public IP and approximate city/region/country geolocation require a second,
independent opt-in: `ASHLYNN_PUBLIC_IP_GEO_ENABLED=1`. This makes an HTTPS request
to the configured `ASHLYNN_IP_GEO_ENDPOINT` (default: `https://ipinfo.io/json`);
the provider receives the machine's public source IP. IP-derived location is
approximate, not GPS or a precise street address. No GPS or covert tracking is used.

OpenTimestamps stamps the encrypted file, not plaintext receipt contents. The
initial `.ots` file may be pending; later run
`python execution_receipt.py upgrade path/to/file.ashlynn.enc.ots`.
The recipient needs the encryption key, shared separately, to decrypt the payload.
