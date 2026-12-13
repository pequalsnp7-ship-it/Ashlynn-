#!/usr/bin/env python3
"""Bounded hierarchical M-311 research scheduler; 1000 logical workers, capped execution."""
import argparse, hashlib, json, os, random, urllib.request, urllib.error
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

LANES = {
 "reachability": ["Find a universal reachability invariant or counterexample","Prove a transition cannot trap at positive energy","Audit SAT completeness and termination"],
 "complexity": ["Audit polynomial bit-complexity accounting","Find hidden exponential precision or retry costs","Formalize a uniform polynomial bound"],
 "encoding": ["Audit SAT-to-M311 encoding and decoding correctness","Prove encoding size and verifier preservation"],
 "spectral": ["Audit eigenvalue/eigenspace ranking claims for soundness","Find counterexamples to spectral-to-Boolean implications"],
 "folding": ["Separate physical folding conjectures from formal SAT contracts","Audit deterministic readout soundness and polynomial cost"],
 "proof_audit": ["Identify Lean theorem gaps, assumptions, axioms, and sorry","Suggest minimal kernel-checkable lemma decomposition"]
}
ACTIONS=list(LANES)
FACETS = ["derive definitions and minimal Lean lemma", "search concrete small counterexamples", "prove transition invariant by induction", "audit soundness and completeness", "identify hidden assumptions", "bound runtime in bit operations", "bound memory and state size", "analyze adversarial input families", "decompose into kernel-checkable lemmas", "prove alternate encoding equivalence", "audit termination", "separate experiments from universal claims"]
def loadq(p):
 try:return json.loads(Path(p).read_text())
 except:return {"q":{},"visits":{}}
def choose(q, rng):
 vals=q["q"]; eps=0.12
 if rng.random()<eps:return rng.choice(ACTIONS)
 return max(ACTIONS,key=lambda a: vals.get(a,0.0)+rng.random()*1e-9)
def update(q,a,reward):
 old=q["q"].get(a,0.0); n=q["visits"].get(a,0)+1
 q["q"][a]=old+0.2*(reward-old);q["visits"][a]=n
def request(prompt, model):
 key=os.environ.get("OPENAI_API_KEY")
 if not key: return {"status":"no_api_key","note":"Scheduler-only mode: no model calls made. Configure OPENAI_API_KEY as a GitHub Actions secret to enable proposal workers."}
 body=json.dumps({"model":model,"temperature":0.2,"messages":[{"role":"system","content":"You are a mathematical research assistant for Lean 4. Never claim proof without kernel checking. Return JSON with: hypothesis, proposed_lemma, proof_strategy, counterexample_risk, suggested_Lean_snippet, status (proposal_only). Do not fabricate repository context."},{"role":"user","content":prompt}]}).encode()
 req=urllib.request.Request("https://api.openai.com/v1/chat/completions",data=body,headers={"Authorization":"Bearer "+key,"Content-Type":"application/json"})
 try:
  with urllib.request.urlopen(req,timeout=90) as r: data=json.loads(r.read())
  return {"status":"proposal_only","response":data["choices"][0]["message"]["content"]}
 except Exception as e:return {"status":"worker_error","error":str(e)}
def main():
 ap=argparse.ArgumentParser();ap.add_argument("--logical-agents",type=int,default=1000);ap.add_argument("--max-parallel",type=int,default=32);ap.add_argument("--budget",type=int,default=48);ap.add_argument("--seed",type=int,default=311);ap.add_argument("--qfile",default="agent-state/qtable.json");ap.add_argument("--out",default="agent-session");ap.add_argument("--model",default=os.getenv("OPENAI_MODEL","gpt-6"));args=ap.parse_args()
 if not 1<=args.logical_agents<=1000 or not 1<=args.max_parallel<=64 or not 1<=args.budget<=256:raise SystemExit("bounds: agents<=1000, parallel<=32, budget<=256")
 rng=random.Random(args.seed); q=loadq(args.qfile);out=Path(args.out);out.mkdir(parents=True,exist_ok=True)
 # Deep pruning: 1000 logical slots collapse to unique lane/objective fingerprints;
 # only budgeted representatives execute. This avoids duplicate prompt/API churn.
 candidates=[]
 for i in range(args.logical_agents):
  lane=choose(q,rng); objective=rng.choice(LANES[lane])+"; focus: "+FACETS[i % len(FACETS)]
  fingerprint=hashlib.sha256((lane+"|"+objective).encode()).hexdigest()[:16]
  candidates.append({"logical_agent":i,"lane":lane,"objective":objective,"fingerprint":fingerprint})
 unique={}
 for c in candidates: unique.setdefault(c["fingerprint"],c)
 ranked=sorted(unique.values(),key=lambda c:(q["q"].get(c["lane"],0),rng.random()),reverse=True)
 selected=ranked[:min(args.budget,len(ranked))]
 manifest={"logical_agents":args.logical_agents,"unique_after_pruning":len(unique),"selected_workers":len(selected),"max_parallel":args.max_parallel,"seed":args.seed,"tasks":selected}
 (out/"manifest.json").write_text(json.dumps(manifest,indent=2))
 model=os.environ.get("OPENAI_MODEL",args.model)
 def run(c):
  prompt="Lane: "+c["lane"]+"\nResearch objective: "+c["objective"]+"\nDeliver one falsifiable lemma/counterexample strategy, state assumptions and Lean kernel validation needed. No claim of P=NP."
  return c|{"result":request(prompt,model)}
 results=[]
 with ThreadPoolExecutor(max_workers=args.max_parallel) as pool:
  fs=[pool.submit(run,c) for c in selected]
  for f in as_completed(fs):results.append(f.result())
 for r in results:
  lane=r["lane"]; result=r["result"]; status=result.get("status")
  response=result.get("response","")
  # Proxy reward improves routing only; it is not proof validation.
  proxy=0.25 if status=="proposal_only" and len(response)>500 and "proof" in response.lower() else 0.0
  reward=1.0 if status=="kernel_verified" else proxy
  update(q,lane,reward)
  r["routing_reward"]=reward
  r["reward_semantics"]="heuristic proposal proxy, not theorem validation"
 (out/"worker-results.json").write_text(json.dumps(results,indent=2))
 Path(args.qfile).parent.mkdir(parents=True,exist_ok=True);Path(args.qfile).write_text(json.dumps(q,indent=2))
 print(json.dumps({"logical_agents":args.logical_agents,"pruned":args.logical_agents-len(unique),"selected":len(selected),"parallel_cap":args.max_parallel,"api_enabled":bool(os.getenv("OPENAI_API_KEY")),"artifact":str(out)},indent=2))
if __name__=="__main__":main()
