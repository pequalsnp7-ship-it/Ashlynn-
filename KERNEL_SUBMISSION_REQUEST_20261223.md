# M-311 kernel submission — 2026-12-23

This commit intentionally triggers `.github/workflows/lean4-kernel.yml` on `m311-792-sat-benchmark-repair`.

Requested verification:
- Python regression and benchmark tests configured by the workflow.
- Bitcoin SHA-256d and compact-target known-answer tests.
- Lean 4.19.0 toolchain build of the imported `M311` aggregate.
- `lake env lean M311.lean` kernel elaboration.

This is a verification-only submission. It does not alter theorem statements or claim that modules outside the aggregate were kernel-checked. Record the exact commit and CI result before changing any proof status.
