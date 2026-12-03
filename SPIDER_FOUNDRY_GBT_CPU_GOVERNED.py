#!/usr/bin/env python3
"""SPIDER FOUNDRY: Bitcoin Core GBT CPU miner with a hard 5-block governor.

Mainnet-only safety:
- Requires --mainnet acknowledgement and verifies getblockchaininfo.chain == "main".
- Uses the documented SUBFROSTPOOL HTTPS endpoint and SUBFROST_POOL_KEY secret environment variable.
- Stops after at most five submitblock calls OR five node-accepted blocks.
- A block is counted only when submitblock returns JSON null.
- Uses ordinary SHA256d nonce scanning. This is NOT an M-311 speedup or a profitability claim.
Python 3.10+, standard library only.
"""
import argparse
import base64
import hashlib
import getpass
import json
import os
import struct
import time
import urllib.error
import urllib.parse
import urllib.request


def dsha(data: bytes) -> bytes:
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()


def varint(n: int) -> bytes:
    if n < 0xfd:
        return bytes([n])
    if n <= 0xffff:
        return b"\xfd" + struct.pack("<H", n)
    if n <= 0xffffffff:
        return b"\xfe" + struct.pack("<I", n)
    return b"\xff" + struct.pack("<Q", n)


def push(data: bytes) -> bytes:
    if len(data) < 76:
        return bytes([len(data)]) + data
    if len(data) <= 255:
        return b"\x4c" + bytes([len(data)]) + data
    raise ValueError("script push too large")


def scriptnum(n: int) -> bytes:
    if n == 0:
        return b""
    out = bytearray()
    while n:
        out.append(n & 0xff)
        n >>= 8
    if out[-1] & 0x80:
        out.append(0)
    return bytes(out)


def compact_target(bits_hex: str) -> int:
    bits = int(bits_hex, 16)
    exponent = bits >> 24
    mantissa = bits & 0x007fffff
    negative = bool(bits & 0x00800000)
    if negative or mantissa == 0 or (bits & 0x7f800000) == 0x7f800000:
        raise ValueError("invalid compact target")
    target = (mantissa << (8 * (exponent - 3))
              if exponent >= 3 else mantissa >> (8 * (3 - exponent)))
    if target <= 0 or target >= 1 << 256:
        raise ValueError("compact target outside 256-bit range")
    return target


def merkle_root(leaves):
    if not leaves:
        return b"\x00" * 32
    layer = list(leaves)
    while len(layer) > 1:
        if len(layer) & 1:
            layer.append(layer[-1])
        layer = [dsha(layer[i] + layer[i + 1]) for i in range(0, len(layer), 2)]
    return layer[0]


def rpc(url, user, password, method, params):
    payload = json.dumps({
        "jsonrpc": "2.0", "id": "spider-m311-governed",
        "method": method, "params": params
    }).encode()
    req = urllib.request.Request(url, payload, {"Content-Type": "application/json"})
    token = base64.b64encode((user + ":" + password).encode()).decode()
    req.add_header("Authorization", "Basic " + token)
    try:
        with urllib.request.urlopen(req, timeout=90) as response:
            obj = json.loads(response.read())
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode(errors="replace")
        raise RuntimeError(f"RPC HTTP {exc.code}: {detail}") from exc
    if obj.get("error") is not None:
        raise RuntimeError(f"{method} RPC error: {obj['error']}")
    return obj.get("result")


def get_auth(args):
    """Read the Subfrost key without echoing it or persisting it.

    An explicitly supplied environment variable is supported for managed
    deployments. Otherwise prompt locally with terminal echo disabled.
    The key is held only in process memory and is never printed or written.
    """
    key = os.environ.get("SUBFROST_POOL_KEY", "").strip()
    if not key:
        try:
            key = getpass.getpass("Subfrost pool API key (input hidden): ").strip()
        except (EOFError, KeyboardInterrupt):
            raise SystemExit("\\nCredential entry cancelled; no connection attempted.")
    if not key.startswith("sfp_") or len(key) < 12 or any(ch.isspace() for ch in key):
        raise SystemExit("Subfrost key format check failed. Expected a non-empty sfp_ key; no connection attempted.")
    return "pool", key


def coinbase_tx(height, value, payout_script, witness_commitment):
    height_push = push(scriptnum(height))
    extranonce = os.urandom(8)
    sigscript = height_push + push(extranonce) + push(b"SPIDER-M311")
    if not 2 <= len(sigscript) <= 100:
        raise ValueError("coinbase scriptSig length invalid")
    txin = (b"\x00" * 32 + struct.pack("<I", 0xffffffff) +
            varint(len(sigscript)) + sigscript + struct.pack("<I", 0xffffffff))
    outputs = [struct.pack("<Q", value) + varint(len(payout_script)) + payout_script]
    if witness_commitment:
        outputs.append(struct.pack("<Q", 0) + varint(len(witness_commitment)) + witness_commitment)
    serialized_outputs = varint(len(outputs)) + b"".join(outputs)
    stripped = (struct.pack("<I", 2) + varint(1) + txin +
                serialized_outputs + struct.pack("<I", 0))
    full = (struct.pack("<I", 2) + b"\x00\x01" + varint(1) + txin +
            serialized_outputs + b"\x01\x20" + b"\x00" * 32 +
            struct.pack("<I", 0))
    return full, dsha(stripped)


def main():
    parser = argparse.ArgumentParser(description="Governed SUBFROSTPOOL GBT CPU miner")
    parser.add_argument("--mainnet", action="store_true",
                        help="required acknowledgement; chain is independently checked")
    parser.add_argument("--rpcurl", default="https://pool.subfrost.io/rpc")
    parser.add_argument("--payout-script", required=True,
                        help="hex scriptPubKey for the intended payout address")
    parser.add_argument("--refresh", type=float, default=5.0,
                        help="seconds to work each GBT before refreshing (default 5)")
    parser.add_argument("--report", type=int, default=10,
                        help="print telemetry every N seconds")
    parser.add_argument("--max-accepted-blocks", type=int, default=5)
    parser.add_argument("--max-submissions", type=int, default=5)
    args = parser.parse_args()

    if not args.mainnet:
        raise SystemExit("Refusing to run: pass --mainnet to acknowledge real mainnet work.")
    if args.max_accepted_blocks != 5 or args.max_submissions != 5:
        raise SystemExit("Governor is locked to exactly five accepted blocks and five submit attempts.")
    if args.refresh <= 0 or args.report <= 0:
        raise SystemExit("--refresh and --report must be positive")
    parsed = urllib.parse.urlparse(args.rpcurl)
    if parsed.scheme != "https" or parsed.hostname != "pool.subfrost.io":
        raise SystemExit("Safety stop: use the verified SUBFROSTPOOL HTTPS endpoint pool.subfrost.io.")
    try:
        payout = bytes.fromhex(args.payout_script)
    except ValueError as exc:
        raise SystemExit(f"Invalid payout script hex: {exc}")
    if not payout:
        raise SystemExit("Payout script cannot be empty")

    user, password = get_auth(args)
    info = rpc(args.rpcurl, user, password, "getblockchaininfo", [])
    if not isinstance(info, dict) or info.get("chain") != "main":
        raise SystemExit(f"Safety stop: node is not on Bitcoin mainnet (reported chain={getattr(info, 'get', lambda *_: None)('chain')}).")

    print("SUBFROSTPOOL MAINNET RPC VERIFIED. Governor: max 5 accepted blocks; max 5 submitblock calls.", flush=True)
    print("Method: ordinary CPU SHA256d nonce scanning; no M-311 acceleration is claimed.", flush=True)

    hashes_total = 0
    submissions = 0
    accepted = 0
    run_started = time.monotonic()
    last_report = run_started

    while accepted < 5 and submissions < 5:
        tmpl = rpc(args.rpcurl, user, password, "getblocktemplate",
                   [{"rules": ["segwit"]}])
        txs = tmpl["transactions"]
        txid_leaves = [bytes.fromhex(tx["txid"])[::-1] for tx in txs]
        witness_commitment = bytes.fromhex(tmpl.get("default_witness_commitment", ""))
        coinbase_full, coinbase_txid = coinbase_tx(
            tmpl["height"], tmpl["coinbasevalue"], payout, witness_commitment)
        root = merkle_root([coinbase_txid] + txid_leaves)
        target = compact_target(tmpl["bits"])
        version = int(tmpl["version"])
        previous = bytes.fromhex(tmpl["previousblockhash"])[::-1]
        bits_le = bytes.fromhex(tmpl["bits"])[::-1]
        template_started = time.monotonic()
        nonce = 0
        print(f"GBT height={tmpl['height']} txs={len(txs)} bits={tmpl['bits']} "
              f"target={target:064x}", flush=True)

        while nonce <= 0xffffffff and accepted < 5 and submissions < 5:
            now = int(time.time())
            min_time = int(tmpl.get("mintime", tmpl.get("curtime", now)))
            max_time = int(tmpl.get("maxtime", 0xffffffff))
            block_time = max(min_time, min(now, max_time))
            header = (struct.pack("<I", version) + previous + root +
                      struct.pack("<I", block_time) + bits_le +
                      struct.pack("<I", nonce))
            digest = dsha(header)
            hashes_total += 1

            if int.from_bytes(digest, "little") <= target:
                block = (header + varint(1 + len(txs)) + coinbase_full +
                         b"".join(bytes.fromhex(tx["data"]) for tx in txs))
                submissions += 1
                result = rpc(args.rpcurl, user, password, "submitblock", [block.hex()])
                print(f"SUBMIT {submissions}/5 result={result!r}", flush=True)
                if result is None:
                    accepted += 1
                    print(f"NODE ACCEPTED BLOCK {accepted}/5 at height {tmpl['height']}.", flush=True)
                else:
                    print(f"NODE REJECTED/REPORTED candidate: {result!r}", flush=True)
                break

            nonce += 1
            now_mono = time.monotonic()
            if now_mono - last_report >= args.report:
                elapsed = max(now_mono - run_started, 1e-9)
                print(f"telemetry hashes={hashes_total} avg_Hps={hashes_total/elapsed:.3f} "
                      f"accepted={accepted}/5 submissions={submissions}/5 "
                      f"nonce={nonce}", flush=True)
                last_report = now_mono
            if now_mono - template_started >= args.refresh:
                break
        else:
            if nonce > 0xffffffff:
                print("Nonce space exhausted; refreshing GBT.", flush=True)

    elapsed = max(time.monotonic() - run_started, 1e-9)
    print(f"STOP governor accepted={accepted}/5 submissions={submissions}/5 "
          f"hashes={hashes_total} avg_Hps={hashes_total/elapsed:.3f} "
          f"elapsed_s={elapsed:.1f}", flush=True)
    if accepted < 5:
        print("Governor stopped before five accepted blocks because the five-submit cap was reached "
              "or the process was interrupted.", flush=True)


if __name__ == "__main__":
    main()
