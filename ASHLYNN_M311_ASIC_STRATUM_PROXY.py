#!/usr/bin/env python3
"""Transparent M-311 Stratum V1 proxy for SHA-256 ASIC miners.

ASIC firmware remains the hashing engine and nonce scheduler. This proxy relays
Stratum messages unchanged, observes the three most recent block templates,
computes M-311 snap telemetry per job, and independently prechecks standard
five-field mining.submit messages. The pool remains authoritative for shares.

Default bind is loopback. For a separate ASIC on the LAN, explicitly pass
--listen 0.0.0.0 and firewall the port to the miner's trusted LAN address.
"""
from __future__ import annotations

import argparse
from decimal import Decimal, InvalidOperation
import json
import socket
import socketserver
import ssl
import threading
import time

from M311_Bitcoin_Snap_Governor import ThreeBlockGovernor, build_m311_snap
from ASHLYNN_M311_CKPOOL_MAINNET_STRATUM import (
    DIFF1_TARGET, build_header, compact_target, sha256d,
)

MAX_JOB_CACHE = 16


def share_target_for_difficulty(difficulty) -> int:
    try:
        d = Decimal(str(difficulty))
    except (InvalidOperation, ValueError) as exc:
        raise ValueError("invalid pool difficulty") from exc
    if not d.is_finite() or d <= 0:
        raise ValueError("pool difficulty must be finite and positive")
    return min((1 << 256) - 1, int(Decimal(DIFF1_TARGET) / d))


def classify_header(header: bytes, share_target: int, network_target: int) -> dict:
    if len(header) != 80:
        raise ValueError("Bitcoin block header must be exactly 80 bytes")
    if not 0 < share_target < (1 << 256):
        raise ValueError("share target outside uint256")
    if not 0 < network_target < (1 << 256):
        raise ValueError("network target outside uint256")
    digest = sha256d(header)
    value = int.from_bytes(digest, "little")
    return {
        "digest": digest,
        "share_valid": value <= share_target,
        "network_target_candidate": value <= network_target,
        "hash_value": value,
    }


def _json_line(line: bytes):
    try:
        return json.loads(line.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError):
        return None


class ASICProxyHandler(socketserver.BaseRequestHandler):
    def handle(self):
        upstream = None
        downstream_file = self.request.makefile("rwb", buffering=0)
        upstream_file = None
        write_lock = threading.Lock()
        state_lock = threading.RLock()
        request_methods = {}
        jobs = {}
        extranonce1 = None
        extranonce2_size = None
        difficulty = Decimal("1")
        peer = "%s:%s" % self.client_address[:2]

        try:
            upstream = socket.create_connection(
                (self.server.upstream_host, self.server.upstream_port),
                timeout=self.server.connect_timeout,
            )
            if self.server.upstream_tls:
                context = ssl.create_default_context()
                upstream = context.wrap_socket(
                    upstream, server_hostname=self.server.upstream_host
                )
            upstream.settimeout(None)
            upstream_file = upstream.makefile("rwb", buffering=0)
            print("ASIC connected:", peer, "-> upstream",
                  self.server.upstream_host, self.server.upstream_port, flush=True)

            def send(destination, line):
                with write_lock:
                    destination.write(line)

            def from_asic():
                nonlocal difficulty
                while True:
                    line = downstream_file.readline()
                    if not line:
                        return
                    msg = _json_line(line)
                    if isinstance(msg, dict):
                        method = msg.get("method")
                        if method and msg.get("id") is not None:
                            with state_lock:
                                request_methods[str(msg["id"])] = method
                        if method == "mining.submit":
                            with state_lock:
                                ex1_snapshot = extranonce1
                                ex2_size_snapshot = extranonce2_size
                                difficulty_snapshot = difficulty
                            self.precheck_submit(
                                msg, jobs, ex1_snapshot, ex2_size_snapshot,
                                difficulty_snapshot, state_lock, peer,
                            )
                    send(upstream_file, line)

            def from_pool():
                nonlocal extranonce1, extranonce2_size, difficulty
                while True:
                    line = upstream_file.readline()
                    if not line:
                        return
                    msg = _json_line(line)
                    if isinstance(msg, dict):
                        method = msg.get("method")
                        params = msg.get("params", [])
                        if method == "mining.set_difficulty" and params:
                            try:
                                next_difficulty = Decimal(str(params[0]))
                                with state_lock:
                                    difficulty = next_difficulty
                                print("ASIC", peer, "pool difficulty=", difficulty,
                                      flush=True)
                            except InvalidOperation:
                                print("ASIC", peer, "invalid difficulty notification",
                                      flush=True)
                        elif method == "mining.set_extranonce" and len(params) >= 2:
                            next_extranonce1 = bytes.fromhex(params[0])
                            next_extranonce2_size = int(params[1])
                            if not 0 <= next_extranonce2_size <= 16:
                                raise ValueError("unsupported extranonce2 size")
                            with state_lock:
                                extranonce1 = next_extranonce1
                                extranonce2_size = next_extranonce2_size
                            print("ASIC", peer, "extranonce updated; ex2 bytes=",
                                  extranonce2_size, flush=True)
                        elif method == "mining.notify" and len(params) >= 9:
                            job = {
                                "job_id": params[0], "prevhash": params[1],
                                "coinb1": params[2], "coinb2": params[3],
                                "merkle_branch": params[4], "version": params[5],
                                "nbits": params[6], "ntime": params[7],
                                "clean": bool(params[8]),
                            }
                            with state_lock:
                                job["_extranonce1"] = extranonce1
                                job["_extranonce2_size"] = extranonce2_size
                                job["_difficulty"] = str(difficulty)
                                if job["clean"]:
                                    jobs.clear()
                                jobs[job["job_id"]] = job
                                while len(jobs) > MAX_JOB_CACHE:
                                    jobs.pop(next(iter(jobs)))
                            with self.server.governor_lock:
                                new_tip = self.server.governor.observe(job, time.time())
                                depth = self.server.governor.depth
                            with state_lock:
                                ex1_snapshot = extranonce1
                                ex2_size_snapshot = extranonce2_size
                            if ex1_snapshot is not None and ex2_size_snapshot is not None:
                                try:
                                    snap = build_m311_snap(
                                        job, ex1_snapshot, bytes(ex2_size_snapshot), cycle=64
                                    )
                                except (ValueError, AssertionError) as exc:
                                    print("ASIC", peer, "M-311 snap telemetry unavailable:", repr(exc),
                                          flush=True)
                                else:
                                    print(
                                    "M311 ASIC SNAP peer=", peer,
                                    "three_block_depth=", depth,
                                    "new_tip=", new_tip,
                                    "step=", snap.snap_step,
                                    "frequency=", float(snap.frequency),
                                    "mode=", snap.mode,
                                    "multiplier=", float(snap.multiplier),
                                    "rotor_plane=", snap.rotor_plane,
                                    "rotor_angle_pi=", str(snap.rotor_angle_pi_fraction),
                                    "IHO=", str(snap.iho_coordinate),
                                    "Plucker=", str(snap.plucker_coordinate),
                                    "Plucker_residual=", snap.plucker_residual,
                                    "nonce_origin_telemetry_only=%08x" % snap.nonce_origin,
                                    "snap_extranonce2_input=zeros_placeholder",
                                    "ASIC_nonce_scheduler=authoritative",
                                    flush=True,
                                )
                            print("ASIC", peer, "job=", job["job_id"],
                                  "clean=", job["clean"], "nbits=", job["nbits"],
                                  flush=True)
                        elif msg.get("id") is not None:
                            key = str(msg["id"])
                            with state_lock:
                                request_method = request_methods.pop(key, None)
                            if request_method == "mining.subscribe" and isinstance(
                                msg.get("result"), list
                            ) and len(msg["result"]) >= 3:
                                extranonce1 = bytes.fromhex(msg["result"][1])
                                extranonce2_size = int(msg["result"][2])
                                if not 0 <= extranonce2_size <= 16:
                                    raise ValueError("unsupported extranonce2 size")
                                print("ASIC", peer, "subscribed; ex2 bytes=",
                                      extranonce2_size, flush=True)
                    send(downstream_file, line)

            pool_thread = threading.Thread(target=from_pool, daemon=True)
            pool_thread.start()
            from_asic()
            pool_thread.join(timeout=2)
        except (OSError, ValueError, RuntimeError) as exc:
            print("ASIC proxy session ended:", peer, repr(exc), flush=True)
        finally:
            for stream in (downstream_file, upstream_file):
                if stream is not None:
                    try:
                        stream.close()
                    except OSError:
                        pass
            for sock in (self.request, upstream):
                if sock is not None:
                    try:
                        sock.shutdown(socket.SHUT_RDWR)
                    except OSError:
                        pass
                    try:
                        sock.close()
                    except OSError:
                        pass
            print("ASIC disconnected:", peer, flush=True)

    @staticmethod
    def precheck_submit(msg, jobs, extranonce1, extranonce2_size,
                        difficulty, state_lock, peer):
        params = msg.get("params", [])
        if not isinstance(params, list) or len(params) != 5:
            print("ASIC", peer, "share precheck=UNVERIFIED (nonstandard submit fields); relaying unchanged",
                  flush=True)
            return
        if extranonce1 is None or extranonce2_size is None:
            print("ASIC", peer, "share precheck=UNVERIFIED (subscription not captured); relaying unchanged",
                  flush=True)
            return
        _, job_id, ex2_hex, ntime, nonce_hex = params
        with state_lock:
            job = jobs.get(str(job_id))
        if job is None:
            print("ASIC", peer, "share precheck=UNVERIFIED (job not in cache); relaying unchanged",
                  flush=True)
            return
        # Difficulty and extranonce are captured per job so delayed shares are
        # checked against the exact Stratum context that created that work.
        extranonce1 = job.get("_extranonce1", extranonce1)
        extranonce2_size = job.get("_extranonce2_size", extranonce2_size)
        difficulty = job.get("_difficulty", str(difficulty))
        if extranonce1 is None or extranonce2_size is None:
            print("ASIC", peer, "share precheck=UNVERIFIED (job context incomplete); relaying unchanged",
                  flush=True)
            return
        try:
            ex2 = bytes.fromhex(ex2_hex)
            if len(ex2) != extranonce2_size:
                raise ValueError("extranonce2 length mismatch")
            nonce = int(nonce_hex, 16)
            if not 0 <= nonce <= 0xffffffff:
                raise ValueError("nonce outside uint32")
            header = build_header(job, extranonce1, ex2, str(ntime), nonce)
            share_target = share_target_for_difficulty(difficulty)
            network_target = compact_target(job["nbits"])
            result = classify_header(header, share_target, network_target)
            print(
                "ASIC", peer,
                "share precheck=", "PASS" if result["share_valid"] else "MISS",
                "network_target_candidate=", result["network_target_candidate"],
                "nonce=%08x" % nonce,
                "digest=", result["digest"].hex(),
                "(pool remains authoritative)",
                flush=True,
            )
        except (ValueError, KeyError, TypeError) as exc:
            print("ASIC", peer, "share precheck=UNVERIFIED", repr(exc),
                  "(relaying unchanged; pool remains authoritative)", flush=True)


class ASICProxyServer(socketserver.ThreadingTCPServer):
    allow_reuse_address = True
    daemon_threads = True

    def __init__(self, address, handler, upstream_host, upstream_port,
                 upstream_tls, connect_timeout):
        super().__init__(address, handler)
        self.upstream_host = upstream_host
        self.upstream_port = upstream_port
        self.upstream_tls = upstream_tls
        self.connect_timeout = connect_timeout
        self.governor = ThreeBlockGovernor()
        self.governor_lock = threading.Lock()


def main():
    parser = argparse.ArgumentParser(
        description="Transparent M-311 Stratum V1 proxy for SHA-256 ASIC miners"
    )
    parser.add_argument("--listen", default="127.0.0.1",
                        help="bind address; use 0.0.0.0 only on a trusted/firewalled LAN")
    parser.add_argument("--port", type=int, default=3334)
    parser.add_argument("--upstream", default="stratum.ckpool.org")
    parser.add_argument("--upstream-port", type=int, default=3333)
    parser.add_argument("--upstream-tls", action="store_true")
    parser.add_argument("--connect-timeout", type=int, default=20)
    args = parser.parse_args()
    if not 1 <= args.port <= 65535 or not 1 <= args.upstream_port <= 65535:
        parser.error("ports must be in 1..65535")
    if args.connect_timeout <= 0:
        parser.error("--connect-timeout must be positive")

    server = ASICProxyServer(
        (args.listen, args.port), ASICProxyHandler,
        args.upstream, args.upstream_port, args.upstream_tls, args.connect_timeout,
    )
    print("ASHLYNN M-311 ASIC Stratum proxy listening on",
          args.listen, args.port, flush=True)
    print("Upstream:", args.upstream, args.upstream_port,
          "TLS=", args.upstream_tls, flush=True)
    print("Configure each ASIC to use this proxy as its pool URL.",
          "Keep the bind address private to the miner LAN.", flush=True)
    print("M-311 controls template/snap telemetry; ASIC controls nonce scheduling.",
          "SHA-256d and pool share acceptance remain authoritative.", flush=True)
    try:
        server.serve_forever(poll_interval=0.5)
    except KeyboardInterrupt:
        print("Stopping ASIC proxy.", flush=True)
    finally:
        server.shutdown()
        server.server_close()


if __name__ == "__main__":
    main()
