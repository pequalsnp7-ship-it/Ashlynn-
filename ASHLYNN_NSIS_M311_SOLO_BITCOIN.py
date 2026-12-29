#!/usr/bin/env python3
"""
ASHLYNN NSIS / M-311 — Bitcoin Mainnet solo miner (Bitcoin Core GBT).

Consensus work is exact Bitcoin SHA256d over the serialized 80-byte header.
M-311 Boolean encoding is exposed for state/audit; the checked-in Lean Entry11
file specifies controller invariants, not a proven SHA-256 shortcut or recovered
Newton-rotor recurrence. Therefore no controller heuristic alters the hash test.

Python 3.10+, standard library only. CPU Python is for validation, not competitive
hashrate; connect a real ASIC separately for practical mining.
"""
from __future__ import annotations
import argparse, base64, hashlib, json, os, struct, time, urllib.request, urllib.error
from ASHLYNN_M311_MAINNET_ENGINE import Candidate, iter_m311_candidates

def sha256d(data: bytes) -> bytes:
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()

HEADER_CHUNKS = (
    ("version", 0, 4),
    ("previous_block_hash", 4, 32),
    ("merkle_root", 36, 32),
    ("timestamp", 68, 4),
    ("nBits", 72, 4),
    ("nonce", 76, 4),
)


def encode_header_chunks(header: bytes) -> tuple[tuple[bool, ...], ...]:
    """Encode canonical 80-byte header into six field-preserving MSB-first chunks."""
    if len(header) != 80:
        raise ValueError("Bitcoin block header must be exactly 80 bytes")
    chunks = []
    for _name, offset, width in HEADER_CHUNKS:
        field = header[offset:offset + width]
        bits = tuple(bool((byte >> bit) & 1)
                     for byte in field for bit in range(7, -1, -1))
        chunks.append(bits)
    return tuple(chunks)


def decode_header_chunks(chunks: tuple[tuple[bool, ...], ...]) -> bytes:
    """Reassemble six Boolean field chunks into the exact original 80 bytes."""
    expected = (32, 256, 256, 32, 32, 32)
    if len(chunks) != len(expected):
        raise ValueError("expected exactly six Bitcoin header chunks")
    out = bytearray()
    for index, (chunk, bit_count) in enumerate(zip(chunks, expected)):
        if len(chunk) != bit_count:
            raise ValueError(f"header chunk {index} must contain {bit_count} bits")
        if any(type(bit) is not bool for bit in chunk):
            raise TypeError("header chunks must contain Boolean values only")
        for start in range(0, bit_count, 8):
            value = 0
            for bit in chunk[start:start + 8]:
                value = (value << 1) | int(bit)
            out.append(value)
    if len(out) != 80:
        raise AssertionError("internal header chunk shape mismatch")
    return bytes(out)


def header_boolean_state(header: bytes) -> tuple[bool, ...]:
    """Compatibility flat view: concatenate the six typed field chunks."""
    return tuple(bit for chunk in encode_header_chunks(header) for bit in chunk)

def varint(n: int) -> bytes:
    if n < 0: raise ValueError("negative CompactSize")
    if n < 0xfd: return bytes([n])
    if n <= 0xffff: return b"\xfd" + struct.pack("<H", n)
    if n <= 0xffffffff: return b"\xfe" + struct.pack("<I", n)
    if n <= 0xffffffffffffffff: return b"\xff" + struct.pack("<Q", n)
    raise ValueError("CompactSize overflow")

def push(data: bytes) -> bytes:
    n = len(data)
    if n < 76: return bytes([n]) + data
    if n <= 255: return b"\x4c" + bytes([n]) + data
    if n <= 65535: return b"\x4d" + struct.pack("<H", n) + data
    raise ValueError("script push too large")

def scriptnum(n: int) -> bytes:
    if n == 0: return b""
    out = bytearray()
    while n:
        out.append(n & 255); n >>= 8
    if out[-1] & 0x80: out.append(0)
    return bytes(out)

def compact_target(bits_hex: str) -> int:
    bits = int(bits_hex, 16)
    exponent, mantissa = bits >> 24, bits & 0x007fffff
    if bits & 0x00800000: raise ValueError("negative compact target")
    if mantissa == 0: raise ValueError("zero compact target")
    target = mantissa << (8 * (exponent - 3)) if exponent >= 3 else mantissa >> (8 * (3 - exponent))
    if target <= 0 or target >= 1 << 256: raise ValueError("compact target out of range")
    return target

def merkle_root(leaves: list[bytes]) -> bytes:
    if not leaves: return b"\x00" * 32
    if any(len(x) != 32 for x in leaves): raise ValueError("merkle leaves must be 32 bytes")
    layer = list(leaves)
    while len(layer) > 1:
        if len(layer) & 1: layer.append(layer[-1])
        layer = [sha256d(layer[i] + layer[i+1]) for i in range(0, len(layer), 2)]
    return layer[0]

def coinbase_tx(height: int, value: int, payout_script: bytes,
                witness_commitment: bytes) -> tuple[bytes, bytes]:
    # BIP34 height + unique extranonce + identifying tag.
    sigscript = push(scriptnum(height)) + push(os.urandom(8)) + push(b"ASHLYNN-M311")
    if not 2 <= len(sigscript) <= 100: raise ValueError("coinbase scriptSig length invalid")
    txin = (b"\x00"*32 + struct.pack("<I", 0xffffffff) +
            varint(len(sigscript)) + sigscript + struct.pack("<I", 0xffffffff))
    outputs = [struct.pack("<Q", value) + varint(len(payout_script)) + payout_script]
    if witness_commitment:
        outputs.append(struct.pack("<Q", 0) + varint(len(witness_commitment)) + witness_commitment)
    outs = varint(len(outputs)) + b"".join(outputs)
    version = struct.pack("<I", 2)
    locktime = struct.pack("<I", 0)
    stripped = version + varint(1) + txin + outs + locktime
    if witness_commitment:
        full = version + b"\x00\x01" + varint(1) + txin + outs + b"\x01\x20" + b"\x00"*32 + locktime
    else:
        full = stripped
    return full, sha256d(stripped)

def rpc(url: str, user: str | None, password: str | None, method: str, params: list):
    body = json.dumps({"jsonrpc":"2.0","id":"ashlynn-m311","method":method,"params":params}).encode()
    req = urllib.request.Request(url, body, {"Content-Type":"application/json"})
    if user is not None and password is not None:
        basic = base64.b64encode((user+":"+password).encode()).decode()
        req.add_header("Authorization", "Basic " + basic)
    bearer = os.environ.get("CHAINSTACK_RPC_BEARER_TOKEN")
    if bearer:
        req.add_header("Authorization", "Bearer " + bearer)
    try:
        with urllib.request.urlopen(req, timeout=90) as response:
            obj = json.loads(response.read())
    except urllib.error.HTTPError as exc:
        raise RuntimeError(f"Bitcoin RPC HTTP {exc.code}: {exc.read().decode(errors='replace')}") from exc
    if obj.get("error"): raise RuntimeError(f"Bitcoin RPC {method}: {obj['error']}")
    return obj["result"]

def credentials(args):
    if args.cookie:
        with open(args.cookie, encoding="utf-8") as f: line = f.read().strip()
        if ":" not in line: raise ValueError("malformed Bitcoin Core cookie")
        return tuple(line.split(":", 1))
    user = args.rpcuser or os.environ.get("CHAINSTACK_RPC_USER")
    password = args.rpcpassword or os.environ.get("CHAINSTACK_RPC_PASSWORD")
    if bool(user) != bool(password):
        raise SystemExit("Set both CHAINSTACK_RPC_USER and CHAINSTACK_RPC_PASSWORD, or neither")
    return user, password

def self_test():
    assert hashlib.sha256(b"abc").hexdigest() == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    genesis = bytes.fromhex(
        "01000000" + "00"*32 +
        "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a" +
        "29ab5f49" + "ffff001d" + "1dac2b7c")
    assert len(genesis) == 80
    assert sha256d(genesis)[::-1].hex() == "000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f"
    chunks = encode_header_chunks(genesis)
    assert tuple(map(len, chunks)) == (32, 256, 256, 32, 32, 32)
    assert len(header_boolean_state(genesis)) == 640
    assert decode_header_chunks(chunks) == genesis
    assert tuple(bit for chunk in chunks for bit in chunk) == header_boolean_state(genesis)
    # Every byte position is exercised with a distinct one-bit pattern.
    for byte_index in range(80):
        probe = bytearray(80)
        probe[byte_index] = 0x81
        assert decode_header_chunks(encode_header_chunks(bytes(probe))) == bytes(probe)
    engine_probe = iter_m311_candidates(
        lambda nonce: genesis[:76] + struct.pack("<I", nonce),
        (1 << 256) - 1,
        population_size=16,
    )
    evolved = next(engine_probe)
    assert decode_header_chunks(encode_header_chunks(evolved.header)) == evolved.header
    assert evolved.digest == sha256d(evolved.header)
    assert evolved.score == int.from_bytes(evolved.digest, "little")
    assert evolved.header[:76] == genesis[:76]
    print("PASS: M-311 population candidate preserves fixed 608 header bits and exact 32-bit Boolean nonce state")
    print("PASS: SHA-256, Bitcoin genesis SHA256d, six typed Boolean chunks, exact 80-byte round trip, 640 coordinates")

def main():
    ap = argparse.ArgumentParser(description="Ashlynn NSIS / M-311 Bitcoin Core solo miner")
    ap.add_argument("--rpcurl", default=os.environ.get("CHAINSTACK_RPC_URL", "http://127.0.0.1:8332/"), help="RPC URL; set CHAINSTACK_RPC_URL securely")
    ap.add_argument("--rpcuser"); ap.add_argument("--rpcpassword")
    ap.add_argument("--cookie", help="Bitcoin Core .cookie file (local node only)")
    ap.add_argument("--check-connection", action="store_true", help="verify mainnet and GBT, then exit")
    ap.add_argument("--payout-script", help="hex-encoded scriptPubKey; obtain with getaddressinfo")
    ap.add_argument("--refresh", type=int, default=20, help="refresh work after this many seconds")
    ap.add_argument("--engine", choices=("m311", "sequential"), default="m311", help="M-311 Boolean-population candidate generation (default) or baseline sequential nonce enumeration")
    ap.add_argument("--report", type=int, default=5, help="print status every N seconds")
    ap.add_argument("--self-test", action="store_true")
    args = ap.parse_args()
    if args.self_test:
        self_test()
        if not args.payout_script: return
    if not args.payout_script and not args.check_connection: raise SystemExit("--payout-script is required for mining")
    payout = bytes.fromhex(args.payout_script) if args.payout_script else b""
    if args.payout_script and not payout: raise SystemExit("payout script cannot be empty")
    if args.refresh < 1 or args.report < 1: raise SystemExit("--refresh and --report must be positive")
    user, password = credentials(args)
    info = rpc(args.rpcurl, user, password, "getblockchaininfo", [])
    if info.get("chain") != "main":
        raise SystemExit(f"Refusing non-mainnet node (chain={info.get('chain')!r}); remove this guard only for deliberate testing.")
    print(f"Connected to Bitcoin mainnet RPC. chain=main blocks={info.get('blocks')} headers={info.get('headers')}", flush=True)
    if args.check_connection:
        probe = rpc(args.rpcurl, user, password, "getblocktemplate", [{"rules":["segwit"]}])
        print(f"PASS: mainnet GBT available; height={probe.get('height')} txs={len(probe.get('transactions', []))}; connection test only, no mining started.", flush=True)
        return
    print(f"Mining requested. Candidate engine={args.engine}; exact SHA256d verification enabled; Python CPU is not competitive.", flush=True)
    total = 0
    while True:
        tmpl = rpc(args.rpcurl, user, password, "getblocktemplate", [{"rules":["segwit"]}])
        txs = tmpl["transactions"]
        txids = [bytes.fromhex(t["txid"])[::-1] for t in txs]
        commitment = bytes.fromhex(tmpl.get("default_witness_commitment", ""))
        cb_full, cb_txid = coinbase_tx(int(tmpl["height"]), int(tmpl["coinbasevalue"]), payout, commitment)
        root = merkle_root([cb_txid] + txids)
        target = compact_target(tmpl["bits"])
        version = int(tmpl["version"])
        prev = bytes.fromhex(tmpl["previousblockhash"])[::-1]
        bits_le = bytes.fromhex(tmpl["bits"])[::-1]
        mintime = int(tmpl.get("mintime", tmpl["curtime"]))
        maxtime = int(tmpl.get("maxtime", 0xffffffff))
        if not 0 <= mintime <= maxtime <= 0xffffffff: raise RuntimeError("invalid GBT time bounds")
        print(f"height={tmpl['height']} txs={len(txs)} bits={tmpl['bits']} target={target:064x}", flush=True)
        started = last_report = time.monotonic()
        epoch_hashes = 0
        # Encode the template's initial 80-byte state once. Do not allocate 640
        # Boolean objects per hash; that would needlessly throttle the scanner.
        initial_time = max(mintime, min(int(time.time()), maxtime))
        initial_header = (struct.pack("<I", version) + prev + root +
                          struct.pack("<I", initial_time) + bits_le + struct.pack("<I", 0))
        boolean_state = header_boolean_state(initial_header)
        print(f"M-311 Boolean header state: {len(boolean_state)} bits", flush=True)
        block_time = max(mintime, min(int(time.time()), maxtime))
        def make_header(candidate_nonce: int) -> bytes:
            # Freeze all non-nonce header coordinates for this population epoch.
            return (struct.pack("<I", version) + prev + root +
                    struct.pack("<I", block_time) + bits_le +
                    struct.pack("<I", candidate_nonce))

        if args.engine == "m311":
            # Fixed-template Boolean slice: 608 header coordinates are
            # constrained by the Bitcoin Core template; 32 nonce coordinates
            # are evolved as a 100-member population. SHA256d remains the
            # exact fitness and independent consensus gate. No hash shortcut.
            candidate_stream = iter_m311_candidates(
                make_header, target, population_size=100
            )
            print("engine=M311 Boolean population; lanes=100; verifier=independent SHA256d", flush=True)
        else:
            def sequential_candidates():
                for candidate_nonce in range(0x100000000):
                    candidate_header = make_header(candidate_nonce)
                    candidate_digest = sha256d(candidate_header)
                    yield Candidate(candidate_nonce, candidate_header,
                                    candidate_digest,
                                    int.from_bytes(candidate_digest, "little"))
            candidate_stream = sequential_candidates()
            print("engine=sequential baseline", flush=True)

        for candidate in candidate_stream:
            nonce, header, digest = candidate.nonce, candidate.header, candidate.digest
            total += 1
            epoch_hashes += 1
            # Never trust population fitness alone: re-run the independent
            # canonical SHA256d check immediately before a possible submission.
            verified_digest = sha256d(header)
            if verified_digest != digest:
                raise RuntimeError("candidate digest disagrees with independent SHA256d verifier")
            if int.from_bytes(verified_digest, "little") <= target:
                block = header + varint(1 + len(txs)) + cb_full + b"".join(bytes.fromhex(t["data"]) for t in txs)
                result = rpc(args.rpcurl, user, password, "submitblock", [block.hex()])
                print("submitblock:", repr(result), flush=True)
                if result is None: print("Bitcoin Core accepted the block; verify it is on the active main chain.", flush=True)
                else: print("Node rejected candidate:", result, flush=True)
                break
            tick = time.monotonic()
            if tick - last_report >= args.report:
                elapsed = max(tick - started, 1e-9)
                print(f"total_hashes={total} epoch_hashes={epoch_hashes} rate={epoch_hashes/elapsed:.2f} H/s nonce={nonce}", flush=True)
                last_report = tick
            if tick - started >= args.refresh:
                break
        # New GBT gives a fresh parent/transaction set; fresh coinbase extranonce
        # changes the merkle root so the next scan does not repeat the same header.
if __name__ == "__main__":
    main()
