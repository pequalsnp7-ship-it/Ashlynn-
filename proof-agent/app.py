#!/usr/bin/env python3
"""Autonomous bounded CNF worker; no exhaustive fallback is permitted."""
from http.server import ThreadingHTTPServer,BaseHTTPRequestHandler
import json,threading,time,sqlite3,os,random,hashlib
from lean_worker_pool import pool as lean_pool
from autonomous_campaign import campaign as autonomy_campaign
from engine_control import engine as ashlynn_engine
from bitcoin_broadcast import full_broadcast_report
from bitcoin_mode_controller import controller as bitcoin_modes

# Boot into Solo selection; selection is not a claim that mining has started.
bitcoin_modes.select("SOLO")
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
 if not isinstance(n,int) or not 1<=n<=256 or not C or any(not cl or any(type(x)is not int or x==0 or abs(x)>n for x in cl) for cl in C):raise ValueError("CNF schema invalid")
 r=random.Random(seed);P=[[bool(r.getrandbits(1)) for _ in range(n)] for _ in range(max(8,min(1024,popn)))]
 with lock:S.update(status="running",result="UNKNOWN",formula=f,variables=n,generation=0,evaluations=0,best_score=0,proof=None,started=time.time())
 log("start",f"{n} variables, {len(C)} clauses")
 g=0
 while not stop.is_set() and g < 100:
  R=sorted(((sum(any(a[abs(x)-1]==(x>0) for x in cl) for cl in C),a) for a in P),key=lambda z:z[0],reverse=True);best,a=R[0]
  with lock:S.update(generation=g,evaluations=S["evaluations"]+len(P),best_score=best)
  if verify(C,a):
   cert={"type":"SAT_WITNESS","assignment":[int(x) for x in a],"cnf_sha256":digest(f),"independently_verified":True}
   with lock:S.update(status="complete",result="SAT",proof=cert,finished=time.time())
   log("verified",cert);return
  elites=[x[:] for _,x in R[:max(2,len(P)//8)]];N=elites[:]
  while len(N)<len(P):
   child=r.choice(R[:max(2,len(P)//2)])[1][:];q=r.choice(R[:max(2,len(P)//2)])[1]
   if r.random()<.45:
    cut=r.randrange(n);child[cut:]=q[cut:]
   for i in r.sample(range(n),min(n,max(1,int(n*(.01+.12/(1+g//20)))))):child[i]=not child[i]
   N.append(child)
  P=N;g+=1
  if g%25==0:log("generation",f"{g} best={best}/{len(C)}")
 if not stop.is_set():
  with lock:S.update(status="incomplete",result="UNKNOWN",proof=None,finished=time.time())
  log("unknown","population budget ended; exhaustive fallback disabled")
 with lock:S.update(status="stopped",result="UNKNOWN",finished=time.time())
 log("stop","interrupted; UNKNOWN")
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
  if p=="/api/autonomous/status":return self.sendj(autonomy_campaign.snapshot())
  if p=="/api/engine/status":return self.sendj(ashlynn_engine.snapshot())
  if p=="/api/bitcoin/status":return self.sendj(bitcoin_modes.snapshot())
  if p=="/api/lean/status":return self.sendj(lean_pool.snapshot())
  if p=="/api/tasks":return self.sendj(["M-311 Boolean population","independent verifier","Merkle-rooted proof campaign","Bitcoin proof obligations"])
  if p=="/api/proofs":
   with lock:return self.sendj(S["proof"])
  if p=="/api/logs":
   with sqlite3.connect(DB) as c:c.execute("create table if not exists events(ts real,kind text,msg text)");rows=c.execute("select ts,kind,msg from events order by ts desc limit 150").fetchall()
   return self.sendj(rows)
  return self.sendj({"error":"not found"},404)
 def do_POST(self):
  global worker
  p=self.path;d=json.loads(self.rfile.read(int(self.headers.get("Content-Length",0))) or b"{}")
  if p=="/api/bitcoin/mode":
   try:return self.sendj(bitcoin_modes.select(d.get("mode","")))
   except ValueError as e:return self.sendj({"error":str(e)},400)
  if p=="/api/bitcoin/preflight":
   try:
    result=bitcoin_modes.preflight(d.get("mode"))
    return self.sendj({"mode":result.mode,"status":result.status,"checks":result.checks,"blockers":list(result.blockers)})
   except ValueError as e:return self.sendj({"error":str(e)},400)
  if p=="/api/bitcoin/stop":return self.sendj(bitcoin_modes.stop())
  if p=="/api/bitcoin/start":
   try:
    result=bitcoin_modes.preflight(d.get("mode"))
    return self.sendj({"accepted":False,"status":result.status,"checks":result.checks,"blockers":list(result.blockers),"note":"Preflight only; no ASIC worker is started by this API."},409)
   except ValueError as e:return self.sendj({"error":str(e)},400)
  if p=="/api/bitcoin/inspect":
   try:
    payout=d.get("payout_address") or os.environ.get("ASHLYNN_BTC_ADDRESS","bc1q97zwu5tfzfz9e6c3jkjhecrcrp5cec00slj6rp")
    header_hex=d.get("header_hex") or ""
    block_hex=d.get("block_hex") or ""
    header=bytes.fromhex(header_hex) if header_hex else None
    block=bytes.fromhex(block_hex) if block_hex else None
    txids=d.get("transaction_ids",[])
    if not isinstance(txids,list) or any(not isinstance(x,str) for x in txids):
     return self.sendj({"error":"transaction_ids must be an array of full hex strings"},400)
    report=full_broadcast_report(
     mode=d.get("mode","SOLO"),payout_address=payout,
     header_bytes=header,block_bytes=block,
     coinbase_value_sats=d.get("coinbase_value_sats"),
     transaction_ids=txids,
    )
    return self.sendj(report)
   except (ValueError,TypeError) as e:return self.sendj({"error":str(e)},400)
  if p=="/api/engine/start":return self.sendj(ashlynn_engine.start())
  if p=="/api/engine/stop":return self.sendj(ashlynn_engine.stop())
  if p=="/api/engine/volume":
   try:return self.sendj(ashlynn_engine.set_volume(d.get("direction","")))
   except ValueError as e:return self.sendj({"error":str(e)},400)
  if p=="/api/engine/governor":
   try:return self.sendj(ashlynn_engine.set_governor(d.get("block")))
   except ValueError as e:return self.sendj({"error":str(e)},400)
  if p=="/api/autonomous/start":
   ok=autonomy_campaign.start(d.get("formula"),d.get("resume",False));return self.sendj({"accepted":ok,"status":autonomy_campaign.snapshot()},200 if ok else 409)
  if p=="/api/autonomous/stop":
   autonomy_campaign.stop();return self.sendj({"accepted":True,"status":autonomy_campaign.snapshot()})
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
if __name__=="__main__":print("http://127.0.0.1:8787");ThreadingHTTPServer(("0.0.0.0",8787),H).serve_forever()
