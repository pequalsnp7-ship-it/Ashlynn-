"""Private invention record vault: encrypted payloads + append-only hash-chain events.
Run: VAULT_KEY=<Fernet key> uvicorn app:app --host 127.0.0.1 --port 8765
Generate key once with: python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
This is a local MVP, not a production filing/timestamping integration.
"""
import os, sqlite3, json, hashlib, uuid
from datetime import datetime, timezone
from pathlib import Path
from cryptography.fernet import Fernet
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

DB = Path(os.getenv("VAULT_DB", "vault.sqlite3"))
key = os.getenv("VAULT_KEY")
if not key:
    raise RuntimeError("Set VAULT_KEY from a securely stored Fernet key; never commit it.")
cipher = Fernet(key.encode())
app = FastAPI(title="Ashlynn Private Invention Vault", docs_url=None, redoc_url=None)

def db():
    c=sqlite3.connect(DB); c.execute("PRAGMA journal_mode=WAL")
    c.execute("CREATE TABLE IF NOT EXISTS records(id TEXT PRIMARY KEY, created TEXT, digest TEXT, ciphertext BLOB)")
    c.execute("CREATE TABLE IF NOT EXISTS events(seq INTEGER PRIMARY KEY AUTOINCREMENT, ts TEXT, record_id TEXT, event TEXT, payload TEXT, prev_hash TEXT, event_hash TEXT)")
    c.commit(); return c

class Disclosure(BaseModel):
    title: str = Field(min_length=1, max_length=300)
    body: str = Field(min_length=1, max_length=2000000)
    contributor_names: list[str] = Field(default_factory=list)
    tags: list[str] = Field(default_factory=list)

class Readiness(BaseModel):
    record_id: str
    evidence: dict[str, str] = Field(default_factory=dict)

def append_event(c, rid, event, payload):
    row=c.execute("SELECT event_hash FROM events ORDER BY seq DESC LIMIT 1").fetchone()
    prev=row[0] if row else "0"*64
    ts=datetime.now(timezone.utc).isoformat()
    canonical=json.dumps({"ts":ts,"record_id":rid,"event":event,"payload":payload,"prev_hash":prev},sort_keys=True,separators=(",",":"))
    eh=hashlib.sha256(canonical.encode()).hexdigest()
    c.execute("INSERT INTO events(ts,record_id,event,payload,prev_hash,event_hash) VALUES(?,?,?,?,?,?)",(ts,rid,event,json.dumps(payload,sort_keys=True),prev,eh))
    return eh

@app.get("/health")
def health():
    return {"status":"local-service-ready","external_integrations":"not-configured","filing":"manual approval required"}

@app.post("/disclosures")
def create_disclosure(d: Disclosure):
    rid=str(uuid.uuid4()); created=datetime.now(timezone.utc).isoformat()
    raw=d.model_dump_json().encode(); digest=hashlib.sha256(raw).hexdigest()
    enc=cipher.encrypt(raw)
    c=db()
    c.execute("INSERT INTO records VALUES(?,?,?,?)",(rid,created,digest,enc))
    append_event(c,rid,"DISCLOSURE_CREATED",{"digest":digest,"title":d.title,"tags":d.tags})
    c.commit(); c.close()
    return {"id":rid,"created_utc":created,"sha256":digest,"record_encrypted_at_rest":True,"blockchain_anchor":"not configured"}

@app.get("/disclosures/{rid}")
def read_disclosure(rid: str):
    c=db(); row=c.execute("SELECT created,digest,ciphertext FROM records WHERE id=?",(rid,)).fetchone(); c.close()
    if not row: raise HTTPException(404,"Record not found")
    try: payload=cipher.decrypt(row[2]).decode()
    except Exception: raise HTTPException(500,"Vault key invalid or ciphertext unavailable")
    if hashlib.sha256(payload.encode()).hexdigest()!=row[1]: raise HTTPException(500,"Integrity check failed")
    return {"id":rid,"created_utc":row[0],"sha256":row[1],"disclosure":json.loads(payload)}

@app.post("/manufacturing-readiness")
def manufacturing_readiness(r: Readiness):
    required=["bom","drawings","materials","supplier_origin","alternate_sources","testing","quality","safety_regulatory_review","cost_capacity"]
    missing=[x for x in required if not r.evidence.get(x,"").strip()]
    status="EVIDENCE-READY" if not missing else "INCOMPLETE"
    c=db()
    if not c.execute("SELECT 1 FROM records WHERE id=?",(r.record_id,)).fetchone(): c.close(); raise HTTPException(404,"Record not found")
    append_event(c,r.record_id,"READINESS_ASSESSMENT",{"status":status,"missing":missing,"evidence_keys":sorted(r.evidence)})
    c.commit(); c.close()
    return {"record_id":r.record_id,"status":status,"missing_evidence_fields":missing,"qualified":False,"review_required":True}

@app.get("/events/verify")
def verify_event_chain():
    c=db(); rows=c.execute("SELECT ts,record_id,event,payload,prev_hash,event_hash FROM events ORDER BY seq").fetchall(); c.close()
    prev="0"*64
    for ts,rid,event,payload,stored_prev,stored_hash in rows:
        if stored_prev!=prev: return {"valid":False,"reason":"previous hash mismatch"}
        canonical=json.dumps({"ts":ts,"record_id":rid,"event":event,"payload":json.loads(payload),"prev_hash":prev},sort_keys=True,separators=(",",":"))
        calc=hashlib.sha256(canonical.encode()).hexdigest()
        if calc!=stored_hash: return {"valid":False,"reason":"event hash mismatch"}
        prev=calc
    return {"valid":True,"events":len(rows),"head_hash":prev,"external_timestamp_anchor":"not configured"}
