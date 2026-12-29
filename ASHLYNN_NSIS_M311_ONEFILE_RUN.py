#!/usr/bin/env python3
"""
ASHLYNN NSIS / M-311 — ONE-FILE RUNNER
Run this single file. No other project files, packages, credentials, ASICs,
Bitcoin Core node, pool account, or manual code edits are required.

This performs offline integrity checks only. It does NOT claim to run the
missing source-backed M-311 Newton Rotor engine or solve arbitrary SAT in
polynomial time. It never substitutes exhaustive assignment enumeration or
CPU nonce scanning.
"""
from __future__ import annotations
import hashlib
import json
import sys
from datetime import datetime, timezone

APP = "ASHLYNN NSIS / M-311 ONE-FILE RUNNER"

def sha256d(data: bytes) -> bytes:
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()

def encode_header(header: bytes) -> tuple[tuple[bool, ...], ...]:
    if len(header) != 80:
        raise ValueError("Bitcoin header must be exactly 80 bytes")
    fields = ((0,4),(4,32),(36,32),(68,4),(72,4),(76,4))
    return tuple(
        tuple(bool((byte >> bit) & 1)
              for byte in header[offset:offset+width]
              for bit in range(7,-1,-1))
        for offset,width in fields
    )

def decode_header(chunks) -> bytes:
    expected = (32,256,256,32,32,32)
    if len(chunks) != 6 or tuple(map(len,chunks)) != expected:
        raise ValueError("Invalid six-field Boolean header shape")
    out = bytearray()
    for chunk in chunks:
        if any(type(bit) is not bool for bit in chunk):
            raise TypeError("Header coordinates must be Boolean")
        for i in range(0,len(chunk),8):
            value = 0
            for bit in chunk[i:i+8]:
                value = (value << 1) | int(bit)
            out.append(value)
    return bytes(out)

def run_checks():
    checks = []
    def record(name, passed, detail):
        checks.append({"check":name,"result":"PASS" if passed else "FAIL","detail":detail})
        print(("PASS" if passed else "FAIL") + " — " + name + ": " + detail, flush=True)
        if not passed:
            raise RuntimeError(name + " failed")

    abc = hashlib.sha256(b"abc").hexdigest()
    record("SHA-256 known vector",
           abc == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
           "standard abc digest matches")

    genesis = bytes.fromhex(
        "01000000" + "00"*32 +
        "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a" +
        "29ab5f49" + "ffff001d" + "1dac2b7c")
    digest = sha256d(genesis)[::-1].hex()
    record("Bitcoin genesis SHA256d",
           digest == "000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f",
           "genesis header digest independently matches Bitcoin reference")

    chunks = encode_header(genesis)
    shape = tuple(map(len,chunks))
    record("640-coordinate Boolean encoding",
           shape == (32,256,256,32,32,32) and sum(shape) == 640,
           "six typed fields; 640 Boolean coordinates")

    record("Boolean header round-trip",
           decode_header(chunks) == genesis,
           "decode(encode(header)) reproduces all 80 original bytes")

    pool = {"protocol":"SV1","lane":"POOL","worker":"pool.worker"}
    solo = {"protocol":"SV1","lane":"SOLO","worker":"solo.worker"}
    record("Independent lane definitions",
           pool["lane"] != solo["lane"] and pool["worker"] != solo["worker"],
           "POOL and SOLO are separate lane identities; no ASIC was configured")

    print("\n" + APP)
    print("RESULT: all offline checks passed")
    print("M-311 engine: NOT CONNECTED — no solver run is claimed")
    print("ASICs/pools: NOT CONNECTED — no mining or device changes occurred")
    print("No exhaustive SAT enumeration; no CPU nonce scan.")
    print("UTC:", datetime.now(timezone.utc).isoformat())
    print("REPORT_JSON=" + json.dumps({"status":"offline_checks_passed",
          "checks":checks,"m311_engine":"not_connected",
          "asic_mining":"not_run"},sort_keys=True))
    return 0

if __name__ == "__main__":
    try:
        raise SystemExit(run_checks())
    except Exception as exc:
        print("RUN FAILED:", str(exc), file=sys.stderr, flush=True)
        raise SystemExit(1)
