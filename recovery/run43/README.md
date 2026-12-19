# Run-43 Recovery Handoff

This branch preserves the Run-43 recovery audit and source-integrity manifest.

## Canonical local recovery artifacts
- Full Run-43 source archive: `Ashlynn_NSIS_M311_Run43_Full_Source_Recovery.zip`
  - SHA-256: `d341bb59cb96d8b30d1e20e9da01f0e5332487d782d6ecfabae47a95a044937d`
  - Size: 539,003 bytes
- Isolated Lean 4.7.0 replay project: `Run43_Lean47_Kernel_Replay.zip`
  - SHA-256: `f3298bdd1fae26cfc09ab399de1a12cb87d4d580146b0e2d49e1e3e0227bb031`
  - Size: 18,350 bytes

The two archives are preserved in the ChatGPT Library under `/Ashlynn NSIS M-311/Run43/`. They are not yet committed as Git objects in this branch. The SHA manifest here covers the seven named files in the full Run-43 source project; it is not a manifest for the isolated replay archive.

## Replay requirements
The isolated replay project pins Lean 4.7.0 and Mathlib 4.7.0. Once its directory is committed into this repository and the workflow is installed at the repository's `.github/workflows/` root, GitHub Actions should run:
1. `lake update`
2. `lake exe cache get`
3. `lake build`
4. `lake env lean --trust=0 src/Run43KernelAudit.lean`

No kernel success is claimed until the remote workflow completes successfully and its logs are inspected. The current branch status is source recovery/audit only; no P=NP or universal polynomial SAT/UNSAT conclusion is certified by this handoff.
