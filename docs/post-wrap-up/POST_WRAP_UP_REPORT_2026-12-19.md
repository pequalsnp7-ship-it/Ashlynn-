# Ashlynn NSIS / M-311 — Post-wrap-up evidence and handoff
**Prepared:** 2026-12-19  
**Purpose:** Preserve the project-designated final baseline and attach independently retrievable verification evidence. This is an archival/handoff addendum only. It does not reopen proof development, modify theorem statements, or rewrite the existing certificate or proof ledger.

## Fixed project baseline
- **Project-designated baseline:** Run #578.
- **Associated commit recorded in the project handoff:** `bfea2f54cbd2f817dca0c400e17e7053ba44fb4a`.
- GitHub confirms that this commit exists in `pequalsnp7-ship-it/Ashlynn-`. Its commit message is “Register repair branch for Run 43 proof verification.” The Actions API lookup in this archival pass did not identify a workflow-run record numbered 578, so this document preserves #578 as the owner-designated baseline and does not falsely label it as a newly replayed Actions run.
- Run #43 is not used as the baseline in this handoff.

## Attached supplementary kernel attestation
A separate, directly inspectable Lean CI attestation is archived at `verification/attestations/run-673/`.

- GitHub Actions run ID: `50518408595`; workflow run number: `673`.
- Commit: `e630c724b81bf5460f8a2553a6110eb1138cfd10`.
- Branch: `ci/elan-kernel-attestation`.
- Toolchain: `leanprover/lean4:v4.19.0`.
- Job: “Lean 4 elaboration and kernel checking” — success.
- All listed steps succeeded, including Mathlib dependency resolution, cache retrieval, imported M-311 module build/kernel checks, timestamped record creation, and artifact upload.
- Original GitHub artifact ID: `17321344387`; ZIP SHA-256: `a4772c598902c21993d0010a82153bf8d1a702dd68a3441572ae4bd4d548af16`.
- The artifact's own record and source hash manifest are copied verbatim into this archive.

## Scope boundary
Run #673 attests only to the exact Lean source files and checks included by that workflow at commit `e630c724...`. It is a supplementary, reproducible source/toolchain attestation; it is not represented as the complete project certificate or as a proof of P=NP. The project-designated Run #578 baseline and the previously issued sealed certificate are preserved as separate records. No proof status is changed by this addendum.

## Handoff contents
1. `POST_WRAP_UP_REPORT_2026-12-19.md` — this index and provenance record.
2. `verification/attestations/run-673/kernel-verification.txt` — original CI verification record.
3. `verification/attestations/run-673/source-sha256.txt` — original source hash manifest.
4. `verification/attestations/run-673/artifact-integrity.txt` — ZIP digest and artifact metadata.

## Preservation instructions
- Keep the Run #578 baseline and its certificate immutable.
- Keep supplementary attestations additive and individually scoped to their exact commit/toolchain.
- Do not substitute a successful module build for a broader theorem claim.
- Retain the original GitHub artifact until the local/repository archive is independently backed up.
