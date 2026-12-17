# Bounded autonomous research engine

Run from the repository root:

~~~sh
python3 proof-agent/autonomous_engine.py
~~~

Resume a campaign, reusing successful tasks only when their source fingerprints
are unchanged:

~~~sh
python3 proof-agent/autonomous_engine.py --resume
~~~

The engine runs Python compilation, exact M-311 runtime conformance tests,
benchmark-harness tests, a Lean build when Lake is available, and an
architecture-boundary audit. It records task results and event history in a
local SQLite database and writes a JSON report under the selected state
directory.

This is an autonomous deterministic task scheduler, not an LLM agent. It
executes actual checks and maintains checkpoints, but it does not invent Lean
proofs, change theorem statements, or claim that a heuristic run proves SAT
complexity. A missing local Lean toolchain is reported as BLOCKED; the pinned
GitHub Actions Lean workflow remains the remote kernel check.

A PASS applies only to the task named. In particular, passing runtime tests
does not close global reachability, polynomial complexity, the causal
IHO/Pluecker coupling, or the energy benchmark.
