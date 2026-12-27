#!/usr/bin/env python3
"""Autonomous 1000-lane Boolean CNF population engine for Ashlynn M-311."""
from http.server import ThreadingHTTPServer,BaseHTTPRequestHandler
import json,threading,time,sqlite3,os,random,hashlib,hmac
from lean_worker_pool import pool as lean_pool
from island_genetics import run_island_genetics, DEFAULT_GENERATIONS
from task_workspaces import snapshot as workspace_snapshot, start as workspace_start, stop as workspace_stop
from urllib.parse import urlparse, parse_qs
from lane_registry import snapshot as lane_snapshot, set_lane as lane_set, dispatch as lane_dispatch
from lane_executor import start as lane_workers_start
D=os.path.dirname(__file__);DB=os.path.join(D,"agent.sqlite3");lock=threading.RLock();stop=threading.Event();worker=None
S={"status":"idle","result":"UNKNOWN","generation":0,"evaluations":0,"best_score":0,"proof":None,"formula":None,"variables":0}
def log(k,m):
 with sqlite3.connect(DB) as c:c.execute("create table if not exists events(ts real,kind text,msg text)");c.execute("insert into events values(?,?,?)",(time.time(),k,str(m)))
def sat(C,a):return all(any(a[abs(x)-1]==(x>0) for x in cl) for cl in C)
def verify(C,a):return all(type(v)is bool for v in a) and sat(C,a)
def digest(f):return hashlib.sha256(json.dumps(f,sort_keys=True).encode()).hexdigest()
def run(f,popn=128,seed=311):
 global S
 n=f.get("variables",0);C=f.get("clauses",[])
 if type(n)is not int or not 1<=n<=256 or not isinstance(C,list) or any(not isinstance(cl,(list,tuple)) or any(type(x)is not int or x==0 or abs(x)>n for x in cl) for cl in C):raise ValueError("CNF schema invalid")
 with lock:S.update(status="running",result="UNKNOWN",formula=f,variables=n,generation=0,evaluations=0,best_score=0,proof=None,started=time.time(),lanes=1000,logical_agents_addressable=77000000000000)
 log("start",f"{n} variables, {len(C)} clauses; 1000 lanes; 77T logical-agent namespace")
 def progress(record):
  with lock:S.update(generation=record["generation"],evaluations=record["evaluations"],best_score=record["best_satisfied_clauses"],lanes=record["lanes_active"],logical_agents_addressable=record["logical_agents_addressable"],best_lane=record["best_lane"],innovation_coordinates_next=record["innovation_coordinates_next"])
  if record["generation"]%10==0:log("generation",record)
 # One full coordinate sweep requires n innovation generations plus one
 # generation to score the final injected neighbor.
 result=run_island_genetics(C,n,popn,seed,max(DEFAULT_GENERATIONS,n+1),stop,progress)
 candidate=result.get("candidate")
 if candidate is not None and len(candidate)==n and verify(C,candidate):
  cert={"type":"SAT_WITNESS","assignment":[int(x) for x in candidate],"cnf_sha256":digest(f),"independently_verified":True,"generator":"100-lane-island-genetics","best_lane":result["best_lane"],"generations":result["generations"]}
  with lock:S.update(status="complete",result="SAT",proof=cert,finished=time.time(),genetic_summary={k:v for k,v in result.items() if k!="history"})
  log("verified",cert);return
 with lock:S.update(status="stopped" if stop.is_set() else "complete",result="UNKNOWN",proof=None,finished=time.time(),genetic_summary={k:v for k,v in result.items() if k!="history"})
 log("stop" if stop.is_set() else "population_complete","No verified witness; UNKNOWN (not UNSAT).")
class H(BaseHTTPRequestHandler):
 def sendj(self,x,code=200):
  b=json.dumps(x).encode();self.send_response(code);self.send_header("Content-Type","application/json");self.send_header("Access-Control-Allow-Origin","*");self.send_header("Content-Length",str(len(b)));self.end_headers();self.wfile.write(b)
 def do_OPTIONS(self):
  self.send_response(204);self.send_header("Access-Control-Allow-Origin","*");self.send_header("Access-Control-Allow-Headers","Content-Type");self.send_header("Access-Control-Allow-Methods","GET,POST,OPTIONS");self.end_headers()
 def authorized(self):
  expected=os.environ.get("M311_API_TOKEN","")
  cookie=self.headers.get("Cookie","")
  supplied=""
  for part in cookie.split(";"):
   if part.strip().startswith("m311_session="):supplied=part.strip().split("=",1)[1]
  return bool(expected) and hmac.compare_digest(supplied,expected)
 def do_GET(self):
  p=self.path.split("?")[0]
  if p=="/api/auth/status":
   return self.sendj({"authenticated":self.authorized()},200 if self.authorized() else 401)
  if p not in ("/","/dashboard.html","/api/health") and not self.authorized():
   return self.sendj({"error":"dashboard authentication required"},401)
  if p=="/" or p=="/dashboard.html":
   try:b=open(os.path.join(D,"dashboard.html"),"rb").read()
   except:return self.sendj({"error":"dashboard missing"},404)
   self.send_response(200);self.send_header("Content-Type","text/html");self.end_headers();self.wfile.write(b);return
  if p=="/api/status":
   with lock:return self.sendj(dict(S))
  if p=="/api/health":return self.sendj({"ok":True})
  if p=="/api/workspaces":return self.sendj(workspace_snapshot())
  if p=="/api/lanes":
   q=parse_qs(parsed.query)
   try:return self.sendj(lane_snapshot(int(q.get("offset",["0"])[0]),int(q.get("limit",["50"])[0]),q.get("status",["all"])[0],q.get("domain",["all"])[0]))
   except (ValueError,TypeError) as e:return self.sendj({"error":str(e)},400)
  if p=="/api/lean/status":return self.sendj(lean_pool.snapshot())
  if p=="/api/tasks":return self.sendj(["1000-lane Boolean population evolution","deterministic one-bit neighborhood sweep","independent CNF witness verifier","Lean kernel verification","UNKNOWN when no witness is verified"])
  if p=="/api/proofs":
   with lock:return self.sendj(S["proof"])
  if p=="/api/logs":
   with sqlite3.connect(DB) as c:c.execute("create table if not exists events(ts real,kind text,msg text)");rows=c.execute("select ts,kind,msg from events order by ts desc limit 150").fetchall()
   return self.sendj(rows)
  return self.sendj({"error":"not found"},404)
 def do_POST(self):
  global worker
  p=self.path
  d=json.loads(self.rfile.read(int(self.headers.get("Content-Length",0))) or b"{}")
  if p=="/api/auth":
   expected=os.environ.get("M311_API_TOKEN","")
   supplied=str(d.get("token",""))
   if not expected:return self.sendj({"error":"M311_API_TOKEN is not configured on the server"},503)
   if not hmac.compare_digest(supplied,expected):return self.sendj({"error":"invalid access token"},401)
   secure="; Secure" if self.headers.get("X-Forwarded-Proto")=="https" else ""
   self.send_response(200);self.send_header("Content-Type","application/json")
   self.send_header("Set-Cookie",f"m311_session={expected}; HttpOnly; SameSite=Strict; Path=/; Max-Age=28800"+secure)
   self.send_header("Content-Length","2");self.end_headers();self.wfile.write(b"{}");return
  if not self.authorized():return self.sendj({"error":"dashboard authentication required"},401)
  if p=="/api/lanes/start":
   try:
    result=lane_set(d.get("id",""),"start");result["dispatch"]=lane_dispatch();return self.sendj(result)
   except KeyError as e:return self.sendj({"error":str(e)},404)
   except ValueError as e:return self.sendj({"error":str(e)},400)
  if p=="/api/lanes/stop":
   try:return self.sendj(lane_set(d.get("id",""),"stop"))
   except KeyError as e:return self.sendj({"error":str(e)},404)
  if p=="/api/lanes/assign":
   try:return self.sendj(lane_set(d.get("id",""),"assign",d))
   except KeyError as e:return self.sendj({"error":str(e)},404)
   except ValueError as e:return self.sendj({"error":str(e)},400)
  if p=="/api/lanes/dispatch":
   return self.sendj(lane_dispatch(d.get("workers")))
  if p=="/api/lanes/checkpoint":
   try:return self.sendj(lane_set(d.get("id",""),"checkpoint",d))
   except KeyError as e:return self.sendj({"error":str(e)},404)
  if p=="/api/workspaces/start":
   try:return self.sendj(workspace_start(d.get("id",""),bool(d.get("resume",False))))
   except KeyError as e:return self.sendj({"error":str(e)},404)
  if p=="/api/workspaces/stop":
   try:return self.sendj({"accepted":True,"workspace":workspace_stop(d.get("id",""))})
   except KeyError as e:return self.sendj({"error":str(e)},404)
  if p=="/api/lean/start":
   ok=lean_pool.start(d.get("workers",4));return self.sendj({"accepted":ok,"status":lean_pool.snapshot()},200 if ok else 409)
  if p=="/api/lean/stop":lean_pool.stop();return self.sendj({"accepted":True})
  if p=="/api/lean/agents":return self.sendj(lean_pool.set_count(d.get("workers",4)))
  if p=="/api/start":
   if worker and worker.is_alive():return self.sendj({"error":"already running"},409)
   stop.clear();worker=threading.Thread(target=run,args=(d.get("formula",{}),d.get("population",128),d.get("seed",311)),daemon=True);worker.start();return self.sendj({"accepted":True})
  if p=="/api/stop":stop.set();return self.sendj({"accepted":True})
  if p=="/api/resume":
   with lock:f=S.get("formula")
   if not f:return self.sendj({"error":"no prior formula"},400)
   stop.clear();worker=threading.Thread(target=run,args=(f,),daemon=True);worker.start();return self.sendj({"accepted":True})
  if p=="/api/checkpoint":
   with lock:json.dump(S,open(os.path.join(D,"checkpoint.json"),"w"),indent=2)
   return self.sendj({"saved":True})
  return self.sendj({"error":"not found"},404)
 def log_message(self,*a):pass
if __name__=="__main__":
 lane_workers_start()
 port=int(os.environ.get("PORT","8787"));print(f"http://127.0.0.1:{port}");ThreadingHTTPServer(("0.0.0.0",port),H).serve_forever()
