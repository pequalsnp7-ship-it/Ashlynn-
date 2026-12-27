"""Persistent 1,000-lane logical control plane for Ashlynn M-311.

Lanes are durable task partitions, not 1,000 OS processes. A bounded dispatcher
can assign runnable work to a small worker pool; Lean builds remain serialized
by task_workspaces.BUILD_LOCK until isolated build directories are configured.
"""
from __future__ import annotations

import json
import os
import sqlite3
import threading
import time
from pathlib import Path

LANE_COUNT = 1000
DEFAULT_WORKERS = max(1, min(32, os.cpu_count() or 4))
DB_PATH = os.environ.get("M311_LANE_DB", str(Path(__file__).with_name("lanes.sqlite3")))
_LOCK = threading.RLock()

DOMAINS = (
    ("boolean-cube", "Boolean Cube", "CNF shard, Boolean encoding, witness/readout contract"),
    ("plucker", "Plücker / Grassmannian", "Rational coordinate shard and Klein-quadric invariant"),
    ("iho-rotor", "IHO / Newton Rotor", "Cayley update shard and geometric invariant"),
    ("seb", "SEB Bridge", "Information-flow shard and transition contract"),
    ("unsat", "UNSAT Certificates", "Resolution representation and independent-check shard"),
    ("bitcoin", "Bitcoin Bridge", "Header/SHA-256d integration shard"),
)


def _connect():
    con = sqlite3.connect(DB_PATH, timeout=30)
    con.row_factory = sqlite3.Row
    con.execute("""CREATE TABLE IF NOT EXISTS lanes (
        lane_id TEXT PRIMARY KEY, lane_index INTEGER NOT NULL UNIQUE,
        domain TEXT NOT NULL, title TEXT NOT NULL, task TEXT NOT NULL,
        shard INTEGER NOT NULL, status TEXT NOT NULL, worker_id TEXT,
        checkpoint TEXT NOT NULL DEFAULT '{}', counters TEXT NOT NULL DEFAULT '{}',
        updated REAL NOT NULL, started REAL, finished REAL, error TEXT
    )""")
    con.execute("""CREATE TABLE IF NOT EXISTS lane_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT, lane_id TEXT NOT NULL,
        ts REAL NOT NULL, kind TEXT NOT NULL, message TEXT NOT NULL
    )""")
    # Idempotent bootstrap: never reset a lane's progress on service restart.
    existing = con.execute("SELECT COUNT(*) FROM lanes").fetchone()[0]
    if existing < LANE_COUNT:
        for i in range(LANE_COUNT):
            domain, title, task = DOMAINS[i % len(DOMAINS)]
            con.execute(
                "INSERT OR IGNORE INTO lanes "
                "(lane_id,lane_index,domain,title,task,shard,status,updated) "
                "VALUES (?,?,?,?,?,?,?,?)",
                (f"lane-{i:04d}", i, domain, title,
                 f"{task}; partition {i // len(DOMAINS):03d}",
                 i // len(DOMAINS), "idle", time.time()))
        con.commit()
    return con


def _event(con, lane_id, kind, message):
    con.execute("INSERT INTO lane_events(lane_id,ts,kind,message) VALUES(?,?,?,?)",
                (lane_id, time.time(), kind, str(message)))


def snapshot(offset=0, limit=50, status=None, domain=None):
    offset = max(0, int(offset))
    limit = max(1, min(100, int(limit)))
    clauses, args = [], []
    if status and status != "all":
        clauses.append("status=?"); args.append(status)
    if domain and domain != "all":
        clauses.append("domain=?"); args.append(domain)
    where = (" WHERE " + " AND ".join(clauses)) if clauses else ""
    with _LOCK, _connect() as con:
        totals = {r["status"]: r["n"] for r in con.execute(
            "SELECT status,COUNT(*) n FROM lanes GROUP BY status")}
        total = con.execute("SELECT COUNT(*) FROM lanes" + where, args).fetchone()[0]
        rows = con.execute("SELECT * FROM lanes" + where +
                           " ORDER BY lane_index LIMIT ? OFFSET ?",
                           args + [limit, offset]).fetchall()
        events = con.execute(
            "SELECT lane_id,ts,kind,message FROM lane_events ORDER BY id DESC LIMIT 30"
        ).fetchall()
    return {
        "lane_count": LANE_COUNT, "worker_limit": DEFAULT_WORKERS,
        "totals": totals, "total_filtered": total, "offset": offset, "limit": limit,
        "domains": [{"id": d[0], "title": d[1]} for d in DOMAINS],
        "lanes": [dict(r, checkpoint=json.loads(r["checkpoint"]),
                       counters=json.loads(r["counters"])) for r in rows],
        "events": [dict(r) for r in events],
    }


def set_lane(lane_id, action, payload=None):
    payload = payload or {}
    with _LOCK, _connect() as con:
        row = con.execute("SELECT * FROM lanes WHERE lane_id=?", (lane_id,)).fetchone()
        if row is None:
            raise KeyError("Unknown lane")
        now = time.time()
        if action == "start":
            if row["status"] == "running":
                return {"accepted": False, "lane": dict(row)}
            con.execute("UPDATE lanes SET status='queued',worker_id=NULL,started=?,finished=NULL,error=NULL,updated=? WHERE lane_id=?",
                        (now, now, lane_id))
            _event(con, lane_id, "queued", "Lane queued for bounded worker dispatch.")
        elif action == "stop":
            if row["status"] not in ("running", "leased", "queued"):
                return {"accepted": False, "lane": dict(row)}
            con.execute("UPDATE lanes SET status='stopped',worker_id=NULL,finished=?,updated=? WHERE lane_id=?",
                        (now, now, lane_id))
            _event(con, lane_id, "stopped", "Lane paused; checkpoint retained.")
        elif action == "checkpoint":
            checkpoint = payload.get("checkpoint", {})
            counters = payload.get("counters", {})
            con.execute("UPDATE lanes SET checkpoint=?,counters=?,updated=? WHERE lane_id=?",
                        (json.dumps(checkpoint), json.dumps(counters), now, lane_id))
            _event(con, lane_id, "checkpoint", "Checkpoint updated.")
        elif action == "assign":
            domain = payload.get("domain")
            match = next((d for d in DOMAINS if d[0] == domain), None)
            if not match:
                raise ValueError("Unknown task domain")
            if row["status"] == "running":
                raise ValueError("Stop a running lane before reassigning it")
            con.execute("UPDATE lanes SET domain=?,title=?,task=?,status='idle',worker_id=NULL,updated=? WHERE lane_id=?",
                        (match[0], match[1], payload.get("task", match[2]), now, lane_id))
            _event(con, lane_id, "assigned", f"Assigned task domain: {match[1]}")
        else:
            raise ValueError("Unsupported lane action")
        con.commit()
        updated = con.execute("SELECT * FROM lanes WHERE lane_id=?", (lane_id,)).fetchone()
    return {"accepted": True, "lane": dict(updated)}


def dispatch(worker_limit=None):
    """Atomically lease queued lanes up to the bounded logical worker limit.

    This records scheduler assignments only. A worker must claim a lease and
    execute a domain-specific task before a lane may be marked complete.
    """
    cap = max(1, min(DEFAULT_WORKERS, int(worker_limit or DEFAULT_WORKERS)))
    with _LOCK, _connect() as con:
        active = con.execute("SELECT COUNT(*) FROM lanes WHERE status IN ('running','leased')").fetchone()[0]
        slots = max(0, cap - active)
        rows = con.execute("SELECT lane_id FROM lanes WHERE status='queued' ORDER BY lane_index LIMIT ?",
                           (slots,)).fetchall()
        for row in rows:
            lid = row["lane_id"]
            con.execute("UPDATE lanes SET status='leased',worker_id=?,updated=? WHERE lane_id=? AND status='queued'",
                        (f"m311-worker-{active + 1}", time.time(), lid))
            _event(con, lid, "leased", "Assigned to bounded worker pool.")
        con.commit()
        return {"leased": [r["lane_id"] for r in rows], "active": active + len(rows),
                "worker_limit": cap}


def claim_next(worker_id):
    """Atomically claim one queued/leased lane for an actual executor."""
    with _LOCK, _connect() as con:
        row = con.execute(
            "SELECT * FROM lanes WHERE status IN ('queued','leased') ORDER BY lane_index LIMIT 1"
        ).fetchone()
        if row is None:
            return None
        now = time.time()
        con.execute(
            "UPDATE lanes SET status='running',worker_id=?,started=COALESCE(started,?),updated=? WHERE lane_id=?",
            (worker_id, now, now, row["lane_id"]))
        _event(con, row["lane_id"], "running", f"Execution started by {worker_id}.")
        con.commit()
        out = con.execute("SELECT * FROM lanes WHERE lane_id=?", (row["lane_id"],)).fetchone()
        return dict(out)


def finish_lane(lane_id, status, checkpoint=None, error=None):
    if status not in ("complete", "failed", "environment_blocked", "stopped"):
        raise ValueError("Invalid terminal lane status")
    with _LOCK, _connect() as con:
        now = time.time()
        con.execute(
            "UPDATE lanes SET status=?,checkpoint=COALESCE(?,checkpoint),error=?,finished=?,updated=?,worker_id=NULL WHERE lane_id=?",
            (status, json.dumps(checkpoint) if checkpoint is not None else None,
             error, now, now, lane_id))
        _event(con, lane_id, status, error or "Execution finished.")
        con.commit()
