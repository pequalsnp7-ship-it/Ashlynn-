# NotebookLM ↔ Gemini ↔ Ashlynn NSIS Bridge

**Project:** Ashlynn NSIS / M-311  
**Authors:** Dylan Lawrence and Ailene Holmes  
**Status:** Transfer protocol committed; live NotebookLM/Gemini synchronization is not yet connected.

## Purpose

Create a traceable path for recovering prior M-311 proof work from NotebookLM and Gemini into this repository, then reconciling it against the canonical Lean source and kernel results. This bridge is an evidence-preserving intake workflow, not a claim that the mathematical results have already been verified.

## Current connection limits

- The repository is the canonical versioned project record.
- NotebookLM is the source notebook for source documents and notebook-grounded synthesis.
- Gemini is the transfer/review layer for NotebookLM material and shared conversations.
- No direct NotebookLM connector or authenticated NotebookLM API session is currently available in this workspace.
- Google Drive access is currently unavailable to this ChatGPT connection (administrator-disabled).
- A shared notebook URL or exported source files are required before notebook contents can be imported. A public/share link may still require the owner to grant access.

## Transfer workflow

1. **Identify the source notebook.** Record its exact title, owner/author attribution, share URL, and date of last update. Do not treat a Gemini summary as the original proof artifact.
2. **Export or expose source material.** From NotebookLM, use its available sharing/export controls to provide source documents and the relevant notebook responses. Prefer original Lean files, logs, commit hashes, PR links, and kernel output over narrative summaries.
3. **Preserve provenance.** For each imported item, record its original filename/title, source notebook, source URL (if shareable), capture date, author, and SHA-256 digest where a file is available.
4. **Separate evidence classes.** Label each item as one of:
   - SOURCE: original Lean/code/document/log;
   - CLAIM: a statement made in a notebook or conversation;
   - REPRODUCTION: a rerun with exact command, toolchain, commit, and output;
   - KERNEL_VERIFIED: a Lean kernel-checked artifact with reproducible build evidence.
5. **Reconcile, do not overwrite.** Compare imported claims with the current repository files and commit history. Preserve conflicting versions as separate artifacts; never silently replace a proof or change an established result.
6. **Run independent checks.** For any claimed polynomial SAT/UNSAT result, verify the actual Lean theorem dependencies, absence of sorry/unapproved axioms/native_decide shortcuts, SAT and UNSAT soundness/completeness, deterministic termination, and a polynomial bit-complexity bound derived from the implemented transition relation—not merely assumed as a hypothesis.
7. **Publish an intake report.** Record accepted, conflicting, incomplete, and unverified items. A notebook statement alone is not a kernel certificate.

## Required intake record

| Field | Value |
|---|---|
| Artifact ID | Stable local identifier |
| Original title / filename | Exact source name |
| Source | NotebookLM / Gemini / GitHub / other |
| Source notebook URL | Exact URL, if available |
| Original author | As attributed by source |
| Capture date | ISO 8601 |
| Repository path | Destination path |
| SHA-256 | Digest of imported bytes, if available |
| Evidence class | SOURCE / CLAIM / REPRODUCTION / KERNEL_VERIFIED |
| Related commit / PR | Exact identifier, if present |
| Verification status | NOT REVIEWED / IN REVIEW / VERIFIED / BLOCKED |
| Notes | Discrepancies and dependencies |

## Gemini handoff prompt

Paste this into the Gemini conversation that has access to the NotebookLM notebook:

> Work only from the connected NotebookLM notebook and its cited source documents. Recover the existing Ashlynn NSIS / M-311 polynomial-time SAT/UNSAT proof work; do not restart the project or invent missing steps. Return an inventory of every relevant original Lean file, source document, notebook passage, conversation, GitHub commit/PR, build command, and kernel output. For each claim, quote the exact theorem or declaration name and identify the source that supports it. Distinguish original source artifacts from summaries and conjectures. Explicitly identify assumptions, axioms, sorry, native_decide, unproved hypotheses, and any complexity bound that is assumed rather than derived. Preserve the project's attribution to Dylan Lawrence and Ailene Holmes. Do not state P = NP or polynomial-time SAT/UNSAT as established unless the complete formal proof and reproducible kernel/build evidence support that conclusion. Return the results as a structured artifact inventory with source citations and unresolved gaps.

## Acceptance criteria for a proof certificate

A certificate is not accepted merely because a notebook says a proof was completed. It must point to the exact repository commit and Lean toolchain, build from a clean checkout, expose the theorem dependency chain, and include reproducible kernel output. The polynomial bound must be proved from the concrete M-311 population-update rules and input-size parameters. SAT and UNSAT correctness and completeness must both be established for the same decision procedure.

## Progress ledger

- [x] Confirmed canonical repository and author attribution from its README.
- [x] Added this bridge protocol to the repository.
- [ ] Obtain the exact NotebookLM notebook share URL or exported source bundle.
- [ ] Inventory NotebookLM sources and Gemini conversation evidence.
- [ ] Import source artifacts with provenance and hashes.
- [ ] Reconcile artifacts against the canonical repository and current Lean toolchain.
- [ ] Produce a step-by-step proof-closure report with verified and unresolved obligations clearly separated.
