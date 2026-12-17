# M-311 Benchmark Readiness Gate

**Current status: benchmark harness ready for CI; full M-311 execution adapter not yet qualified.**

## Current runtime status

An executable reference for the current Lean Boolean coupled-population core now exists at `proof-agent/m311_runtime.py`. It mirrors the exact integer Information-Lagrangian, current-population spectral participation, stable move ranking, and strict one-bit descent. Its Python conformance tests pass. It is **not** yet the complete M-311 benchmark arm: IHO/SEB and Pluecker are only static admissibility checks, while dynamic Channel 37 evolution, PHG/Grassmannian evolution, Newton Rotor, and causal IHO/Pluecker-to-Boolean coupling remain unimplemented in the runtime. The known local-trap example also shows that the current one-bit controller is not globally reachable.

## What is already in place

- A reproducible command-adapter runner for DIMACS SAT instances.
- Independent SAT-witness checking against the original clauses.
- Conservative UNSAT labeling unless a separate proof checker accepts a proof certificate.
- A benchmark protocol, manifest template, unit tests, and GitHub Actions checks.
- The harness CI run completed successfully: workflow run 49934399163.

## Why the existing dashboard worker is not yet the M-311 benchmark arm

The current proof-agent/app.py implementation is an earlier population-based prototype. Its run loop ranks Boolean assignments by satisfied-clause count, retains elites, applies crossover and bit flips, and then invokes exact exhaustive enumeration after its generation limit. The source itself describes the exhaustive fallback as worst-case 2^n.

That implementation does not, in its current code path, execute the complete declared M-311 pipeline: PHG/Grassmannian and Plücker state, IHO frequency evolution, SEB and Information-Lagrangian coupling, spectral participation in candidate ranking, Newton Rotor, and Channel 37 transition/hysteresis. It also has no standalone DIMACS CLI/output contract for the benchmark runner.

Therefore:

- Do not report its measurements as measurements of the full M-311 architecture.
- Do not count the exhaustive fallback as a polynomial-time M-311 solution.
- Do not use its output as evidence for an energy-reduction claim about the complete architecture.

## Required adapter milestone

Before adding an M-311 arm to the comparison:

1. Identify or implement the executable M-311 state transition that corresponds to the checked Lean definitions.
2. Make the Boolean population, frequency/IHO state, Plücker coordinates, SEB state, Information-Lagrangian, and spectral ranking explicit in the runtime state.
3. Demonstrate that the claimed M-311 components causally participate in the candidate-generation/update path; merely carrying metadata is insufficient.
4. Preserve the independent Boolean verifier as a separate final gate.
5. Expose a deterministic command-line interface that accepts a DIMACS instance and emits a standard status plus a complete SAT witness, or an independently checkable UNSAT certificate.
6. Keep any exhaustive reference solver separate and visibly labeled as exponential. It must not silently rescue or be counted as the M-311 algorithm.
7. Add small-instance conformance tests linking Python transitions and Lean specifications, then benchmark only the qualified build.

## Decision rule

The first experiment may compare Kissat and CaDiCaL to validate the measurement setup. It may not make an M-311 performance claim until the M-311 runtime adapter passes this readiness gate. A complete benchmark report must distinguish harness validation, runtime conformance, measured performance, and external replication as separate statuses.
