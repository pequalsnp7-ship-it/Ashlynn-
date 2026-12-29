# Run 43 source recovery and isolated replay

The exact Run 43 integration and its required source dependencies are preserved
under `lean47/`. This is deliberately an isolated Lean 4.7.0 / Mathlib 4.7.0
project. It is not imported into the active Lean 4.19.0 aggregate by changing
toolchains or rewriting definitions.

## Preserved composition

- Run 41 Boolean crossover, forced-coordinate projection, mutation and frame re-encoding.
- Dynamic integer Plücker charts, reversible guarded shear and source-factor preservation.
- Additive IHO incidence operator over the live Run 41 geometric member.
- Rational IHO Cayley calibration and exact stable/unstable multiplier identities.
- Channel 37 SEB hysteresis latch, including 588.8 engage / 588.75 release.
- The integrated member transition and its forced-bit, Plücker-validity, operator-symmetry and channel-coordinate theorems.
- The finite DIMACS/verifier definitions required by the original geometry contract.

The isolated replay archive omitted four transitive verifier/codec dependencies.
Those exact files were recovered from the full source archive and added unchanged:
`Ashlynn_NSIS_M311_Candidate_Codec_Contract.lean`,
`Ashlynn_NSIS_Finite_Assignment_Bridge.lean`,
`Ashlynn_NSIS_DIMACS_Boundary.lean`, and
`Ashlynn_NSIS_Verifier_Boundary.lean`.

## Replay

The repository workflow `.github/workflows/run43-lean47.yml` builds this
project, runs the independent source scan even after a Lean failure, and runs
the ten theorem-root `#print axioms` audit only when elaboration succeeds.
The workflow is scoped to this isolated project.

## Evidence boundary

A successful replay establishes only that these recovered Lean declarations
elaborate and their listed theorem roots pass the kernel/axiom inspection.
It does not derive the Channel 37 coordinate from a full Newton Rotor /
Information-Lagrangian recurrence: the coordinate remains an explicit input
to `integratedMemberStep`. It does not establish universal SAT reachability,
polynomial-time SAT/UNSAT, polynomial bit complexity, or P=NP.

The complete 539,003-byte original source archive and the 18,350-byte original
replay archive remain preserved in the ChatGPT Library at
`/Ashlynn NSIS M-311/Run43/`. Their recorded SHA-256 values were independently
verified before this repository integration:
- Full source archive: `d341bb59cb96d8b30d1e20e9da01f0e5332487d782d6ecfabae47a95a044937d`
- Replay archive: `f3298bdd1fae26cfc09ab399de1a12cb87d4d580146b0e2d49e1e3e0227bb031`
