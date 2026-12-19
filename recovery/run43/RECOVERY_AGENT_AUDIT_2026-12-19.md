# Run-43 / Run-41 Recovery Audit — 2026-12-19

## Workstream A — Source identity and preservation
- Recovered project: `Ashlynn_NSIS_M311_Run43_Frequency_IHO_SEB_Plucker_Integration`.
- Toolchain pin: `leanprover/lean4:v4.7.0`.
- All seven entries in `RUN43_SOURCE_SHA256SUMS.txt` verified successfully.
- Source files retained unchanged. No detached transition wrapper was added.

## Workstream B — Logical dependency and theorem-root audit
- 26 Lean source files present under `src/`.
- All project-local imports resolve within the source tree.
- Required Run-41 declarations confirmed: `CombinedMember`, `combinedStep`, `combinedStep_geometry_plucker_valid`.
- Integrated declarations confirmed: `integratedMemberStep`, `integratedStep_geometry_plucker_valid`, `ihoOperatorOfMember`.
- `integratedMemberStep` calls the actual `combinedStep`; its Plücker theorem delegates to `combinedStep_geometry_plucker_valid`.
- Frequency contract: `IHOFrequency` with explicit rational `omega`, `step`, positivity proofs, and calibration equation `step * omega = calibratedStepOmega`. No unsupported scalar-frequency derivation from graph eigenvalues is asserted.
- `KernelAudit.lean` contains 64 `#print axioms` roots.
- Comment-stripped scan of all 26 Lean files found no active `sorry`, `admit`, `axiom`, or `unsafe` tokens.

## Workstream C — Executable regression and environment
- SHA-256 manifest: PASS (all seven entries).
- Python byte-compilation: PASS.
- Python regression suite: **72 passed**.
- Lean, Lake, and Elan executables are absent from the local runtime. No local Lean elaboration, `lake build`, or kernel axiom replay is claimed.

## Evidence boundary
- Recovered source integration is preserved and source-audited.
- Isolated Lean 4.7.0 replay project exists as a separate archive, with a dedicated `Run43KernelAudit.lean` and GitHub Actions workflow. It has not yet been run by GitHub Actions.
- This audit does not establish the full Newton-Rotor / Information-Lagrangian derivation of the Channel-37 coordinate, graph-eigenvalue-to-scalar-frequency causality, universal SAT reachability, polynomial UNSAT, or P=NP.
- User-reported SAT↔M-311 codec and population/SEB reachability results remain **USER-REPORTED SOLVED / AUTHORITATIVE SOURCE NOT RETRIEVED / CANONICAL REPLAY PENDING**.

## GitHub handoff
- Recovery branch: `m311-run43-source-restore-20261219`.
- This audit is being committed to the branch as a status record. The complete source archive and isolated replay project are still separate recovery artifacts; their contents must be committed before remote replay can execute.
