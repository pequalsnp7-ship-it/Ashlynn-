"""Canonical open obligations for a universal polynomial-time 3-SAT claim."""

PROOF_OBLIGATIONS = (
    {
        "id": "three-cnf-input-model",
        "name": "Formal 3-CNF input model",
        "status": "OPEN",
        "plain": "Define valid 3-CNF instances, encoding, input length, and the complexity cost model.",
    },
    {
        "id": "uniform-population-descent",
        "name": "Uniform Ashlynn NSIS population descent",
        "status": "OPEN",
        "plain": "Specify one total algorithm and its exact population state, transitions, parameters, and deterministic behavior for every input.",
    },
    {
        "id": "termination-and-complete-reachability",
        "name": "Termination and complete reachability",
        "status": "OPEN",
        "plain": "Prove the population descent terminates and reaches a satisfying assignment for every satisfiable 3-CNF; the current SEB relation admits a stationary loop.",
    },
    {
        "id": "sat-soundness",
        "name": "SAT soundness",
        "status": "OPEN",
        "plain": "Prove every SAT result contains an assignment that independently satisfies the input formula.",
    },
    {
        "id": "sat-completeness",
        "name": "SAT completeness",
        "status": "OPEN",
        "plain": "Prove every satisfiable input is accepted by the same uniform algorithm.",
    },
    {
        "id": "unsat-soundness",
        "name": "UNSAT soundness",
        "status": "OPEN",
        "plain": "Prove every UNSAT result is justified by a complete, independently checkable certificate.",
    },
    {
        "id": "unsat-completeness",
        "name": "UNSAT completeness",
        "status": "OPEN",
        "plain": "Prove every unsatisfiable input is rejected; exhaustive 2^n assignment coverage is not a polynomial-time route.",
    },
    {
        "id": "polynomial-operation-bound",
        "name": "Polynomial operation bound",
        "status": "OPEN",
        "plain": "Derive a uniform polynomial upper bound on all population transitions and verifier work as a function of encoded input length.",
    },
    {
        "id": "polynomial-bit-complexity",
        "name": "Polynomial bit and space complexity",
        "status": "OPEN",
        "plain": "Bound integer/rational bit growth, memory, randomness, and all implementation costs in the stated machine model.",
    },
    {
        "id": "kernel-proof-and-axiom-audit",
        "name": "Kernel proof and axiom audit",
        "status": "OPEN",
        "plain": "Formalize the algorithm and correctness/complexity theorems in Lean; clean-build the exact commit and audit theorem dependencies for sorry or unapproved axioms.",
    },
    {
        "id": "np-completeness-bridge",
        "name": "3-SAT NP-completeness bridge",
        "status": "OPEN",
        "plain": "To infer P=NP, prove or cite a formally checked polynomial reduction from every NP language to this 3-SAT encoding.",
    },
)
