#!/usr/bin/env python3
"""
ASHLYNN NSIS / M-311 — CKPool Solo Stratum V1 mainnet client.
Python 3.10+, standard library only.

This submits Stratum shares to CKPool. CKPool submits a block if a submitted
share also meets the Bitcoin network target. A pool-accepted share is NOT
necessarily a block. This client never changes Bitcoin consensus.

M-311 role: deterministic, target-blind nonce-lane allocation and telemetry.
Logical lanes are distributed across parallel CPU worker processes. No
polynomial-time or mining-speedup claim is made.
"""
import argparse
import hashlib
import json
import math
import os
import socket
import select
import struct
import sys
import threading
import time
from concurrent.futures import ProcessPoolExecutor
from decimal import Decimal

from M311_Bitcoin_Snap_Governor import (
    ThreeBlockGovernor, build_m311_snap, nonce_at_snap, BLOCK_SIZE,
    LOGICAL_AGENTS, TRANSITION_5E8, SNAP_REFERENCE, MINKOWSKI_SIGNATURE,
    EIGENVALUES, CLIFFORD_DIMENSION, self_test as m311_self_test,
)

MASK32 = 0xffffffff
DIFF1_TARGET = 0xffff << (8 * (0x1d - 3))


def sha256d(data: bytes) -> bytes:
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()


def compact_target(bits_hex: str) -> int:
    bits = int(bits_hex, 16)
    exponent, mantissa = bits >> 24, bits & 0x007fffff
    if bits & 0x00800000 or mantissa == 0:
        raise ValueError("invalid compact target")
    target = (mantissa << (8 * (exponent - 3)) if exponent >= 3
              else mantissa >> (8 * (3 - exponent)))
    if not 0 < target < (1 << 256):
        raise ValueError("compact target outside uint256")
    return target


def swap_words(data: bytes) -> bytes:
    if len(data) % 4:
        raise ValueError("word-swapped field length is not divisible by four")
    return b"".join(data[i:i+4][::-1] for i in range(0, len(data), 4))


def varint(n: int) -> bytes:
    if n < 0xfd:
        return bytes([n])
    if n <= 0xffff:
        return b"\xfd" + struct.pack("<H", n)
    if n <= MASK32:
        return b"\xfe" + struct.pack("<I", n)
    return b"\xff" + struct.pack("<Q", n)


def merkle_root(coinbase_txid: bytes, branches: list) -> bytes:
    root = coinbase_txid
    for branch_hex in branches:
        branch = bytes.fromhex(branch_hex)
        if len(branch) != 32:
            raise ValueError("invalid merkle branch element")
        root = sha256d(root + branch)
    return root


def build_header(job: dict, extranonce1: bytes, extranonce2: bytes,
                 ntime_hex: str, nonce: int) -> bytes:
    version = struct.pack("<I", int(job["version"], 16))
    prev = swap_words(bytes.fromhex(job["prevhash"]))
    coinbase = (bytes.fromhex(job["coinb1"]) + extranonce1 +
                extranonce2 + bytes.fromhex(job["coinb2"]))
    root = merkle_root(sha256d(coinbase), job["merkle_branch"])
    # Stratum V1 merkle root is converted to Bitcoin header byte order.
    ntime = struct.pack("<I", int(ntime_hex, 16))
    nbits = struct.pack("<I", int(job["nbits"], 16))
    return version + prev + root + ntime + nbits + struct.pack("<I", nonce)


def scan_agent_group(args):
    """Scan disjoint M-311 logical nonce lanes in one CPU worker process."""
    prefix, share_target, nonce_origin, base_offset, count, agent_count, lanes = args
    hits = []
    for lane in lanes:
        offset = lane
        while offset < count:
            nonce = nonce_at_snap(nonce_origin, base_offset + offset)
            digest = sha256d(prefix + struct.pack("<I", nonce))
            if int.from_bytes(digest, "little") <= share_target:
                hits.append((nonce, digest.hex()))
            offset += agent_count
    return hits


class Stratum:
    def __init__(self, host, port, user, password, timeout=30):
        self.host, self.port = host, port
        self.user, self.password = user, password
        self.timeout = timeout
        self.sock = None
        self.file = None
        self.next_id = 1
        self.pending = {}
        self.extranonce1 = b""
        self.extranonce2_size = 0
        self.difficulty = 1.0
        self.job = None
        self.ntime = None
        self.accepted = 0
        self.rejected = 0
        self.submitted = 0
        self.last_message = time.time()
        self.three_block_governor = ThreeBlockGovernor()

    def connect(self):
        self.sock = socket.create_connection((self.host, self.port), self.timeout)
        self.file = self.sock.makefile("rwb", buffering=0)
        result = self.request("mining.subscribe",
                              ["Ashlynn-NSIS-M311/1.0"])
        if not isinstance(result, list) or len(result) < 3:
            raise RuntimeError("Malformed mining.subscribe result: " + repr(result))
        self.extranonce1 = bytes.fromhex(result[1])
        self.extranonce2_size = int(result[2])
        if self.extranonce2_size < 0 or self.extranonce2_size > 16:
            raise RuntimeError("Unsupported extranonce2 size")
        result = self.request("mining.authorize", [self.user, self.password])
        if result is not True:
            raise RuntimeError("CKPool authorization failed: " + repr(result))
        print("Stratum authorized; extranonce2 bytes =", self.extranonce2_size,
              flush=True)

    def send(self, method, params, request_id=None):
        if request_id is None:
            request_id = self.next_id
            self.next_id += 1
        obj = {"id": request_id, "method": method, "params": params}
        self.file.write((json.dumps(obj, separators=(",", ":")) + "
").encode())
        self.last_message = time.time()
        return request_id

    def request(self, method, params):
        rid = self.send(method, params)
        deadline = time.time() + self.timeout
        while time.time() < deadline:
            msg = self.read_message()
            if msg is None:
                continue
            if msg.get("id") == rid:
                if msg.get("error"):
                    raise RuntimeError(method + " error: " + repr(msg["error"]))
                return msg.get("result")
            self.handle_message(msg)
        raise TimeoutError(method + " response timed out")

    def read_message(self):
        line = self.file.readline()
        if not line:
            raise ConnectionError("Stratum connection closed")
        try:
            msg = json.loads(line.decode("utf-8"))
        except Exception as exc:
            raise ValueError("invalid Stratum JSON: " + repr(exc))
        self.last_message = time.time()
        return msg

    def handle_message(self, msg):
        method, params = msg.get("method"), msg.get("params", [])
        if method == "mining.set_difficulty":
            self.difficulty = float(params[0])
            print("Pool share difficulty:", self.difficulty, flush=True)
        elif method == "mining.set_extranonce":
            self.extranonce1 = bytes.fromhex(params[0])
            self.extranonce2_size = int(params[1])
        elif method == "mining.notify":
            if len(params) < 9:
                raise ValueError("malformed mining.notify")
            self.job = {
                "job_id": params[0], "prevhash": params[1],
                "coinb1": params[2], "coinb2": params[3],
                "merkle_branch": params[4], "version": params[5],
                "nbits": params[6], "ntime": params[7],
                "clean": bool(params[8])
            }
            self.ntime = params[7]
            is_new_block = self.three_block_governor.observe(self.job, time.time())
            print("Three-block governor:", self.three_block_governor.depth,
                  "/3 templates; new block template=", is_new_block, flush=True)
            print("New job:", self.job["job_id"], "clean=",
                  self.job["clean"], "network target=",
                  hex(compact_target(self.job["nbits"])), flush=True)
        elif method == "client.show_message":
            print("Pool message:", params, flush=True)
        elif method == "mining.set_version_mask":
            # Version rolling is intentionally not enabled unless implemented
            # and independently tested; ignore the optional notification.
            pass

    def pump(self):
        msg = self.read_message()
        if msg.get("id") is not None:
            if msg.get("error"):
                print("Stratum response error:", msg["error"], flush=True)
            return
        self.handle_message(msg)

    def submit(self, job, extranonce1, extranonce2, ntime, nonce, digest,
               share_target, net_target):
        header = build_header(job, extranonce1, extranonce2, ntime, nonce)
        verified_digest = sha256d(header)
        if verified_digest != digest:
            raise RuntimeError("Independent SHA-256d recomputation disagreed with worker digest")
        if int.from_bytes(verified_digest, "little") > share_target:
            raise RuntimeError("Refusing to submit a header that misses the live share target")
        digest = verified_digest
        params = [self.user, job["job_id"], extranonce2.hex(),
                  ntime, "%08x" % nonce]
        self.submitted += 1
        rid = self.send("mining.submit", params)
        deadline = time.time() + self.timeout
        while time.time() < deadline:
            msg = self.read_message()
            if msg.get("id") == rid:
                if msg.get("result") is True:
                    self.accepted += 1
                    is_block = int.from_bytes(digest, "little") <= net_target
                    label = "NETWORK-TARGET BLOCK CANDIDATE" if is_block else "share"
                    print("POOL ACCEPTED", label, "job=", job["job_id"],
                          "nonce=%08x" % nonce, "accepted=", self.accepted,
                          flush=True)
                    return True
                self.rejected += 1
                print("POOL REJECTED:", msg.get("error"),
                      "rejected=", self.rejected, flush=True)
                return False
            if msg.get("method"):
                self.handle_message(msg)
        raise TimeoutError("mining.submit response timed out")


def partition_lanes(lane_count: int, worker_count: int) -> tuple[tuple[int, ...], ...]:
    """Assign every logical lane to exactly one CPU worker, without overlap."""
    if not 1 <= lane_count <= 1000:
        raise ValueError("lane_count must be in 1..1000")
    if worker_count < 1:
        raise ValueError("worker_count must be positive")
    groups = tuple(
        tuple(lane for lane in range(lane_count) if lane % worker_count == worker)
        for worker in range(worker_count)
    )
    flattened = [lane for group in groups for lane in group]
    if sorted(flattened) != list(range(lane_count)):
        raise AssertionError("lane partition lost or duplicated a logical lane")
    return groups


def mine_loop(client, lane_count, worker_count, max_runtime, max_hashes,
              report_every):
    start = time.time()
    total = 0
    extranonce_counter = 0
    last_job_id = None
    nonce_cursor = 0
    nonce_origin = 0
    snap_state = None
    last_snap_key = None
    lane_groups = partition_lanes(lane_count, worker_count)
    print("M-311 logical lanes:", lane_count,
          "| active CPU worker processes:", worker_count, flush=True)
    with ProcessPoolExecutor(max_workers=worker_count) as executor:
        while time.time() - start < max_runtime and total < max_hashes:
            if client.job is None:
                client.pump()
                continue
            job = client.job
            if job["job_id"] != last_job_id:
                last_job_id = job["job_id"]
                nonce_cursor = 0
                extranonce_counter = 0
            en2 = extranonce_counter.to_bytes(client.extranonce2_size, "big")
            snap_extranonce1 = client.extranonce1
            snap_key = (job["job_id"], job["prevhash"], snap_extranonce1, en2)
            if snap_key != last_snap_key:
                snap_state = build_m311_snap(job, snap_extranonce1, en2, cycle=64)
                nonce_origin = snap_state.nonce_origin
                last_snap_key = snap_key
                print("M-311 SNAP step=64 cycle=59..63 channel=37",
                      "frequency=", float(snap_state.frequency),
                      "mode=", snap_state.mode,
                      "multiplier=", float(snap_state.multiplier),
                      "NewtonRotor_plane=", snap_state.rotor_plane,
                      "rotor_angle_pi=", float(snap_state.rotor_angle_pi_fraction),
                      "hysteresis=0.05 IHO=", float(snap_state.iho_coordinate),
                      "IHO_q=", float(snap_state.iho_coordinate),
                      "Plucker=", float(snap_state.plucker_coordinate),
                      "H_topo_ref=0.8935 PluckerResidual=", snap_state.plucker_residual,
                      "SEB_transition=588.8 5e8_marker=", TRANSITION_5E8,
                      "snap_reference=", float(SNAP_REFERENCE),
                      "nonce_origin=%08x" % nonce_origin,
                      "T256=", len(snap_state.phases),
                      "Cl(3,1,1)_dimension=", CLIFFORD_DIMENSION,
                      "Minkowski=", MINKOWSKI_SIGNATURE,
                      "eigenvalues=", tuple(float(x) for x in EIGENVALUES),
                      "logical_agents=", LOGICAL_AGENTS, "(mapping scale only)",
                      flush=True)
            network_target = compact_target(job["nbits"])
            job_difficulty = client.difficulty
            if not math.isfinite(job_difficulty) or job_difficulty <= 0:
                raise RuntimeError("Pool supplied invalid share difficulty")
            share_target = min((1 << 256) - 1,
                               int(Decimal(DIFF1_TARGET) /
                                   Decimal(str(job_difficulty))))
            prefix = build_header(job, snap_extranonce1, en2,
                                  job["ntime"], 0)[:76]
            batch_limit = min(lane_count * 128, BLOCK_SIZE)
            count = min(batch_limit, (1 << 32) - nonce_cursor,
                        max_hashes - total)
            tasks = [
                (prefix, share_target, nonce_origin, nonce_cursor, count, lane_count, lanes)
                for lanes in lane_groups
            ]
            results = list(executor.map(scan_agent_group, tasks))
            total += count
            # Drain queued pool notifications before submitting any old-job hit.
            while True:
                readable, _, _ = select.select([client.sock], [], [], 0)
                if not readable:
                    break
                client.pump()
            if client.job is not job or client.difficulty != job_difficulty:
                continue
            for hits in results:
                for nonce, digest_hex in hits:
                    digest = bytes.fromhex(digest_hex)
                    if client.job is not job or client.extranonce1 != snap_extranonce1:
                        continue
                    client.submit(job, snap_extranonce1, en2, job["ntime"], nonce,
                                  digest, share_target, network_target)
            elapsed = max(time.time() - start, 1e-9)
            if total and total % report_every < batch_limit:
                print("TELEMETRY hashes=", total, "H/s=", round(total/elapsed, 2),
                      "pool_accepted=", client.accepted,
                      "pool_rejected=", client.rejected,
                      "elapsed_s=", round(elapsed, 1), flush=True)
            nonce_cursor += count
            readable, _, _ = select.select([client.sock], [], [], 0)
            if readable:
                client.pump()
            if client.job is not None and client.job["job_id"] != last_job_id:
                continue
            if nonce_cursor >= (1 << 32):
                print("Nonce domain exhausted; rotating extranonce2.", flush=True)
                extranonce_counter += 1
                if extranonce_counter >= (1 << (8 * client.extranonce2_size)):
                    extranonce_counter = 0
                nonce_cursor = 0
                en2 = extranonce_counter.to_bytes(client.extranonce2_size, "big")
                snap_extranonce1 = client.extranonce1
                snap_state = build_m311_snap(job, snap_extranonce1, en2, cycle=64)
                nonce_origin = snap_state.nonce_origin
                last_snap_key = (job["job_id"], job["prevhash"], snap_extranonce1, en2)
    elapsed = max(time.time() - start, 1e-9)
    print("STOP hashes=", total, "H/s=", round(total/elapsed, 2),
          "pool_accepted=", client.accepted,
          "pool_rejected=", client.rejected,
          "submissions=", client.submitted, flush=True)

def main():
    ap = argparse.ArgumentParser(description="CKPool Solo mainnet Stratum V1 client")
    ap.add_argument("--host", default="stratum.ckpool.org")
    ap.add_argument("--port", type=int, default=3333)
    ap.add_argument("--user", default="bc1q97zwu5tfzfz9e6c3jkjhecrcrp5cec00slj6rp.dylan1")
    ap.add_argument("--password", default="x")
    ap.add_argument("--agents", type=int, default=100,
                    help="1..1000 logical nonce lanes (default: all 100 Ashlynn lanes)")
    ap.add_argument("--workers", type=int, default=min(8, os.cpu_count() or 1),
                    help="parallel CPU worker processes (default: up to 8)")
    ap.add_argument("--self-test", action="store_true",
                    help="run local M-311 startup checks without connecting to a pool")
    ap.add_argument("--seconds", type=int, default=300)
    ap.add_argument("--max-hashes", type=int, default=1000000)
    ap.add_argument("--report-every", type=int, default=5000)
    args = ap.parse_args()
    if not 1 <= args.agents <= 1000:
        ap.error("--agents must be between 1 and 1000")
    if not 1 <= args.workers <= (os.cpu_count() or 1):
        ap.error("--workers must be between 1 and detected CPU count")
    if args.seconds <= 0 or args.max_hashes <= 0 or args.report_every <= 0:
        ap.error("runtime, hash cap and report interval must be positive")
    if args.self_test:
        m311_self_test()
        lane_groups = partition_lanes(100, min(8, os.cpu_count() or 1))
        lane_results = [
            scan_agent_group((bytes(76), (1 << 256) - 1, 0xfffffffc,
                              0, 1009, 100, group))
            for group in lane_groups
        ]
        lane_hits = [nonce for group in lane_results for nonce, _ in group]
        expected_hits = [nonce_at_snap(0xfffffffc, i) for i in range(1009)]
        if sorted(lane_hits) != sorted(expected_hits) or len(lane_hits) != len(set(lane_hits)):
            raise AssertionError("100-lane coverage failed: missing or duplicate nonce offsets")
        sample_job = {
            "job_id": "startup-self-test", "prevhash": "00" * 32,
            "version": "20000000", "nbits": "1d00ffff", "ntime": "65a00000",
        }
        sample_snap = build_m311_snap(sample_job, b"\x01", b"\x00\x00", cycle=64)
        print("MINER STARTUP SELF-TEST PASS",
              "step=", sample_snap.snap_step,
              "frequency=", str(sample_snap.frequency),
              "mode=", sample_snap.mode,
              "IHO=", str(sample_snap.iho_coordinate),
              "nonce_origin=%08x" % sample_snap.nonce_origin,
              "Plucker_residual=", sample_snap.plucker_residual,
              "100_LANES=PASS",
              "lane_coverage=1009/1009",
              "worker_groups=", len(lane_groups),
              flush=True)
        return
    print("Connecting to CKPool Solo mainnet:", args.host, args.port,
          "payout identity:", args.user.split(".", 1)[0], flush=True)
    print("WARNING: pool share acceptance is not proof that a block was found.",
          flush=True)
    client = Stratum(args.host, args.port, args.user, args.password)
    client.extranonce1 = None
    client.extranonce2_size = None
    client.connect()
    try:
        mine_loop(client, args.agents, args.workers, args.seconds,
                  args.max_hashes, args.report_every)
    finally:
        try:
            client.file.close()
            client.sock.close()
        except Exception:
            pass


if __name__ == "__main__":
    main()
