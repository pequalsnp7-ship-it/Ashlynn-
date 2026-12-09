#!/usr/bin/env python3
"""
SPIDER FOUNDRY / ASHLYNN NSIS-M311 — REGTEST-ONLY GBT MINER
Python 3.10+, standard library only.

Safety: this executable refuses every chain except Bitcoin Core "regtest".
It submits complete blocks through submitblock and stops after five blocks
that the node reports accepted. It cannot be switched to mainnet by a flag.

M-311 feedback measures Boolean-header-state evaluation throughput and SHA256d
throughput separately. It adjusts nonce-batch scheduling granularity from the
measured Boolean-state rate. This changes work allocation cadence, NOT the
SHA256d function, target, probability per distinct hash, or consensus rules.
It does not claim a mining speedup.
"""
import argparse
import base64
import hashlib
import json
import os
import struct
import time
import urllib.error
import urllib.request

GOVERNOR_LIMIT = 5
NONCE_LIMIT = 1 << 32
MASK32 = 0xFFFFFFFF


def sha256d(data):
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()


def compact_target(bits_hex):
    bits = int(bits_hex, 16)
    exponent = bits >> 24
    mantissa = bits & 0x007FFFFF
    if bits & 0x00800000 or mantissa == 0:
        raise ValueError("negative or zero compact target")
    target = (mantissa << (8 * (exponent - 3))
              if exponent >= 3 else mantissa >> (8 * (3 - exponent)))
    if target <= 0 or target >= 1 << 256:
        raise ValueError("compact target outside uint256 range")
    return target


def varint(n):
    if n < 0xFD:
        return bytes([n])
    if n <= 0xFFFF:
        return b"\xfd" + struct.pack("<H", n)
    if n <= MASK32:
        return b"\xfe" + struct.pack("<I", n)
    return b"\xff" + struct.pack("<Q", n)


def push_data(data):
    n = len(data)
    if n < 76:
        return bytes([n]) + data
    if n <= 255:
        return b"\x4c" + bytes([n]) + data
    if n <= 65535:
        return b"\x4d" + struct.pack("<H", n) + data
    raise ValueError("coinbase push too large")


def script_number(n):
    if n == 0:
        return b""
    out = bytearray()
    while n:
        out.append(n & 0xFF)
        n >>= 8
    if out[-1] & 0x80:
        out.append(0)
    return bytes(out)


def merkle_root(internal_hashes):
    layer = list(internal_hashes)
    if not layer:
        return b"\x00" * 32
    while len(layer) > 1:
        if len(layer) & 1:
            layer.append(layer[-1])
        layer = [sha256d(layer[i] + layer[i + 1])
                 for i in range(0, len(layer), 2)]
    return layer[0]


def make_coinbase(height, value, payout_script, witness_commitment):
    # BIP34 height, unique extranonce and project tag.
    script_sig = (push_data(script_number(height)) +
                  push_data(os.urandom(8)) +
                  push_data(b"SPIDER-M311"))
    if not 2 <= len(script_sig) <= 100:
        raise ValueError("coinbase scriptSig violates consensus size bounds")
    txin = (b"\x00" * 32 + struct.pack("<I", 0xFFFFFFFF) +
            varint(len(script_sig)) + script_sig +
            struct.pack("<I", 0xFFFFFFFF))
    outputs = [struct.pack("<Q", value) +
               varint(len(payout_script)) + payout_script]
    if witness_commitment:
        outputs.append(struct.pack("<Q", 0) +
                       varint(len(witness_commitment)) + witness_commitment)
    outs = varint(len(outputs)) + b"".join(outputs)
    locktime = struct.pack("<I", 0)
    version = struct.pack("<I", 2)
    stripped = version + varint(1) + txin + outs + locktime
    txid = sha256d(stripped)
    if witness_commitment:
        # BIP141 coinbase witness: one 32-byte reserved value.
        full = (version + b"\x00\x01" + varint(1) + txin + outs +
                b"\x01\x20" + b"\x00" * 32 + locktime)
    else:
        full = stripped
    return full, txid


def boolean_state_metrics(header):
    """Evaluate the 640-bit serialized header as a Boolean state."""
    bits = [(byte >> bit) & 1 for byte in header for bit in range(8)]
    ones = sum(bits)
    transitions = sum(bits[i] != bits[i - 1] for i in range(1, len(bits)))
    # A deterministic scalar used only for scheduler feedback/logging.
    return ones, transitions


class M311FeedbackScheduler:
    """Measured feedback -> batch scheduling; never reads target or hash result."""
    def __init__(self):
        self.batch_size = 256
        self.boolean_ops_per_second = 0.0
        self.sha_hashes_per_second = 0.0
        self.epoch = 0

    def observe(self, boolean_elapsed, boolean_ops, hash_elapsed, hashes):
        self.boolean_ops_per_second = boolean_ops / max(boolean_elapsed, 1e-9)
        self.sha_hashes_per_second = hashes / max(hash_elapsed, 1e-9)
        # Adapt scheduling granularity to measured Boolean-state throughput.
        # This is a batching policy, not a claim that SHA hashes become faster.
        ratio = int(self.boolean_ops_per_second) // max(
            1, int(self.sha_hashes_per_second))
        proposed = 64 * max(1, min(1024, ratio))
        self.batch_size = max(64, min(65536, proposed))
        self.epoch += 1

    def next_batch(self, nonce, remaining):
        count = min(self.batch_size, remaining)
        return nonce, nonce + count


def rpc_call(url, auth, method, params):
    body = json.dumps({"jsonrpc": "2.0", "id": "spider-m311",
                       "method": method, "params": params}).encode()
    req = urllib.request.Request(url, body, {"Content-Type": "application/json"})
    req.add_header("Authorization", "Basic " + base64.b64encode(
        (auth[0] + ":" + auth[1]).encode()).decode())
    try:
        with urllib.request.urlopen(req, timeout=90) as response:
            obj = json.loads(response.read().decode())
    except urllib.error.HTTPError as exc:
        raise RuntimeError("RPC HTTP %s: %s" %
                           (exc.code, exc.read().decode(errors="replace")))
    if obj.get("error") is not None:
        raise RuntimeError("RPC %s: %s" % (method, obj["error"]))
    return obj.get("result")


def load_auth(cookie_path, user, password):
    if cookie_path:
        with open(os.path.expanduser(cookie_path), "r", encoding="utf-8") as f:
            value = f.read().strip()
        if ":" not in value:
            raise ValueError("Malformed Bitcoin Core cookie file")
        return tuple(value.split(":", 1))
    if user and password:
        return user, password
    raise ValueError("Use --cookie or both --rpcuser and --rpcpassword")


def build_block(template, payout_script, nonce, scheduler):
    txs = template["transactions"]
    commitment_hex = template.get("default_witness_commitment", "")
    commitment = bytes.fromhex(commitment_hex) if commitment_hex else b""
    coinbase, coinbase_txid = make_coinbase(
        template["height"], template["coinbasevalue"],
        payout_script, commitment)
    # Bitcoin merkle trees consume internal uint256 byte order, not txid display order.
    txids = [coinbase_txid[::-1]]
    txids.extend(bytes.fromhex(tx["txid"])[::-1] for tx in txs)
    root = merkle_root(txids)
    target = compact_target(template["bits"])
    prev = bytes.fromhex(template["previousblockhash"])[::-1]
    version = int(template["version"])
    block_time = int(template["curtime"])
    bits_le = bytes.fromhex(template["bits"])[::-1]
    tx_data = [bytes.fromhex(tx["data"]) for tx in txs]
    tx_count = 1 + len(tx_data)

    nonce_cursor = nonce
    total_hashes = 0
    window_hashes = 0
    bool_ops = 0
    bool_elapsed = 0.0
    hash_elapsed = 0.0
    while nonce_cursor < NONCE_LIMIT:
        start, end = scheduler.next_batch(nonce_cursor, NONCE_LIMIT - nonce_cursor)
        for n in range(start, end):
            header = (struct.pack("<I", version) + prev + root +
                      struct.pack("<I", block_time) + bits_le +
                      struct.pack("<I", n))
            t0 = time.perf_counter()
            ones, transitions = boolean_state_metrics(header)
            bool_elapsed += time.perf_counter() - t0
            bool_ops += 640 + 639
            t1 = time.perf_counter()
            digest = sha256d(header)
            hash_elapsed += time.perf_counter() - t1
            total_hashes += 1
            window_hashes += 1
            if int.from_bytes(digest, "little") <= target:
                block = (header + varint(tx_count) + coinbase +
                         b"".join(tx_data))
                scheduler.observe(bool_elapsed, bool_ops, hash_elapsed,
                                  window_hashes)
                return block, n, total_hashes, ones, transitions
        nonce_cursor = end
        # Periodic feedback update: same consensus work, new batch cadence.
        if window_hashes >= 4096:
            scheduler.observe(bool_elapsed, bool_ops, hash_elapsed,
                              window_hashes)
            window_hashes = 0
            bool_ops = 0
            bool_elapsed = 0.0
            hash_elapsed = 0.0
    return None, None, total_hashes, None, None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--rpcurl", default="http://127.0.0.1:18443/")
    ap.add_argument("--cookie", default="~/.bitcoin/regtest/.cookie")
    ap.add_argument("--rpcuser")
    ap.add_argument("--rpcpassword")
    ap.add_argument("--payout-script", default="51",
                    help="hex scriptPubKey; default OP_TRUE for regtest only")
    args = ap.parse_args()

    auth = load_auth(args.cookie, args.rpcuser, args.rpcpassword)
    payout = bytes.fromhex(args.payout_script)
    if not payout:
        raise SystemExit("payout script cannot be empty")

    chain = rpc_call(args.rpcurl, auth, "getblockchaininfo", [])["chain"]
    if chain != "regtest":
        raise SystemExit("SAFETY STOP: this bridge runs on regtest only; chain=" + chain)
    print("REGTEST CONFIRMED. Mainnet is hard-disabled.")
    print("Five-accepted-block governor active.")

    scheduler = M311FeedbackScheduler()
    accepted = 0
    total_hashes = 0
    while accepted < GOVERNOR_LIMIT:
        template = rpc_call(args.rpcurl, auth, "getblocktemplate",
                            [{"rules": ["segwit"]}])
        if template.get("previousblockhash") is None:
            raise RuntimeError("GBT missing previousblockhash")
        block, nonce, hashes, ones, transitions = build_block(
            template, payout, 0, scheduler)
        total_hashes += hashes
        if block is None:
            print("Nonce space exhausted; obtaining a fresh template.")
            continue

        local_header = block[:80]
        local_digest = sha256d(local_header)
        local_target = compact_target(template["bits"])
        if int.from_bytes(local_digest, "little") > local_target:
            raise RuntimeError("Independent pre-submit PoW check failed")
        result = rpc_call(args.rpcurl, auth, "submitblock", [block.hex()])
        if result is None:
            accepted += 1
            print("ACCEPTED %d/%d height=%d nonce=%d hashes=%d "
                  "M311_batch=%d Boolean_ops_s=%.1f SHA_H_s=%.1f" %
                  (accepted, GOVERNOR_LIMIT, template["height"], nonce,
                   total_hashes, scheduler.batch_size,
                   scheduler.boolean_ops_per_second,
                   scheduler.sha_hashes_per_second), flush=True)
        else:
            print("NOT ACCEPTED:", result, flush=True)
            if result in ("duplicate", "duplicate-invalid", "inconclusive"):
                continue
            raise RuntimeError("submitblock rejected candidate: " + str(result))

    print("GOVERNOR STOP: five blocks accepted by the regtest node.")
    print("Total SHA256d hashes attempted:", total_hashes)


if __name__ == "__main__":
    main()
