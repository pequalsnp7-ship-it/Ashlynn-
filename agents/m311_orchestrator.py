#!/usr/bin/env python3
"""M-311 bounded research scheduler with diversity control, Q-learning and Merkle audit."""
import argparse, hashlib, json, os, random, urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

LANES = {
 "boolean_encoding": [
  "Prove Boolean-factor encoding is total, injective where claimed, and size-bounded",
  "Prove decode(encode(x)) equals the original Boolean assignment",
  "Prove CNF clause evaluation is preserved by the encoded state",
  "Audit variable indexing, empty formulas, and zero-variable edge cases",
  "Find collisions or non-injective branches in the Boolean codec",
  "Prove the original-CNF verifier is independent of candidate generation",
  "Prove malformed encodings are rejected rather than accepted",
  "Bound encoding and decoding bit operations by input length",
  "Check the 311-bit carrier against arbitrary n-variable formulas",
  "Produce minimal Lean lemmas for SAT correspondence"
 ],
 "geometry_plucker": [
  "Prove Boolean Factor to PHG map preserves the represented assignment",
  "Prove PHG to Gr(2,4) map is well-defined",
  "Prove every constructed Plucker point satisfies the Klein quadric",
  "Find Boolean assignments that collide under the geometric map",
  "Prove integer/rational Plucker arithmetic without floating-point assumptions",
  "Audit chart changes and degenerate coordinate cases",
  "Prove population transitions preserve Plucker validity",
  "Bound coordinate bit growth under repeated geometric updates",
  "Check the claimed Plucker band against exact rational definitions",
  "Separate geometric invariants from SAT acceptance predicates"
 ],
 "iho_spectral": [
  "Define the exact IHO operator from the live population state",
  "Prove the IHO matrix is well-typed and symmetric where required",
  "Prove the exact eigenmode certificate checker is sound",
  "Prove eigenspace participation affects candidate ranking",
  "Find cases where spectral ranking excludes every useful move",
  "Bridge IHO eigenvectors to the claimed scalar frequency",
  "Bound spectral certificate size and verification cost",
  "Replace floating diagnostics with exact rational/integer certificates",
  "Audit eigenvalue multiplicity and zero-mode edge cases",
  "Prove the IHO operator is derived from the Boolean population, not telemetry"
 ],
 "seb_dynamics": [
  "Derive Channel-37 coordinate from the actual SEB recurrence",
  "Prove SEB hysteresis preserves its stated invariant",
  "Find stationary self-loops in the current SEB transition",
  "Prove the strengthened transition excludes positive-energy fixed points",
  "Check whether latch updates can occur without Boolean progress",
  "Prove SEB transitions preserve the original CNF instance",
  "Bound SEB state and coordinate bit lengths",
  "Prove the 14.4-to-588.8 coordinate path from source equations",
  "Check the 32.0-to-33.5 multiplier transition and hysteresis exactly",
  "Derive a well-founded progress relation without assuming progress"
 ],
 "rotor_lagrangian": [
  "Recover and formalize the authoritative Newton Rotor recurrence",
  "Recover and formalize the Information-Lagrangian update equation",
  "Prove rotor initialization is determined by the encoded problem",
  "Prove the rotor update is deterministic and target-independent",
  "Derive the Channel-37 input from the population-coupled recurrence",
  "Prove the stated snap-cycle semantics from the recurrence",
  "Bound recurrence coefficient and state bit lengths",
  "Prove quantized rotor error remains within a formal bound",
  "Check the 14.4, 588.8, 0.05, 32.0, and 33.5 constants exactly",
  "Reject any recurrence that is merely an unproved progress assumption"
 ],
 "population_evolution": [
  "Prove elite retention preserves verifier-accepted candidates",
  "Audit mutation and recombination for zero-innovation cases",
  "Prove diversity and pruning do not delete all satisfying assignments",
  "Prove resampling is deterministic or certify its randomness",
  "Find positive-energy local minima of one-bit transitions",
  "Prove coordinated moves escape the concrete stationary trap",
  "Integrate spectral participation into the actual move selector",
  "Prove the population transition is independent of hidden witnesses",
  "Bound population size and per-generation bit operations",
  "Check the exact transition against adversarial CNFs"
 ],
 "progress_reachability": [
  "Prove every satisfiable CNF has a reachable zero-energy population",
  "Find counterexamples to universal reachability for the current scheduler",
  "Prove a strict progress theorem for the actual transition relation",
  "Prove a well-founded ranking function from source-derived equations",
  "Prove the ranking function cannot stall at positive energy",
  "Compose local transition lemmas into global SAT reachability",
  "Separate fixed-point termination from reaching a satisfying assignment",
  "Prove any escape mechanism is always available when energy is positive",
  "Check all assumptions in the conditional block-progress theorem",
  "Produce a smallest counterexample whenever a universal claim fails"
 ],
 "sat_witness_verification": [
  "Prove every emitted witness satisfies the original CNF",
  "Prove the independent verifier checks every original clause",
  "Prove candidate-generation code cannot bypass the verifier",
  "Prove witness serialization and decoding preserve every bit",
  "Prove SAT acceptance is sound for arbitrary formula size",
  "Audit witness leakage and hidden assignment assumptions",
  "Prove verifier runtime is polynomial in formula and witness size",
  "Check empty, unit, repeated, and contradictory clauses",
  "Connect the M-311 readout to a kernel-checked SAT witness",
  "Separate finite fixture tests from universal SAT correctness"
 ],
 "unsat_certificates": [
  "Specify a complete UNSAT certificate format",
  "Prove the independent UNSAT checker is sound",
  "Prove every unsatisfiable CNF has a certificate in the proposed system",
  "Prove certificate generation terminates on every UNSAT instance",
  "Bound UNSAT certificate length polynomially if claimed",
  "Audit resolution DAG completeness and worst-case size",
  "Ensure timeout and missing certificates return UNKNOWN",
  "Prove SAT and UNSAT outputs cannot both be accepted",
  "Connect UNSAT production to the actual M-311 transition system",
  "Identify any exponential fallback or hidden exhaustive enumeration"
 ],
 "complexity_kernel": [
  "Derive polynomial bounds in n, clause count, and population size",
  "Prove population size itself is polynomially bounded in input length",
  "Bound the number of accepted transitions and total scheduler steps",
  "Bound bit complexity of every arithmetic and spectral operation",
  "Audit precision, retries, sorting, and certificate construction costs",
  "Prove memory use is polynomial in the encoded input length",
  "Audit all exported theorem axioms and reject sorryAx",
  "Run the pinned Lean 4.19.0 kernel build and theorem-root audit",
  "Prove polynomial UNSAT certificate generation and verification",
  "Separate a polynomial potential bound from polynomial SAT decision"
 ]
}
ACTIONS = list(LANES)
FACETS = [
 "derive definitions and minimal Lean lemma", "construct small counterexamples",
 "prove transition invariant by induction", "audit soundness and completeness",
 "identify hidden assumptions", "bound runtime in bit operations",
 "bound memory and state size", "analyze adversarial input families",
 "decompose into kernel-checkable lemmas", "prove encoding equivalence",
 "audit termination", "separate experiments from universal claims"
]

def sha(data):
    if not isinstance(data, bytes):
        data = data.encode("utf-8")
    return hashlib.sha256(data).hexdigest()

def merkle_tree(items):
    """Return a deterministic root and an inclusion proof for every leaf."""
    leaves = [sha("leaf:" + str(x)) for x in items]
    if not leaves:
        return {"root": sha("empty"), "proofs": []}
    levels = [leaves]
    while len(levels[-1]) > 1:
        row = levels[-1]
        nxt = []
        for i in range(0, len(row), 2):
            left, right = row[i], row[i + 1] if i + 1 < len(row) else row[i]
            nxt.append(sha("node:" + left + right))
        levels.append(nxt)
    proofs = []
    for original in range(len(leaves)):
        idx, path = original, []
        for row in levels[:-1]:
            sibling = idx ^ 1
            if sibling >= len(row):
                sibling = idx
            path.append({"side": "left" if sibling < idx else "right", "hash": row[sibling]})
            idx //= 2
        proofs.append({"leaf": leaves[original], "index": original, "path": path})
    return {"root": levels[-1][0], "proofs": proofs}

def loadq(p):
    try:
        q = json.loads(Path(p).read_text())
        if "q" in q and "visits" in q:
            return q
    except Exception:
        pass
    return {"q": {}, "visits": {}, "last_state": "explore"}

def q_state(stagnation, novelty_rate):
    # Coarse, explicit state features for contextual Q-learning.
    return ("stagnant" if stagnation >= 2 else "moving") + ":" + ("low_novelty" if novelty_rate < 0.35 else "diverse")

def choose(q, state, rng, epsilon):
    table = q["q"].setdefault(state, {})
    if rng.random() < epsilon:
        return rng.choice(ACTIONS)
    # Deterministic tie-break after seeded exploration; avoids arbitrary lane lock-in.
    best = max(table.get(a, 0.0) + 0.08 / (1 + q["visits"].get(state + "|" + a, 0)) for a in ACTIONS)
    tied = [a for a in ACTIONS if abs(table.get(a, 0.0) + 0.08 / (1 + q["visits"].get(state + "|" + a, 0)) - best) < 1e-12]
    return rng.choice(tied)

def update(q, state, action, reward, next_state, alpha=0.2, gamma=0.8):
    table = q["q"].setdefault(state, {})
    next_table = q["q"].setdefault(next_state, {})
    old = table.get(action, 0.0)
    target = reward + gamma * max([next_table.get(a, 0.0) for a in ACTIONS] or [0.0])
    table[action] = old + alpha * (target - old)
    key = state + "|" + action
    q["visits"][key] = q["visits"].get(key, 0) + 1

def request(prompt, model):
    key = os.environ.get("OPENAI_API_KEY")
    if not key:
        return {"status": "no_api_key", "note": "No proposal workers called; configure OPENAI_API_KEY to enable them."}
    body = json.dumps({"model": model, "temperature": 0.2, "messages": [
        {"role": "system", "content": "You are a mathematical research assistant for Lean 4. Return JSON with hypothesis, proposed_lemma, proof_strategy, counterexample_risk, suggested_Lean_snippet, status=proposal_only. Never claim kernel verification. Preserve diversity: seek alternative derivations and counterexamples. Do not fabricate repository context."},
        {"role": "user", "content": prompt}
    ]}).encode()
    req = urllib.request.Request("https://api.openai.com/v1/chat/completions", data=body,
        headers={"Authorization": "Bearer " + key, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=90) as r:
            data = json.loads(r.read())
        return {"status": "proposal_only", "response": data["choices"][0]["message"]["content"]}
    except Exception as e:
        return {"status": "worker_error", "error": str(e)}

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--logical-agents", type=int, default=1000)
    ap.add_argument("--max-parallel", type=int, default=32)
    ap.add_argument("--budget", type=int, default=48)
    ap.add_argument("--seed", type=int, default=311)
    ap.add_argument("--qfile", default="agent-state/qtable.json")
    ap.add_argument("--out", default="agent-session")
    ap.add_argument("--model", default=os.getenv("OPENAI_MODEL", "gpt-6"))
    ap.add_argument("--epsilon", type=float, default=0.20)
    args = ap.parse_args()
    if not 1 <= args.logical_agents <= 1000 or not 1 <= args.max_parallel <= 64 or not 1 <= args.budget <= 256:
        raise SystemExit("bounds: agents<=1000, parallel<=64, budget<=256")
    if not 0.02 <= args.epsilon <= 0.8:
        raise SystemExit("epsilon must be between 0.02 and 0.8")
    rng, q = random.Random(args.seed), loadq(args.qfile)
    out = Path(args.out); out.mkdir(parents=True, exist_ok=True)
    # State-conditioned exploration rises when recent runs stagnate or diversity falls.
    stagnation = int(q.get("stagnation", 0))
    prior_novelty = float(q.get("novelty_rate", 1.0))
    state = q_state(stagnation, prior_novelty)
    epsilon = min(0.65, args.epsilon + (0.15 if stagnation >= 2 else 0.0) + (0.10 if prior_novelty < 0.35 else 0.0))

    # Candidate generation. Full SHA-256 fingerprints avoid short-hash collisions.
    candidates = []
    for i in range(args.logical_agents):
        # For a 100-lane run, assign one distinct obligation to each lane
        # before any optional scaling beyond 100 logical proposals.
        lane = ACTIONS[i % len(ACTIONS)]
        objective_index = (i // len(ACTIONS)) % len(LANES[lane])
        objective = LANES[lane][objective_index] + "; focus: " + FACETS[i % len(FACETS)]
        canonical = json.dumps({"lane": lane, "objective": objective}, sort_keys=True)
        candidates.append({"logical_agent": i, "lane": lane, "objective": objective,
                           "fingerprint": sha(canonical), "canonical": canonical})

    # Deep pruning is conservative: collapse exact canonical duplicates only.
    # Never prune a unique proof obligation solely because its Q score is low.
    unique = {}
    for c in candidates:
        unique.setdefault(c["fingerprint"], c)
    nodes = list(unique.values())

    # Anti-collapse coverage: reserve one slot per available lane before Q-ranked fill.
    selected, selected_ids = [], set()
    for lane in ACTIONS:
        options = [c for c in nodes if c["lane"] == lane]
        if options and len(selected) < args.budget:
            pick = options[rng.randrange(len(options))]
            selected.append(pick); selected_ids.add(pick["fingerprint"])
    remaining = [c for c in nodes if c["fingerprint"] not in selected_ids]
    remaining.sort(key=lambda c: (q["q"].get(state, {}).get(c["lane"], 0.0),
                                  rng.random()), reverse=True)
    selected.extend(remaining[:max(0, args.budget - len(selected))])

    task_tree = merkle_tree([c["fingerprint"] for c in selected])
    manifest = {"logical_agents": args.logical_agents, "unique_after_exact_pruning": len(nodes),
        "selected_workers": len(selected), "max_parallel": args.max_parallel, "seed": args.seed,
        "q_state": state, "epsilon_used": epsilon, "tasks": selected,
        "task_merkle_root": task_tree["root"], "task_merkle_proofs": task_tree["proofs"]}
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2))
    model = os.environ.get("OPENAI_MODEL", args.model)

    def run(c):
        prompt = ("Lane: " + c["lane"] + "\nResearch objective: " + c["objective"] +
            "\nReturn a falsifiable lemma or counterexample strategy; state assumptions, "
            "Lean kernel validation required, and bit-complexity risks. No P=NP claim.")
        return c | {"result": request(prompt, model)}

    results = []
    with ThreadPoolExecutor(max_workers=args.max_parallel) as pool:
        futures = [pool.submit(run, c) for c in selected]
        for future in as_completed(futures):
            results.append(future.result())
    results.sort(key=lambda r: r["fingerprint"])

    # Reward routing for novelty/actionability; kernel credit is a separate,
    # explicit signal and cannot be inferred from proposal text.
    seen = set()
    useful_count = 0
    for r in results:
        response = r["result"].get("response", "")
        novelty = 0.0 if not response else (1.0 if sha(response) not in seen else 0.0)
        if response:
            seen.add(sha(response))
        actionable = 1.0 if all(k in response.lower() for k in ("lemma", "counterexample")) else 0.5 if response else 0.0
        kernel_verified = r["result"].get("status") == "kernel_verified"
        reward = 0.35 * novelty + 0.25 * actionable + 0.40 * float(kernel_verified)
        useful_count += int(novelty > 0 and actionable > 0)
        update(q, state, r["lane"], reward, state)
        r["routing_reward"] = reward
        r["reward_semantics"] = "heuristic routing reward; only kernel_verified status earns verification component"
        r["kernel_verified"] = kernel_verified

    novelty_rate = useful_count / max(1, len(results))
    q["novelty_rate"] = novelty_rate
    q["stagnation"] = 0 if useful_count else stagnation + 1
    result_tree = merkle_tree([r["fingerprint"] + ":" + sha(json.dumps(r["result"], sort_keys=True)) for r in results])
    (out / "worker-results.json").write_text(json.dumps(results, indent=2))
    audit = {"task_merkle_root": task_tree["root"], "result_merkle_root": result_tree["root"],
             "result_merkle_proofs": result_tree["proofs"],
             "note": "Merkle roots commit to this run's task/result records; they do not prove mathematical correctness."}
    (out / "merkle-audit.json").write_text(json.dumps(audit, indent=2))
    Path(args.qfile).parent.mkdir(parents=True, exist_ok=True)
    Path(args.qfile).write_text(json.dumps(q, indent=2))
    print(json.dumps({"logical_agents": args.logical_agents, "exact_duplicates_pruned": args.logical_agents-len(nodes),
        "selected": len(selected), "parallel_cap": args.max_parallel, "epsilon_used": epsilon,
        "task_merkle_root": task_tree["root"], "result_merkle_root": result_tree["root"],
        "api_enabled": bool(os.getenv("OPENAI_API_KEY")), "artifact": str(out)}, indent=2))

if __name__ == "__main__":
    main()
