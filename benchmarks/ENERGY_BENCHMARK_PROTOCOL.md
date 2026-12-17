# M-311 Energy-Efficiency Benchmark Protocol

**Status: protocol and measurement harness; no performance result is claimed.**

## Objective

Measure whether Ashlynn NSIS / M-311 solves the same SAT instances as established solvers with lower energy while preserving correctness. The 99% energy-reduction figure is an aspirational target only.

## Preserve the M-311 architecture

The M-311 arm must retain the declared pipeline: Boolean encoding/decoding, population state and dynamics, PGA/Grassmannian and Plücker structure, PHG/IHO, SEB and Information-Lagrangian, spectral participation/ranking, Newton Rotor, Channel 37 transition/hysteresis, and independent Boolean verification. Record which components are active in the tested build. Do not silently substitute a conventional solver for M-311 candidate generation.

## Comparators and instances

1. Freeze a benchmark manifest before execution: instance ID, source suite, exact file SHA-256, variable count, clause count, and independently established SAT/UNSAT label when available.
2. Include public standard SAT benchmark suites and a held-out set not used during development.
3. Compare pinned versions and documented configurations of Kissat and CaDiCaL. Record binary hashes, build options, versions, and full command lines.
4. Use the same machine, OS, CPU configuration, memory limit, timeout, and files. Rotate solver order across repetitions to reduce thermal/order bias.
5. Include every attempted instance: timeouts, crashes, invalid witnesses, and unsolved cases.

## Correctness

- SAT: parse the returned assignment and independently evaluate every original DIMACS clause. The harness checks standard DIMACS status and v-lines.
- UNSAT: solver text output is not an independent proof. Require a DRAT/LRAT (or equivalent) certificate and a separately pinned proof checker. Until checked, the harness labels the result unsat_solver_report_only.
- Where possible, separately record M-311 candidate-generation, decoding, and verification time. A candidate failing Boolean verification is not a solution.

## Energy and performance

- Primary metric: joules per independently verified solved instance, measured with calibrated external instrumentation or a documented hardware energy counter.
- The harness supports Linux RAPL package counters provisionally. These measure shared package energy, not isolated process energy. Record counter zone, resolution, wrap handling, and limitations; do not compare RAPL readings across different CPU models as directly equivalent.
- Record wall time, process CPU time, peak memory, solved count, verification outcome, and timeout count. The current Python runner records wall/child CPU time and RAPL where available, but does **not** automatically capture peak RSS; collect it separately (for example with `/usr/bin/time -v` or a cgroup memory peak counter) and preserve the raw measurement. Do not report peak memory as measured by the runner.
- Run at least five repetitions per instance/configuration after warm-up; report median, spread, and confidence intervals. Preserve raw rows.
- Report energy and solved-instance coverage together. Never compare a solver that solves fewer instances as though output were equivalent.

## Required artifacts

- Frozen benchmark manifest with SHA-256 hashes.
- Exact solver revisions/binary hashes and command lines.
- Hardware, firmware, OS, compiler, power instrumentation, and environment record.
- Raw CSV/JSONL data, analysis script, and plots.
- Independently checked SAT witnesses and UNSAT proof certificates.
- Lean kernel-checked artifacts with theorem scope stated precisely.
- Independent replication by a separate operator on separate hardware.

## Initial execution

The accompanying Python runner is a measurement harness, not an M-311 solver. It runs configured commands, verifies SAT witnesses against DIMACS, and refuses to call UNSAT independently verified without a supplied checker.

Example after installing pinned Kissat and CaDiCaL binaries:

~~~sh
python3 benchmarks/m311_energy_benchmark.py \
  --instance benchmarks/instances/example.cnf \
  --solver 'kissat=kissat {instance}' \
  --solver 'cadical=cadical {instance}' \
  --timeout 300 --output results/baseline.csv
~~~

Add the M-311 command only after confirming its real CLI and output contract. It must emit standard DIMACS s status and v witness lines, or use a documented adapter. Do not invent a command or treat unverified output as a solution.

## Publication gate

A public breakthrough claim requires statistically robust results, correctness verification, equal workloads and hardware, negative results, and independent replication. If energy falls but solved-instance coverage or correctness falls, report that trade-off plainly.


## Analysis

Use the script `benchmarks/analyze_energy_results.py` with the raw CSV and candidate/baseline solver names to produce JSON and Markdown summaries. It reports solved-instance coverage, median time and package energy, and paired bootstrap intervals only when the candidate and baseline have identical verified instance/repetition coverage. It withholds an energy-saving percentage when coverage differs or required energy measurements are missing. The analysis is descriptive; it does not infer causation or prove complexity.
