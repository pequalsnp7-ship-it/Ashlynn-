#!/usr/bin/env python3
"""
SPIDER FOUNDRY — Bitcoin Core getblocktemplate CPU miner
Python 3.10+, standard library only.

This is real SHA256d header mining, not a simulator. CPU Python is very slow;
use it to validate the RPC/submission path, not as competitive mining software.
Requires Bitcoin Core with mining RPC enabled and a payout script hex.
The process enforces a hard cap of four node-accepted block submissions.
"""
import argparse, hashlib, json, os, time, urllib.request, urllib.error, struct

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


# Runtime mirror of the Lean Entry11 SEB state contract. The Lean module is
# the formal specification; this adapter makes the same state transition
# explicit in the Python miner and checks its invariants before hashing.
CHANNEL_CROSSING = 588.8
SEB_RELEASE_THRESHOLD = 588.75
IHO_LOWER = 4.2
IHO_UPPER = 4.5
LOW_MULTIPLIER = 32.0
HIGH_MULTIPLIER = 33.5


class M311ControllerState:
    def __init__(self, frequency=14.4, mode="low", multiplier=32.0,
                 cycle=0, iho_index=4.35):
        self.frequency = float(frequency)
        self.mode = mode
        self.multiplier = float(multiplier)
        self.cycle = int(cycle)
        self.iho_index = float(iho_index)
        self.validate()

    def validate(self):
        if self.frequency < 14.4:
            raise ValueError("M-311 controller frequency is below Channel 37 start")
        if self.mode not in ("low", "high"):
            raise ValueError("M-311 mode must be low or high")
        expected = LOW_MULTIPLIER if self.mode == "low" else HIGH_MULTIPLIER
        if self.multiplier != expected:
            raise ValueError("M-311 multiplier does not match the SEB mode")
        if not IHO_LOWER <= self.iho_index <= IHO_UPPER:
            raise ValueError("M-311 IHO coordinate is outside the exact [4.2, 4.5] band")
        if self.cycle < 0:
            raise ValueError("M-311 cycle must be nonnegative")


def m311_seb_transition(state, next_frequency=None, next_iho=None):
    """Apply the Entry11 SEB hysteresis transition and preserve header semantics."""
    frequency = state.frequency if next_frequency is None else float(next_frequency)
    iho_index = state.iho_index if next_iho is None else float(next_iho)
    if frequency < 14.4:
        raise ValueError("next M-311 frequency is below Channel 37 start")
    if not IHO_LOWER <= iho_index <= IHO_UPPER:
        raise ValueError("next M-311 IHO coordinate is outside [4.2, 4.5]")
    if state.mode == "low":
        mode = "high" if frequency >= CHANNEL_CROSSING else "low"
    else:
        mode = "low" if frequency <= SEB_RELEASE_THRESHOLD else "high"
    multiplier = HIGH_MULTIPLIER if mode == "high" else LOW_MULTIPLIER
    return M311ControllerState(frequency, mode, multiplier,
                               state.cycle + 1, iho_index)


def m311_candidate_state(header, controller):
    """Join the exact 640-bit header encoding to the transitioned NSIS state."""
    bits = bytes_to_boolean_bits(header)
    if len(bits) != 640:
        raise AssertionError("M-311 Bitcoin state must contain 640 header bits")
    controller.validate()
    return {"header_bits": bits, "controller": controller}


def m311_candidate_accepts(digest, target_bits, candidate):
    """Apply controller admissibility AND the independent Boolean PoW predicate."""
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
def compact_target(bits_hex):
    bits=int(bits_hex,16); exp=bits>>24; mant=bits&0x007fffff
    return mant << (8*(exp-3)) if exp>=3 else mant >> (8*(3-exp))
def merkle_root(leaves):
    if not leaves: return b"\x00"*32
    layer=list(leaves)
    while len(layer)>1:
        if len(layer)&1: layer.append(layer[-1])
        layer=[dsha(layer[i]+layer[i+1]) for i in range(0,len(layer),2)]
    return layer[0]
def rpc(url, user, password, method, params):
    payload=json.dumps({"jsonrpc":"2.0","id":"spider","method":method,"params":params}).encode()
    req=urllib.request.Request(url,payload,{"Content-Type":"application/json"})
    if user and password:
        import base64
        req.add_header("Authorization","Basic "+base64.b64encode((user+":"+password).encode()).decode())
    try:
        with urllib.request.urlopen(req,timeout=90) as r: obj=json.loads(r.read())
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
def coinbase_tx(height, value, payout_script, witness_commitment):
    # BIP34 height prefix, unique extranonce, plus recognizable tag.
    height_push=push(scriptnum(height))
    extranonce=os.urandom(8)
    sigscript=height_push+push(extranonce)+push(b"SPIDER-M311")
    if not 2 <= len(sigscript) <= 100: raise ValueError("coinbase scriptSig length invalid")
    txin=(b"\x00"*32+struct.pack("<I",0xffffffff)+varint(len(sigscript))+sigscript+
          struct.pack("<I",0xffffffff))
    outs=[struct.pack("<Q",value)+varint(len(payout_script))+payout_script]
    if witness_commitment:
        outs.append(struct.pack("<Q",0)+varint(len(witness_commitment))+witness_commitment)
    output_ser=varint(len(outs))+b"".join(outs)
    # Stripped serialization is used for txid.
    stripped=struct.pack("<I",2)+varint(1)+txin+output_ser+struct.pack("<I",0)
    # SegWit serialization, witness reserved value is 32 zero bytes.
    full=(struct.pack("<I",2)+b"\x00\x01"+varint(1)+txin+output_ser+
          b"\x01\x20"+b"\x00"*32+struct.pack("<I",0))
    return full, dsha(stripped)
def main():
    ap=argparse.ArgumentParser(description="Solo CPU miner against Bitcoin Core GBT")
    ap.add_argument("--rpcurl",default=os.environ.get("BITCOIN_RPC_URL","https://bitcoin-rpc.publicnode.com/"), help="Bitcoin Core-compatible HTTPS endpoint; defaults to PublicNode Mainnet")
    ap.add_argument("--rpcuser",default=os.environ.get("BITCOIN_RPC_USER")); ap.add_argument("--rpcpassword",default=os.environ.get("BITCOIN_RPC_PASSWORD"))
    ap.add_argument("--cookie",default=os.environ.get("BITCOIN_RPC_COOKIE"),help="Bitcoin Core .cookie file (for self-hosted node)")
    ap.add_argument("--submit-rpcurl",default=os.environ.get("BITCOIN_SUBMIT_RPC_URL"),help="Optional separate node endpoint for submitblock; must be on the same Mainnet tip")
    ap.add_argument("--submit-rpcuser",default=os.environ.get("BITCOIN_SUBMIT_RPC_USER")); ap.add_argument("--submit-rpcpassword",default=os.environ.get("BITCOIN_SUBMIT_RPC_PASSWORD"))
    ap.add_argument("--submit-cookie",default=os.environ.get("BITCOIN_SUBMIT_RPC_COOKIE"),help="Optional cookie for separate submission node")
    ap.add_argument("--payout-script",default="00142f84ee516912445ceb1195a57ce07818698ce1ef",help="hex scriptPubKey; defaults to the user-provided Mainnet P2WPKH address")
    ap.add_argument("--refresh",type=int,default=30,help="refresh template every N seconds")
    ap.add_argument("--report",type=int,default=10)
    ap.add_argument("--m311-frequency",type=float,default=14.4,
                    help="M-311 next Channel 37 controller frequency")
    ap.add_argument("--m311-iho",type=float,default=4.35,
                    help="M-311 next IHO coordinate; must be in [4.2, 4.5]")
    args=ap.parse_args()
    payout=bytes.fromhex(args.payout_script)
    if not payout: raise SystemExit("payout script cannot be empty")
    user,password=get_auth(args)
    chain=rpc(args.rpcurl,user,password,"getblockchaininfo",[])
    if chain.get("chain") != "main":
        raise SystemExit("Refusing to mine: endpoint is not Bitcoin Mainnet (chain="+str(chain.get("chain"))+")")
    if chain.get("initialblockdownload"):
        raise SystemExit("Refusing to mine: RPC node is still in initial block download")
    print("Bitcoin Mainnet RPC connected at height "+str(chain.get("blocks"))+".",flush=True)
    print("Checking getblocktemplate permission before scanning...",flush=True)
    probe=rpc(args.rpcurl,user,password,"getblocktemplate",[{"rules":["segwit"]}])
    submit_url=args.submit_rpcurl or args.rpcurl
    if args.submit_rpcurl or args.submit_cookie or args.submit_rpcuser or args.submit_rpcpassword:
        submit_auth=get_auth(argparse.Namespace(rpcuser=args.submit_rpcuser,rpcpassword=args.submit_rpcpassword,cookie=args.submit_cookie))
    else:
        submit_auth=(user,password)
    submit_chain=rpc(submit_url,submit_auth[0],submit_auth[1],"getblockchaininfo",[])
    if submit_chain.get("chain") != "main" or submit_chain.get("initialblockdownload"):
        raise SystemExit("Refusing submission endpoint: it must be synchronized Bitcoin Mainnet")
    if submit_chain.get("bestblockhash") != chain.get("bestblockhash"):
        raise SystemExit("Refusing mismatched RPC endpoints: template and submission nodes are on different tips")
    print("Template RPC is available; template height="+str(probe.get("height"))+".",flush=True)
    print("Submission RPC is Mainnet and matches the template node tip.",flush=True)
    print("Starting real SHA256d header scan; CPU Python is not competitive.",flush=True)
    total=0; last_report=time.monotonic()
    governor=FourBlockGovernor()
    print(f"Four-block governor armed: maximum {governor.MAX_ACCEPTED_BLOCKS} accepted blocks.",flush=True)
    while not governor.limit_reached:
        tmpl=probe
        probe=None
        txs=tmpl["transactions"]
        txid_leaves=[bytes.fromhex(t["txid"])[::-1] for t in txs]
        wtxid_leaves=[bytes.fromhex(t.get("hash",t["txid"]))[::-1] for t in txs]
        witness_commitment_script=bytes.fromhex(tmpl.get("default_witness_commitment",""))
        # GBT's default commitment is based on zero coinbase wtxid and zero reserved value.
        cb_full, cb_txid=coinbase_tx(tmpl["height"],tmpl["coinbasevalue"],payout,witness_commitment_script)
        txid_root=merkle_root([cb_txid]+txid_leaves)
        target=compact_target(tmpl["bits"])
        # Apply the Entry11 SEB transition before constructing nonce candidates.
        # The header is then encoded into the same 640-bit state consumed by
        # the formal Lean bridge; the SHA-256d target check remains independent.
        m311_initial = M311ControllerState()
        m311_controller = m311_seb_transition(
            m311_initial, args.m311_frequency, args.m311_iho)
        version=int(tmpl["version"])
        prev=bytes.fromhex(tmpl["previousblockhash"])[::-1]
        start_nonce=0; started=time.monotonic()
        print(f"height={tmpl['height']} txs={len(txs)} bits={tmpl['bits']} target={target:064x}",flush=True)
        while start_nonce <= 0xffffffff:
            now=int(time.time())
            # Keep time within template's permitted range; refresh if template expires.
            block_time=max(int(tmpl["mintime"]),min(now,int(tmpl.get("curtime",now))+7200))
            header=(struct.pack("<I",version)+prev+txid_root+
                    struct.pack("<I",block_time)+bytes.fromhex(tmpl["bits"])[::-1]+
                    struct.pack("<I",start_nonce))
            # Stage 1: encode the complete 80-byte header and target as Boolean state.
            header_bits, target_bits = encode_pow_problem_boolean(header, target)
            # Join the Boolean header and transitioned Ashlynn NSIS state.
            # The runtime adapter mirrors the Lean Entry11 SEB transition.
            m311_state = m311_candidate_state(header, m311_controller)
            if m311_state["header_bits"] != header_bits:
                raise AssertionError("M-311/Boolean header bridge mismatch")
            # Stage 2: evaluate SHA-256d independently on the exact reconstructed header.
            digest=dsha(boolean_bits_to_bytes(m311_state["header_bits"])); total+=1
            if m311_candidate_accepts(digest, target_bits, m311_state):
                block=header+varint(1+len(txs))+cb_full+b"".join(bytes.fromhex(t["data"]) for t in txs)
                result=rpc(submit_url,submit_auth[0],submit_auth[1],"submitblock",[block.hex()])
                accepted=governor.record_result(result)
                print("BLOCK CANDIDATE SUBMISSION:",repr(result),
                      f"accepted={accepted} accepted_count={governor.accepted_blocks}/"
                      f"{governor.MAX_ACCEPTED_BLOCKS} attempts={governor.submission_attempts}",
                      flush=True)
                if accepted:
                    print("Node returned null: block accepted by this node; independent propagation/chain inclusion is not yet established.",flush=True)
                if governor.limit_reached:
                    print("FOUR-BLOCK GOVERNOR: accepted-block cap reached; mining stopped.",flush=True)
                break
            start_nonce+=1
            if total % max(1,args.report*1000)==0:
                elapsed=time.monotonic()-started
                print(f"hashes={total} rate={total/max(elapsed,1):.2f} H/s nonce={start_nonce}",flush=True)
            if time.monotonic()-started >= args.refresh:
                break
        else:
            print("Nonce space exhausted; refreshing template.",flush=True)
        # Obtain the next template only after the current template scan ends.
        if not governor.limit_reached:
            probe=rpc(args.rpcurl,user,password,"getblocktemplate",[{"rules":["segwit"]}])
    print(f"Governor stopped: accepted={governor.accepted_blocks}, attempts={governor.submission_attempts}.",flush=True)
if __name__=="__main__":
    main()
