# Post-certification audit — Run 673

**Status:** OPEN / BLOCKED on missing source-backed population dynamics  
**Frozen baseline commit:** `e630c724b81bf5460f8a2553a6110eb1138cfd10`  
**Lean toolchain:** `leanprover/lean4:v4.19.0`  
**Working branch:** `post-cert/run673-progress-audit`

## Change-control boundary

This document is new work on a branch created from the exact Run 673 commit. No file in the frozen baseline has been changed. Run 673 remains the authoritative baseline. Run 578 remains historical only.

## Parallel review findings

### 1. Transition semantics

The current `SEBTransition a b` requires:
- nondecreasing cycle: `a.cycle ≤ b.cycle`;
- frequency admissibility of the next state;
- next-mode consistency with the hysteresis controller;
- IHO-band admissibility of the next state.

It does not require strict cycle increase or strict decrease of another well-founded rank. The checked stationary-state witness is therefore a genuine counterexample to the claim that this relation alone forces progress.

**Next proof obligation:** identify the intended source-backed population/rotor update and derive a progress invariant from it. Do not patch by adding an unexplained `cycle < next.cycle` assumption.

### 2. Population dynamics

The finite population bridge starts from `Finset.univ`, with exactly `2^n` assignments. The symbolic population is a predicate equal to the witness-checker relation; deciding nonemptiness remains equivalent to SAT.

No actual population-update operator, candidate-generation recurrence, or source-backed rank-drop lemma is present in these audited SAT modules. Consequently the existing rank contract cannot yet be instantiated from the actual algorithm.

**Next proof obligation:** recover/formalize the real update operator and prove the rank-drop theorem directly from its transition definition. Preserve candidate generation and independent Boolean verification as separate stages.

### 3. Complexity accounting

The progress contract proves only that a strictly decreasing natural-valued rank cannot continue indefinitely and bounds a descending list by its initial rank plus one. It does not supply:
- a polynomial bound on the initial rank as a function of encoded input length;
- a polynomial bound on each update's bit cost;
- a polynomial total runtime;
- a uniform UNSAT decision procedure with polynomial certificate generation/verification.

These are independent theorem obligations, not consequences of finite termination.

### 4. SAT interface

The independent witness checker is sound and complete for a supplied assignment. The exhaustive decision construction is semantically correct but explicitly exponential. The symbolic population is an exact representation, not an efficient emptiness decision procedure.

**Next proof obligation:** prove total Boolean encoding/decoding and candidate-generation correspondence, then compose it with the independent checker. A verifier accepting a witness does not prove that the dynamics generate one for every satisfiable input.

### 5. Kernel/provenance

The recorded Run 673 CI evidence is a successful Lean 4.19.0 build/elaboration/kernel-checking run for its recorded source revision. The current branch has not yet had a new build. The preliminary raw-token scan is not a theorem-root axiom audit.

**Next proof obligation:** after any new theorem source is authored, run pinned clean build and theorem-root `#print axioms` / `--trust=0` audit, recording exact commit, commands, logs, and artifact hashes.

## Agent-team availability

The repository contains a proof-agent dashboard/test workflow and a legacy Run 43 team workflow. The latter is explicitly tied to Run 43 branches and optional phase modules absent from the Run 673 tree; it must not be represented as a Run 673 team run. The available GitHub connection exposes read/fetch and branch/file operations, but no workflow-dispatch operation. Therefore no agent-team workflow has been falsely reported as launched.

## Acceptance gate

A proposed result may be promoted only after:
1. exact source-backed transition/update definitions are identified;
2. progress and reachability are derived, not assumed;
3. polynomial input-size and bit-operation bounds are proved;
4. SAT and UNSAT correctness are both established for one uniform algorithm;
5. pinned Lean build and theorem-root axiom audit pass;
6. independent review reproduces the evidence.

**No P=NP or polynomial-time 3-SAT claim is certified by this audit.**
