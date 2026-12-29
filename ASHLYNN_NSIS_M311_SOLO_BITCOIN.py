#!/usr/bin/env python3
"""
ASHLYNN NSIS / M-311 — Bitcoin Mainnet solo miner (Bitcoin Core GBT).

Candidate generation is delegated to the embedded Channel-37 / 64-cycle M-311
adapter. It enforces the 640-bit Boolean boundary and refuses nonce-scan fallback.
The adapter does not supply the missing Newton Rotor equations: the configured
engine must implement them.
Bitcoin SHA256d and target comparison remain independent and authoritative.

Python 3.10+, standard library only. A valid M-311 engine module is required;
without it this program fails closed rather than silently running a conventional
nonce scanner.
"""
from __future__ import annotations
import argparse, base64, hashlib, json, os, struct, time, urllib.request, urllib.error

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

def rpc(url: str, user: str, password: str, method: str, params: list):
    body = json.dumps({"jsonrpc":"2.0","id":"ashlynn-m311","method":method,"params":params}).encode()
    req = urllib.request.Request(url, body, {"Content-Type":"application/json"})
    token = base64.b64encode((user+":"+password).encode()).decode()
    req.add_header("Authorization", "Basic " + token)
    try:
        with urllib.request.urlopen(req, timeout=90) as response:
            obj = json.loads(response.read())
    except urllib.error.HTTPError as exc:
        raise RuntimeError(f"Bitcoin Core RPC HTTP {exc.code}: {exc.read().decode(errors='replace')}") from exc
    if obj.get("error"): raise RuntimeError(f"Bitcoin Core RPC {method}: {obj['error']}")
    return obj["result"]

def credentials(args):
    if args.cookie:
        with open(args.cookie, encoding="utf-8") as f: line = f.read().strip()
        if ":" not in line: raise ValueError("malformed Bitcoin Core cookie")
        return tuple(line.split(":", 1))
    if args.rpcuser and args.rpcpassword: return args.rpcuser, args.rpcpassword
    raise SystemExit("Provide --cookie (recommended) or both --rpcuser and --rpcpassword")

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
    rotor_adapter_self_test()
    print("PASS: SHA-256, Bitcoin genesis SHA256d, six typed Boolean chunks, exact 80-byte round trip, 640 coordinates")

def main():
    ap = argparse.ArgumentParser(description="Ashlynn NSIS / M-311 Bitcoin Core solo miner")
    ap.add_argument("--rpcurl", default="http://127.0.0.1:8332/")
    ap.add_argument("--rpcuser"); ap.add_argument("--rpcpassword")
    ap.add_argument("--cookie", help="Bitcoin Core .cookie file (recommended)")
    ap.add_argument("--payout-script", help="hex-encoded scriptPubKey; obtain with getaddressinfo")
    ap.add_argument("--refresh", type=int, default=20, help="refresh work after this many seconds")
    ap.add_argument("--report", type=int, default=5, help="print status every N seconds")
    ap.add_argument("--m311-engine", help="source-backed engine factory as python.module:factory")
    ap.add_argument("--self-test", action="store_true")
    args = ap.parse_args()
    if args.self_test:
        self_test()
        if not args.payout_script: return
    if not args.m311_engine: raise SystemExit("--m311-engine is required for mining; no nonce-scan fallback is enabled")
    if not args.payout_script: raise SystemExit("--payout-script is required for mining")
    payout = bytes.fromhex(args.payout_script)
    if not payout: raise SystemExit("payout script cannot be empty")
    if args.refresh < 1 or args.report < 1: raise SystemExit("--refresh and --report must be positive")
    user, password = credentials(args)
    info = rpc(args.rpcurl, user, password, "getblockchaininfo", [])
    if info.get("chain") != "main":
        raise SystemExit(f"Refusing non-mainnet node (chain={info.get('chain')!r}); remove this guard only for deliberate testing.")
    engine = load_factory(args.m311_engine)()
    print("Connected to Bitcoin Core mainnet. M-311 Channel-37 / 64-cycle readout enabled; SHA256d remains the independent verifier.", flush=True)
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
        # Encode the exact template header before handing it to the M-311 engine.
        initial_time = max(mintime, min(int(time.time()), maxtime))
        initial_header = (struct.pack("<I", version) + prev + root +
                          struct.pack("<I", initial_time) + bits_le + struct.pack("<I", 0))
        boolean_state = header_boolean_state(initial_header)
        print(f"M-311 Boolean header state: {len(boolean_state)} bits", flush=True)
        candidate = generate_candidate(
            engine,
            initial_header,
            minimum_time=mintime,
            maximum_time=maxtime,
            expected_bits_hex=tmpl["bits"],
        )
        total += 1
        print(
            f"M-311 cycle={candidate.cycle} "
            f"hash={candidate.digest_display} "
            f"target={'PASS' if candidate.meets_target else 'no-hit'}",
            flush=True,
        )
        if candidate.meets_target:
            header = candidate.header
            block = (
                header + varint(1 + len(txs)) + cb_full
                + b"".join(bytes.fromhex(t["data"]) for t in txs)
            )
            result = rpc(
                args.rpcurl, user, password, "submitblock", [block.hex()]
            )
            print("submitblock:", repr(result), flush=True)
            if result is None:
                print(
                    "Bitcoin Core accepted the block; independently verify active-chain inclusion.",
                    flush=True,
                )
            else:
                print("Node rejected candidate:", result, flush=True)
        else:
            print(
                "No valid proof-of-work in this 64-cycle rotor readout; "
                "refreshing the template. No nonce-scan fallback is enabled.",
                flush=True,
            )
        # A fresh GBT and coinbase extranonce produce a new rotor input state.
"""Fail-closed adapter from a source-backed M-311 rotor to Bitcoin PoW.

The adapter does not implement or guess the Newton Rotor recurrence. It loads
an engine supplied by the project and enforces the handoff contract:
  * six typed Boolean chunks / exactly 640 coordinates;
  * Channel 37;
  * exactly 64 explicit transitions;
  * readout is a Boolean 640-vector;
  * version, parent, Merkle root and nBits remain template-bound;
  * timestamp remains in the node's allowed range;
  * SHA256d and target comparison are independent and authoritative.

Engine API:
  factory() -> engine
  engine.initialize(chunks, *, channel) -> state
  engine.step(state, *, channel, cycle) -> state
  engine.readout(state) -> sequence[bool]  # exactly 640 bits

The engine's equations, spectral ranking, mutation/recombination, IHO/SEB
semantics and Newton Rotor update remain the engine's responsibility. This
adapter refuses to silently substitute a nonce scan when no engine is present.
"""

import hashlib
import importlib
import struct
from dataclasses import dataclass
from typing import Any, Callable, Sequence

HEADER_FIELDS = (
    ("version", 0, 4),
    ("previous_block_hash", 4, 32),
    ("merkle_root", 36, 32),
    ("timestamp", 68, 4),
    ("nBits", 72, 4),
    ("nonce", 76, 4),
)
CHUNK_LENGTHS = (32, 256, 256, 32, 32, 32)
CHANNEL = 37
READOUT_CYCLE = 64


def sha256d(data: bytes) -> bytes:
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()


def encode_header(header: bytes) -> tuple[tuple[bool, ...], ...]:
    if len(header) != 80:
        raise ValueError("Bitcoin header must be exactly 80 bytes")
    return tuple(
        tuple(bool((byte >> shift) & 1)
              for byte in header[offset:offset + width]
              for shift in range(7, -1, -1))
        for _name, offset, width in HEADER_FIELDS
    )


def flatten(chunks: Sequence[Sequence[bool]]) -> tuple[bool, ...]:
    if len(chunks) != 6:
        raise ValueError("M-311 input must contain six typed Boolean chunks")
    if tuple(len(c) for c in chunks) != CHUNK_LENGTHS:
        raise ValueError("M-311 chunk shape must be 32/256/256/32/32/32")
    bits = tuple(bit for chunk in chunks for bit in chunk)
    if len(bits) != 640 or any(type(bit) is not bool for bit in bits):
        raise TypeError("M-311 state must be exactly 640 Boolean coordinates")
    return bits


def decode_header(bits: Sequence[bool]) -> bytes:
    if len(bits) != 640 or any(type(bit) is not bool for bit in bits):
        raise ValueError("rotor readout must be exactly 640 Boolean coordinates")
    out = bytearray()
    for start in range(0, 640, 8):
        value = 0
        for bit in bits[start:start + 8]:
            value = (value << 1) | int(bit)
        out.append(value)
    return bytes(out)


def compact_target(bits_hex: str) -> int:
    if len(bits_hex) != 8:
        raise ValueError("nBits must be exactly four bytes")
    compact = int(bits_hex, 16)
    exponent, mantissa = compact >> 24, compact & 0x007fffff
    if compact & 0x00800000 or mantissa == 0:
        raise ValueError("negative or zero compact target")
    target = (mantissa << (8 * (exponent - 3))
              if exponent >= 3 else mantissa >> (8 * (3 - exponent)))
    if target <= 0 or target >= (1 << 256):
        raise ValueError("compact target out of range")
    return target


@dataclass(frozen=True)
class RotorCandidate:
    header: bytes
    cycle: int
    digest_display: str
    hash_integer: int
    target: int
    meets_target: bool


def load_factory(spec: str) -> Callable[[], Any]:
    """Load 'python.module:factory_name'; no guessed default engine."""
    if ":" not in spec:
        raise ValueError("--m311-engine must be python.module:factory_name")
    module_name, factory_name = spec.split(":", 1)
    module = importlib.import_module(module_name)
    factory = getattr(module, factory_name)
    if not callable(factory):
        raise TypeError("configured M-311 factory is not callable")
    return factory


def generate_candidate(
    engine: Any,
    template_header: bytes,
    *,
    minimum_time: int,
    maximum_time: int,
    expected_bits_hex: str,
) -> RotorCandidate:
    """Run one 64-cycle Channel-37 trajectory and independently verify readout."""
    if len(template_header) != 80:
        raise ValueError("template header must be exactly 80 bytes")
    if not 0 <= minimum_time <= maximum_time <= 0xffffffff:
        raise ValueError("invalid template timestamp interval")

    chunks = encode_header(template_header)
    flatten(chunks)  # enforce exact typed shape before handing off
    state = engine.initialize(chunks, channel=CHANNEL)

    for cycle in range(1, READOUT_CYCLE + 1):
        state = engine.step(state, channel=CHANNEL, cycle=cycle)

    readout = tuple(engine.readout(state))
    flatten((readout[:32], readout[32:288], readout[288:544],
             readout[544:576], readout[576:608], readout[608:640]))
    header = decode_header(readout)

    # M-311 may tune timestamp/nonce, but may not change this block template.
    immutable_ranges = ((0, 4), (4, 36), (36, 68), (72, 76))
    for start, end in immutable_ranges:
        if header[start:end] != template_header[start:end]:
            raise ValueError(
                f"rotor altered consensus template field bytes {start}:{end}"
            )

    timestamp = struct.unpack("<I", header[68:72])[0]
    if not minimum_time <= timestamp <= maximum_time:
        raise ValueError("rotor timestamp is outside Bitcoin Core template bounds")

    if header[72:76] != bytes.fromhex(expected_bits_hex)[::-1]:
        raise ValueError("rotor readout nBits differs from template")

    target = compact_target(expected_bits_hex)
    digest = sha256d(header)
    value = int.from_bytes(digest, "little")
    return RotorCandidate(
        header=header,
        cycle=READOUT_CYCLE,
        digest_display=digest[::-1].hex(),
        hash_integer=value,
        target=target,
        meets_target=value <= target,
    )


def rotor_adapter_self_test() -> None:
    genesis = bytes.fromhex(
        "01000000" + "00" * 32
        + "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a"
        + "29ab5f49" + "ffff001d" + "1dac2b7c"
    )
    chunks = encode_header(genesis)
    assert tuple(map(len, chunks)) == CHUNK_LENGTHS
    assert decode_header(flatten(chunks)) == genesis
    assert sha256d(genesis)[::-1].hex() == (
        "000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f"
    )

    class IdentityContractTestEngine:
        def initialize(self, input_chunks, *, channel):
            assert channel == CHANNEL
            return flatten(input_chunks)

        def step(self, state, *, channel, cycle):
            assert channel == CHANNEL
            assert 1 <= cycle <= READOUT_CYCLE
            return state

        def readout(self, state):
            return state

    proposal = generate_candidate(
        IdentityContractTestEngine(), genesis,
        minimum_time=1231006505, maximum_time=1231006505,
        expected_bits_hex="1d00ffff",
    )
    assert proposal.header == genesis
    assert proposal.cycle == 64 and proposal.meets_target
    print("PASS: embedded rotor adapter contract, genesis SHA256d/target verification")


if __name__ == "__main__":
    main()
