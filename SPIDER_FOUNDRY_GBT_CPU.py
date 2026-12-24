#!/usr/bin/env python3
"""
SPIDER FOUNDRY — Bitcoin Core getblocktemplate CPU miner
Python 3.10+, standard library only.

This is real SHA256d header mining, not a simulator. CPU Python is very slow;
use it to validate the RPC/submission path, not as competitive mining software.
Requires Bitcoin Core with mining RPC enabled and a payout script hex.
The process enforces a hard cap of four node-accepted block submissions.
"""
import argparse, hashlib, json, os, time, urllib.request, urllib.error, struct, ssl

RPC_TLS_CONTEXTS = {}
from M311_Bitcoin_Runtime_Integration import (
    M311ControllerState, m311_seb_transition, feedback_batch_size,
    scan_nonce_batch, LOGICAL_AGENT_COUNT, MAX_LANES, encode_m311_header,
)
from M311_Bitcoin_Consensus_Guards import (
    parse_transaction, validate_gbt_transactions, merkle_root_checked,
    block_resource_usage,
)

def dsha(b): return hashlib.sha256(hashlib.sha256(b).digest()).digest()

def bytes_to_boolean_bits(data):
    """Encode bytes as LSB-first Boolean bits, matching the Lean HeaderBits bridge."""
    return tuple(bool(byte & (1 << bit)) for byte in data for bit in range(8))


def boolean_bits_to_bytes(bits):
    """Inverse of bytes_to_boolean_bits; rejects malformed Boolean vectors."""
    bits = tuple(bits)
    if len(bits) % 8:
        raise ValueError("Boolean bit-vector length must be a multiple of eight")
    if any(type(bit) is not bool for bit in bits):
        raise TypeError("Boolean encoding accepts only bool values")
    out = bytearray()
    for offset in range(0, len(bits), 8):
        value = 0
        for bit in range(8):
            if bits[offset + bit]:
                value |= 1 << bit
        out.append(value)
    return bytes(out)


def encode_pow_problem_boolean(header, target):
    """
    Encode the complete fixed-header proof-of-work predicate before hashing:
      - 80-byte serialized header -> 640 LSB-first Boolean variables
      - 256-bit target -> 256 LSB-first Boolean constants
    Returns an explicit Boolean instance and checks lossless header round-trip.
    This is the representation front-end only; it does not claim that the
    M-311 transition has been implemented or that SHA-256d is accelerated.
    """
    if len(header) != 80:
        raise ValueError("Bitcoin block header must be exactly 80 bytes")
    if not 0 <= target < (1 << 256):
        raise ValueError("target must fit in 256 bits")
    header_bits = bytes_to_boolean_bits(header)
    target_bytes = target.to_bytes(32, "little")
    target_bits = bytes_to_boolean_bits(target_bytes)
    if len(header_bits) != 640 or len(target_bits) != 256:
        raise AssertionError("Boolean encoding has an invalid width")
    if boolean_bits_to_bytes(header_bits) != header:
        raise AssertionError("Boolean/header serialization round-trip failed")
    return header_bits, target_bits


def digest_meets_target_boolean(digest, target_bits):
    """Evaluate Bitcoin's little-endian uint256 PoW comparison from Boolean bits."""
    if len(digest) != 32 or len(target_bits) != 256:
        raise ValueError("digest and target Boolean vectors must each be 256 bits")
    target = int.from_bytes(boolean_bits_to_bytes(target_bits), "little")
    digest_value = int.from_bytes(digest, "little")
    return digest_value <= target


# The exact-rational Entry-11 transition and lane/multivector machinery
# live in M311_Bitcoin_Runtime_Integration.py and mirror the Lean contracts.
def m311_candidate_state(header, controller):
    if len(header) != 80:
        raise ValueError("M-311 Bitcoin state must contain an 80-byte header")
    controller.validate()
    bits = bytes_to_boolean_bits(header)
    if len(bits) != 640 or boolean_bits_to_bytes(bits) != header:
        raise AssertionError("M-311 Boolean header bridge mismatch")
    _, residue = encode_m311_header(header)
    return {"header_bits": bits, "p_star_residue": residue, "controller": controller}

def m311_candidate_accepts(digest, target_bits, candidate):
    candidate["controller"].validate()
    return digest_meets_target_boolean(digest, target_bits)


class FourBlockGovernor:
    """Stop this miner process after four node-confirmed block acceptances."""
    MAX_ACCEPTED_BLOCKS = 4

    def __init__(self):
        self.submission_attempts = 0
        self.accepted_blocks = 0

    @property
    def limit_reached(self):
        return self.accepted_blocks >= self.MAX_ACCEPTED_BLOCKS

    def record_result(self, result):
        if self.limit_reached:
            raise RuntimeError("four-accepted-block governor is already closed")
        self.submission_attempts += 1
        # Bitcoin Core submitblock returns JSON null when it accepts the block.
        # Rejection strings (including stale/duplicate outcomes) do not count.
        accepted = result is None
        if accepted:
            self.accepted_blocks += 1
        if self.accepted_blocks > self.MAX_ACCEPTED_BLOCKS:
            raise AssertionError("four-accepted-block governor exceeded its hard cap")
        return accepted
def varint(n):
    if n < 0xfd: return bytes([n])
    if n <= 0xffff: return b"\xfd"+struct.pack("<H",n)
    if n <= 0xffffffff: return b"\xfe"+struct.pack("<I",n)
    return b"\xff"+struct.pack("<Q",n)
def push(b):
    if len(b) < 76: return bytes([len(b)])+b
    if len(b) <= 255: return b"\x4c"+bytes([len(b)])+b
    raise ValueError("push too large")
def scriptnum(n):
    if n == 0: return b""
    out=bytearray()
    while n:
        out.append(n & 255); n >>= 8
    if out[-1] & 0x80: out.append(0)
    return bytes(out)
def compact_from_target(target):
    """Encode a positive uint256 target using Bitcoin's canonical compact form."""
    if not 0 < target < (1 << 256):
        raise ValueError("target must be a positive uint256")
    size = (target.bit_length() + 7) // 8
    compact = target << (8 * (3 - size)) if size <= 3 else target >> (8 * (size - 3))
    if compact & 0x00800000:
        compact >>= 8
        size += 1
    return (size << 24) | (compact & 0x007fffff)


def compact_target(bits_hex):
    """Decode nBits and reject negative, zero, overflow, or noncanonical targets."""
    bits = int(bits_hex, 16)
    if not 0 <= bits <= 0xffffffff:
        raise ValueError("nBits must be a 32-bit compact value")
    size = bits >> 24
    word = bits & 0x007fffff
    negative = word != 0 and bool(bits & 0x00800000)
    overflow = word != 0 and (
        size > 34 or
        (word > 0xff and size > 33) or
        (word > 0xffff and size > 32)
    )
    if negative or overflow or word == 0:
        raise ValueError("nBits encodes a negative, zero, or overflowing target")
    target = word >> (8 * (3 - size)) if size <= 3 else word << (8 * (size - 3))
    if not 0 < target < (1 << 256):
        raise ValueError("decoded target is outside positive uint256 range")
    if compact_from_target(target) != bits:
        raise ValueError("nBits is not the canonical compact encoding of its target")
    return target
def merkle_root(leaves):
    if not leaves: return b"\x00"*32
    layer=list(leaves)
    while len(layer)>1:
        if len(layer)&1: layer.append(layer[-1])
        layer=[dsha(layer[i]+layer[i+1]) for i in range(0,len(layer),2)]
    return layer[0]


def validate_witness_commitment(transactions, commitment_script):
    """Check BIP141's default commitment using zero coinbase wtxid/reserved value."""
    wtxid_leaves = [bytes.fromhex(tx.get("hash", tx["txid"]))[::-1]
                    for tx in transactions]
    has_witness_transactions = any(
        tx.get("hash", tx["txid"]).lower() != tx["txid"].lower()
        for tx in transactions
    )
    if not commitment_script:
        if has_witness_transactions:
            raise ValueError("GBT contains witness transactions but no witness commitment")
        return
    if len(commitment_script) < 38 or commitment_script[:6] != bytes.fromhex("6a24aa21a9ed"):
        raise ValueError("GBT default witness commitment has an invalid script prefix/length")
    witness_root = merkle_root([b"\x00" * 32] + wtxid_leaves)
    expected = dsha(witness_root + b"\x00" * 32)
    if commitment_script[6:38] != expected:
        raise ValueError("GBT default witness commitment does not match transaction wtxids")
def configure_rpc_tls(url, ca_file=None):
    """Build a certificate-verifying TLS context for an HTTPS RPC endpoint."""
    if ca_file and not url.lower().startswith("https://"):
        raise ValueError("a TLS CA file can only be used with an HTTPS RPC URL")
    if ca_file:
        return ssl.create_default_context(cafile=ca_file)
    return None


def validate_btcd_configuration(url, user, password, cookie, ca_file):
    """Require authenticated HTTPS and an explicit btcd RPC CA certificate."""
    if not url.lower().startswith("https://"):
        raise ValueError("btcd RPC requires HTTPS; its RPC server uses TLS by default")
    if not user or not password:
        raise ValueError("btcd requires full-access --rpcuser and --rpcpassword credentials")
    if cookie:
        raise ValueError("Bitcoin Core cookie authentication is not supported by btcd")
    if not ca_file or not os.path.isfile(ca_file):
        raise ValueError("--rpc-tls-ca must point to btcd's trusted rpc.cert file")


def rpc(url, user, password, method, params):
    payload=json.dumps({"jsonrpc":"2.0","id":"spider","method":method,"params":params}).encode()
    req=urllib.request.Request(url,payload,{"Content-Type":"application/json"})
    if user and password:
        import base64
        req.add_header("Authorization","Basic "+base64.b64encode((user+":"+password).encode()).decode())
    try:
        with urllib.request.urlopen(req,timeout=90,context=RPC_TLS_CONTEXTS.get(url)) as r: obj=json.loads(r.read())
    except urllib.error.HTTPError as e:
        raise RuntimeError("RPC HTTP "+str(e.code)+": "+e.read().decode(errors="replace"))
    if obj.get("error"): raise RuntimeError(str(obj["error"]))
    return obj["result"]
def get_auth(args):
    user=args.rpcuser; password=args.rpcpassword
    if args.cookie:
        with open(args.cookie,"r",encoding="utf8") as f:
            line=f.read().strip()
        if ":" not in line: raise ValueError("Malformed RPC cookie")
        user,password=line.split(":",1)
    if bool(user) != bool(password): raise SystemExit("Provide both --rpcuser and --rpcpassword, or neither for a public endpoint")
    return user,password
def coinbase_tx(height, value, payout_script, witness_commitment, coinbase_flags=b""):
    # BIP34 height prefix, unique extranonce, GBT coinbaseaux flags, and tag.
    height_push = push(scriptnum(height))
    extranonce = os.urandom(8)
    sigscript = height_push + push(extranonce) + coinbase_flags + push(b"SPIDER-M311")
    if not 2 <= len(sigscript) <= 100:
        raise ValueError("coinbase scriptSig length invalid after coinbaseaux flags")
    txin = (b"\x00" * 32 + struct.pack("<I", 0xffffffff) +
            varint(len(sigscript)) + sigscript + struct.pack("<I", 0xffffffff))
    outs = [struct.pack("<Q", value) + varint(len(payout_script)) + payout_script]
    if witness_commitment:
        outs.append(struct.pack("<Q", 0) + varint(len(witness_commitment)) + witness_commitment)
    output_ser = varint(len(outs)) + b"".join(outs)
    stripped = struct.pack("<I", 2) + varint(1) + txin + output_ser + struct.pack("<I", 0)
    if witness_commitment:
        # SegWit serialization; reserved value matches commitment validation above.
        full = (struct.pack("<I", 2) + b"\x00\x01" + varint(1) + txin + output_ser +
                b"\x01\x20" + b"\x00" * 32 + struct.pack("<I", 0))
    else:
        full = stripped
    return full, dsha(stripped)
def _bech32_polymod(values):
    generators = (0x3b6a57b2, 0x26508e6d, 0x1ea119fa, 0x3d4233dd, 0x2a1462b3)
    check = 1
    for value in values:
        top = check >> 25
        check = ((check & 0x1ffffff) << 5) ^ value
        for index, generator in enumerate(generators):
            if (top >> index) & 1:
                check ^= generator
    return check


def p2wpkh_address_from_script(script):
    """Return canonical Mainnet Bech32 address for a v0 20-byte witness program."""
    if len(script) != 22 or script[:2] != b"\x00\x14":
        return None
    charset = "qpzry9x8gf2tvdw0s3jn54khce6mua7l"
    acc = 0
    bits = 0
    converted = []
    for value in script[2:]:
        acc = (acc << 8) | value
        bits += 8
        while bits >= 5:
            bits -= 5
            converted.append((acc >> bits) & 31)
    if bits:
        converted.append((acc << (5 - bits)) & 31)
    data = [0] + converted
    hrp = "bc"
    expanded = [ord(ch) >> 5 for ch in hrp] + [0] + [ord(ch) & 31 for ch in hrp]
    polymod = _bech32_polymod(expanded + data + [0] * 6) ^ 1
    checksum = [(polymod >> (5 * (5 - i))) & 31 for i in range(6)]
    return "bc1" + "".join(charset[value] for value in data + checksum)


def main():
    ap=argparse.ArgumentParser(description="Ashlynn NSIS M-311 miner using Bitcoin Core or btcd GBT RPC")
    ap.add_argument("--backend",choices=("core","btcd"),default=os.environ.get("BITCOIN_BACKEND","core"),help="Bitcoin node RPC backend")
    ap.add_argument("--rpcurl",default=os.environ.get("BITCOIN_RPC_URL"), help="Bitcoin Core-compatible Mainnet template RPC endpoint (required)")
    ap.add_argument("--rpcuser",default=os.environ.get("BITCOIN_RPC_USER")); ap.add_argument("--rpcpassword",default=os.environ.get("BITCOIN_RPC_PASSWORD"))
    ap.add_argument("--cookie",default=os.environ.get("BITCOIN_RPC_COOKIE"),help="Bitcoin Core .cookie file (not supported by btcd)")
    ap.add_argument("--rpc-tls-ca",default=os.environ.get("BITCOIN_RPC_TLS_CA"),help="CA certificate file for verifying btcd HTTPS RPC (usually ~/.btcd/rpc.cert)")
    ap.add_argument("--submit-rpcurl",default=os.environ.get("BITCOIN_SUBMIT_RPC_URL"),help="Optional separate node endpoint for submitblock; must be on the same Mainnet tip")
    ap.add_argument("--submit-rpcuser",default=os.environ.get("BITCOIN_SUBMIT_RPC_USER")); ap.add_argument("--submit-rpcpassword",default=os.environ.get("BITCOIN_SUBMIT_RPC_PASSWORD"))
    ap.add_argument("--submit-cookie",default=os.environ.get("BITCOIN_SUBMIT_RPC_COOKIE"),help="Optional cookie for separate submission node")
    ap.add_argument("--submit-rpc-tls-ca",default=os.environ.get("BITCOIN_SUBMIT_RPC_TLS_CA"),help="CA certificate file for a separate HTTPS submission endpoint")
    ap.add_argument("--same-rpc-submit",action="store_true",help="Explicitly authorize using the template RPC endpoint for submitblock too")
    ap.add_argument("--payout-script",default="00142f84ee516912445ceb1195a57ce07818698ce1ef",help="hex scriptPubKey; default decodes to bc1q97zwu5tfzfz9e6c3jkjhecrcrp5cec00slj6rp")
    ap.add_argument("--refresh",type=int,default=30,help="refresh template every N seconds")
    ap.add_argument("--max-templates",type=int,default=None,help="stop after this many templates; default is unlimited")
    ap.add_argument("--report",type=int,default=10)
    ap.add_argument("--lanes",type=int,default=1000,help="1..1000 target-blind logical nonce lanes")
    ap.add_argument("--workers",type=int,default=1,help="CPU worker processes; default 1 is Android/Pydroid-safe")
    ap.add_argument("--m311-frequency",type=float,default=14.4,
                    help="M-311 next Channel 37 controller frequency")
    ap.add_argument("--m311-iho",type=float,default=4.35,
                    help="M-311 next IHO coordinate; must be in [4.2, 4.5]")
    args=ap.parse_args()
    if not args.rpcurl:
        ap.error("--rpcurl or BITCOIN_RPC_URL is required; no Ethereum/Pimlico endpoint is accepted")
    if not args.submit_rpcurl and not args.same_rpc_submit:
        ap.error("--submit-rpcurl or BITCOIN_SUBMIT_RPC_URL is required; use --same-rpc-submit only for a Bitcoin node that supports submitblock")
    submit_url = args.submit_rpcurl or (args.rpcurl if args.same_rpc_submit else None)
    if args.backend == "btcd":
        try:
            validate_btcd_configuration(args.rpcurl, args.rpcuser, args.rpcpassword,
                                        args.cookie, args.rpc_tls_ca)
            submit_ca = args.submit_rpc_tls_ca or (
                args.rpc_tls_ca if submit_url == args.rpcurl else None)
            validate_btcd_configuration(
                submit_url,
                args.submit_rpcuser or args.rpcuser,
                args.submit_rpcpassword or args.rpcpassword,
                args.submit_cookie,
                submit_ca)
            RPC_TLS_CONTEXTS[args.rpcurl] = configure_rpc_tls(args.rpcurl, args.rpc_tls_ca)
            RPC_TLS_CONTEXTS[submit_url] = configure_rpc_tls(submit_url, submit_ca)
        except (ValueError, OSError) as exc:
            ap.error(str(exc))
        if args.submit_cookie:
            ap.error("btcd submission uses HTTP Basic credentials, not Bitcoin Core cookies")
    else:
        if args.rpc_tls_ca or args.submit_rpc_tls_ca:
            try:
                RPC_TLS_CONTEXTS[args.rpcurl] = configure_rpc_tls(args.rpcurl, args.rpc_tls_ca)
                if submit_url == args.rpcurl and not args.submit_rpc_tls_ca:
                    RPC_TLS_CONTEXTS[submit_url] = RPC_TLS_CONTEXTS[args.rpcurl]
                elif args.submit_rpc_tls_ca:
                    RPC_TLS_CONTEXTS[submit_url] = configure_rpc_tls(submit_url, args.submit_rpc_tls_ca)
            except (ValueError, OSError) as exc:
                ap.error(str(exc))
    if not 1 <= args.lanes <= MAX_LANES: ap.error("--lanes must be in 1..1000")
    if not 1 <= args.workers <= args.lanes: ap.error("--workers must be in 1..lanes")
    payout=bytes.fromhex(args.payout_script)
    if not payout: raise SystemExit("payout script cannot be empty")
    payout_address = p2wpkh_address_from_script(payout)
    print("Payout scriptPubKey:", payout.hex(), flush=True)
    if payout_address:
        print("Payout address:", payout_address, flush=True)
    user,password=get_auth(args)
    print("RPC backend:", args.backend, flush=True)
    chain=rpc(args.rpcurl,user,password,"getblockchaininfo",[])
    if chain.get("chain") != "main":
        raise SystemExit("Refusing to mine: endpoint is not Bitcoin Mainnet (chain="+str(chain.get("chain"))+")")
    if chain.get("initialblockdownload"):
        raise SystemExit("Refusing to mine: RPC node is still in initial block download")
    print("Bitcoin Mainnet RPC connected at height "+str(chain.get("blocks"))+".",flush=True)
    print("RPC TLS certificate verification: "+("custom CA configured" if args.rpc_tls_ca else "system trust store"),flush=True)
    print("Checking getblocktemplate permission before scanning...",flush=True)
    probe=rpc(args.rpcurl,user,password,"getblocktemplate",[{"rules":["segwit"]}])
    if args.submit_cookie or args.submit_rpcuser or args.submit_rpcpassword:
        submit_auth=get_auth(argparse.Namespace(rpcuser=args.submit_rpcuser,rpcpassword=args.submit_rpcpassword,cookie=args.submit_cookie))
    else:
        # Reuse template credentials by default, including when the user
        # explicitly points both roles at the same Bitcoin Core endpoint.
        submit_auth=(user,password)
    submit_chain=rpc(submit_url,submit_auth[0],submit_auth[1],"getblockchaininfo",[])
    if submit_chain.get("chain") != "main" or submit_chain.get("initialblockdownload"):
        raise SystemExit("Refusing submission endpoint: it must be synchronized Bitcoin Mainnet")
    if submit_chain.get("bestblockhash") != chain.get("bestblockhash"):
        raise SystemExit("Refusing mismatched RPC endpoints: template and submission nodes are on different tips")
    print("Template RPC is available; template height="+str(probe.get("height"))+".",flush=True)
    print("Submission RPC is Mainnet and matches the template node tip.",flush=True)
    print("Submission backend:", args.backend, "TLS verified:", submit_url.startswith("https://"), flush=True)
    print("Starting SHA256d scan with",args.lanes,"target-blind lanes across",args.workers,"CPU workers.",flush=True)
    print("Indexed logical capacity:",LOGICAL_AGENT_COUNT,"(not instantiated processes); each template still has a 2^32 nonce domain.",flush=True)
    print("Nonce multivector and 640-bit Boolean encoding are checked before independent SHA256d acceptance.",flush=True)
    if args.max_templates is not None and args.max_templates < 1: ap.error("--max-templates must be positive")
    total=0; last_report=time.monotonic(); templates=0
    governor=FourBlockGovernor()
    print(f"Four-block governor armed: maximum {governor.MAX_ACCEPTED_BLOCKS} accepted blocks.",flush=True)
    print("Submission policy: ENABLED only after Boolean-first encoding and independent SHA256d recheck.",flush=True)
    while not governor.limit_reached and (args.max_templates is None or templates < args.max_templates):
        templates += 1
        tmpl=probe
        probe=None
        txs=tmpl["transactions"]
        # Independently parse every raw transaction before trusting GBT metadata.
        validated_transactions = validate_gbt_transactions(txs)
        txid_leaves=[bytes.fromhex(item["txid"])[::-1] for item in validated_transactions]
        witness_commitment_script=bytes.fromhex(tmpl.get("default_witness_commitment",""))
        validate_witness_commitment(txs, witness_commitment_script)
        coinbase_flags=bytes.fromhex(tmpl.get("coinbaseaux",{}).get("flags",""))
        cb_full, cb_txid=coinbase_tx(
            tmpl["height"], tmpl["coinbasevalue"], payout,
            witness_commitment_script, coinbase_flags)
        parsed_coinbase = parse_transaction(cb_full)
        if parsed_coinbase["is_coinbase"] is not True or parsed_coinbase["txid"] != cb_txid[::-1].hex():
            raise RuntimeError("independent coinbase serialization/txid check failed")
        resource_usage = block_resource_usage([parsed_coinbase] + validated_transactions)
        weight_limit = int(tmpl.get("weightlimit", 4_000_000))
        size_limit = int(tmpl.get("sizelimit", 4_000_000))
        if resource_usage["weight"] > min(weight_limit, 4_000_000):
            raise RuntimeError("assembled block would exceed the consensus/template weight limit")
        if resource_usage["total_size"] > min(size_limit, 4_000_000):
            raise RuntimeError("assembled block would exceed the consensus/template serialized-size limit")
        print(f"Template resource check: size={resource_usage['total_size']} weight={resource_usage['weight']}", flush=True)
        txid_root, merkle_mutated = merkle_root_checked([cb_txid] + txid_leaves)
        if merkle_mutated:
            raise RuntimeError("transaction Merkle tree is mutated; refusing to mine this template")
        target=compact_target(tmpl["bits"])
        declared_target=int(tmpl["target"],16)
        if target != declared_target:
            raise RuntimeError("GBT target field disagrees with canonical compact nBits")
        # Boolean-first entry: encode the complete 80-byte header and 256-bit
        # target before invoking any Ashlynn NSIS / M-311 transition.
        version=int(tmpl["version"])
        prev=bytes.fromhex(tmpl["previousblockhash"])[::-1]
        start_nonce=0; started=time.monotonic()
        batch_size=min(args.lanes*128,32768)
        block_time=int(tmpl["curtime"])
        mintime=int(tmpl.get("mintime", block_time))
        if block_time < mintime:
            raise RuntimeError("GBT curtime is earlier than mintime; refusing invalid header time")
        header_prefix=(struct.pack("<I",version)+prev+txid_root+
                       struct.pack("<I",block_time)+bytes.fromhex(tmpl["bits"])[::-1])
        initial_header=header_prefix+struct.pack("<I",0)
        initial_header_bits, initial_target_bits = encode_pow_problem_boolean(initial_header,target)
        m311_initial = M311ControllerState()
        initial_boolean_state = m311_candidate_state(initial_header,m311_initial)
        if initial_boolean_state["header_bits"] != initial_header_bits or len(initial_target_bits) != 256:
            raise RuntimeError("Boolean-first M-311 problem encoding failed")
        # Only after the complete Boolean PoW instance exists do we apply M-311.
        m311_controller = m311_seb_transition(
            m311_initial, args.m311_frequency, args.m311_iho)
        print(f"height={tmpl['height']} txs={len(txs)} bits={tmpl['bits']} target={target:064x}",flush=True)
        print(f"M-311 runtime: exact SEB, Boolean 640+256 state, nonce multivector, {args.lanes} lanes, {args.workers} workers, initial batch={batch_size}",flush=True)
        while start_nonce < (1 << 32):
            count=min(batch_size,(1 << 32)-start_nonce)
            hits,checked,elapsed=scan_nonce_batch(
                header_prefix,target,start_nonce,count,args.lanes,args.workers,
                m311_controller,templates-1)
            total += checked
            if hits:
                nonce,hashhex,logical_agent,lane=hits[0]
                print(f"M-311 candidate logical_agent={logical_agent} lane={lane} nonce={nonce} hash={hashhex}",flush=True)
                hdr=(struct.pack("<I",version)+prev+txid_root+
                     struct.pack("<I",block_time)+
                     bytes.fromhex(tmpl["bits"])[::-1]+struct.pack("<I",nonce))
                # Reconstruct and independently verify the exact 80-byte header.
                header_bits,target_bits=encode_pow_problem_boolean(hdr,target)
                state=m311_candidate_state(hdr,m311_controller)
                digest=dsha(boolean_bits_to_bytes(state["header_bits"]))
                if state["header_bits"] != header_bits or not m311_candidate_accepts(digest,target_bits,state):
                    raise RuntimeError("independent SHA256d/Boolean candidate recheck failed")
                block=hdr+varint(1+len(txs))+cb_full+b"".join(bytes.fromhex(t["data"]) for t in txs)
                result=rpc(submit_url,submit_auth[0],submit_auth[1],"submitblock",[block.hex()])
                accepted=governor.record_result(result)
                print("BLOCK CANDIDATE SUBMISSION:",repr(result),
                      f"accepted={accepted} accepted_count={governor.accepted_blocks}/"
                      f"{governor.MAX_ACCEPTED_BLOCKS} attempts={governor.submission_attempts}",
                      flush=True)
                if accepted:
                    print("Node returned null: block accepted by this node; independent propagation/chain inclusion is not yet established.",flush=True)
                break
            start_nonce += checked
            if elapsed > 0 and checked > 0:
                boolean_rate=int((896*checked)/elapsed)
                sha_rate=int(checked/elapsed)
                batch_size=min(args.lanes*128,65536,
                               feedback_batch_size(boolean_rate,sha_rate))
            if total % max(1,args.report*1000)==0:
                elapsed_total=time.monotonic()-started
                print(f"hashes={total} rate={total/max(elapsed_total,1):.2f} H/s next_nonce={start_nonce} feedback_batch={batch_size}",flush=True)
            if time.monotonic()-started >= args.refresh:
                break
        if start_nonce >= (1 << 32):
            print("Nonce domain exhausted; refreshing template.",flush=True)
        # Obtain the next template only after the current template scan ends.
        if not governor.limit_reached and (args.max_templates is None or templates < args.max_templates):
            probe=rpc(args.rpcurl,user,password,"getblocktemplate",[{"rules":["segwit"]}])
    print(f"Governor stopped: templates={templates}, hashes={total}, accepted={governor.accepted_blocks}, attempts={governor.submission_attempts}.",flush=True)
if __name__=="__main__":
    main()
