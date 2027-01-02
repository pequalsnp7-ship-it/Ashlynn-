#!/usr/bin/env python3
"""Autonomous gradient-free CNF worker; exhaustive fallback is complete but exponential."""
from http.server import ThreadingHTTPServer,BaseHTTPRequestHandler
import json,threading,time,sqlite3,os,itertools,random,hashlib
from lean_worker_pool import pool as lean_pool
from nsis_engine import solve_nsis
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
 lane_count=max(1,min(1000,int(S.get("lane_count",1000))))
 with lock:S.update(status="running",result="UNKNOWN",formula=f,variables=n,generation=0,evaluations=0,best_score=0,proof=None,started=time.time(),lane_count=lane_count)
 log("start",f"{n} variables, {len(C)} clauses, {lane_count} NSIS lanes")
 result=solve_nsis(f,lane_count=lane_count,population_per_lane=max(8,min(1024,popn)),generations=100,seed=seed,stop_event=stop)
 status=result["status"]
 if status=="UNKNOWN":
  with lock:S.update(status="stopped",result="UNKNOWN",proof=None,evaluations=result.get("evaluations",0),finished=time.time())
  log("stop","interrupted; UNKNOWN")
  return
 cert=result["proof"]
 with lock:S.update(status="complete",result=status,proof=cert,evaluations=result["evaluations"],generations=result["generations"],finished=time.time())
 log("verified",cert)
class H(BaseHTTPRequestHandler):
 def sendj(self,x,code=200):
  b=json.dumps(x).encode();self.send_response(code);self.send_header("Content-Type","application/json");self.send_header("Access-Control-Allow-Origin","*");self.send_header("Content-Length",str(len(b)));self.end_headers();self.wfile.write(b)
 def do_OPTIONS(self):
  self.send_response(204);self.send_header("Access-Control-Allow-Origin","*");self.send_header("Access-Control-Allow-Headers","Content-Type");self.send_header("Access-Control-Allow-Methods","GET,POST,OPTIONS");self.end_headers()
 def do_GET(self):
  p=self.path.split("?")[0]
  if p=="/" or p=="/dashboard.html":
   try:b=open(os.path.join(D,"dashboard.html"),"rb").read()
   except:return self.sendj({"error":"dashboard missing"},404)
   self.send_response(200);self.send_header("Content-Type","text/html");self.end_headers();self.wfile.write(b);return
  if p=="/api/status":
   with lock:return self.sendj(dict(S))
  if p=="/api/health":return self.sendj({"ok":True})
  if p=="/api/lean/status":return self.sendj(lean_pool.snapshot())
  if p=="/api/tasks":return self.sendj(["population resonance","independent verifier","exhaustive fallback"])
  if p=="/api/proofs":
   with lock:return self.sendj(S["proof"])
  if p=="/api/logs":
   with sqlite3.connect(DB) as c:c.execute("create table if not exists events(ts real,kind text,msg text)");rows=c.execute("select ts,kind,msg from events order by ts desc limit 150").fetchall()
   return self.sendj(rows)
  return self.sendj({"error":"not found"},404)
 def do_POST(self):
  global worker
  p=self.path;d=json.loads(self.rfile.read(int(self.headers.get("Content-Length",0))) or b"{}")
  if p=="/api/lean/start":
   ok=lean_pool.start(d.get("workers",4));return self.sendj({"accepted":ok,"status":lean_pool.snapshot()},200 if ok else 409)
  if p=="/api/lean/stop":lean_pool.stop();return self.sendj({"accepted":True})
  if p=="/api/lean/agents":return self.sendj(lean_pool.set_count(d.get("workers",4)))
  if p=="/api/start":
   if worker and worker.is_alive():return self.sendj({"error":"already running"},409)
   stop.clear()
   lane_count=max(1,min(1000,d.get("lanes",d.get("workers",1000))))
   with lock:S["lane_count"]=lane_count
   worker=threading.Thread(target=run,args=(d.get("formula",{}),d.get("population",128),d.get("seed",311)),daemon=True);worker.start();return self.sendj({"accepted":True,"lanes":lane_count})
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
if __name__=="__main__":print("http://127.0.0.1:8787");ThreadingHTTPServer(("0.0.0.0",8787),H).serve_forever()
