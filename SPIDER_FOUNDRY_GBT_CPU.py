#!/usr/bin/env python3
"""
SPIDER FOUNDRY — Bitcoin Core getblocktemplate CPU miner
Python 3.10+, standard library only.

This is real SHA256d header mining, not a simulator. CPU Python is very slow;
use it to validate the RPC/submission path, not as competitive mining software.
Requires Bitcoin Core with mining RPC enabled and a payout script hex.
"""
import argparse, hashlib, json, os, time, urllib.request, urllib.error, struct

def dsha(b): return hashlib.sha256(hashlib.sha256(b).digest()).digest()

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
    """Decode Bitcoin nBits using Core's SetCompact sign/overflow rules."""
    if not isinstance(bits_hex, str) or len(bits_hex) != 8:
        raise ValueError("nBits must be exactly 8 hexadecimal characters")
    try:
        bits = int(bits_hex, 16)
    except ValueError as exc:
        raise ValueError("nBits is not hexadecimal") from exc
    size = bits >> 24
    word = bits & 0x007fffff
    negative = word != 0 and (bits & 0x00800000) != 0
    overflow = (word != 0 and
                (size > 34 or (word > 0xff and size > 33) or
                 (word > 0xffff and size > 32)))
    if negative:
        raise ValueError("negative compact target")
    if overflow:
        raise ValueError("compact target overflows 256 bits")
    target = (word >> (8 * (3 - size)) if size <= 3
              else word << (8 * (size - 3)))
    if target == 0:
        raise ValueError("compact target is zero")
    if target >= 1 << 256:
        raise ValueError("compact target exceeds 256 bits")
    return target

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
    if not user or not password: raise SystemExit("Set --cookie or both --rpcuser and --rpcpassword")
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
    ap.add_argument("--rpcurl",default="http://127.0.0.1:8332/")
    ap.add_argument("--rpcuser"); ap.add_argument("--rpcpassword")
    ap.add_argument("--cookie",help="Bitcoin Core .cookie file (recommended)")
    ap.add_argument("--payout-script",required=True,help="hex scriptPubKey (get via getaddressinfo)")
    ap.add_argument("--refresh",type=int,default=30,help="refresh template every N seconds")
    ap.add_argument("--report",type=int,default=10)
    args=ap.parse_args()
    payout=bytes.fromhex(args.payout_script)
    if not payout: raise SystemExit("payout script cannot be empty")
    user,password=get_auth(args)
    rpc(args.rpcurl,user,password,"getblockchaininfo",[])
    print("RPC connected. Starting real SHA256d header scan; CPU Python is not competitive.",flush=True)
    total=0
    while True:
        tmpl=rpc(args.rpcurl,user,password,"getblocktemplate",[{"rules":["segwit"]}])
        txs=tmpl["transactions"]
        txid_leaves=[bytes.fromhex(t["txid"])[::-1] for t in txs]
        witness_commitment_script=bytes.fromhex(tmpl.get("default_witness_commitment",""))
        cb_full, cb_txid=coinbase_tx(tmpl["height"],tmpl["coinbasevalue"],payout,witness_commitment_script)
        txid_root=merkle_root([cb_txid]+txid_leaves)
        target=compact_target(tmpl["bits"])
        # Bind the compact nBits decode to Bitcoin Core's independently supplied GBT target.
        template_target=int(tmpl["target"],16)
        if target != template_target:
            raise RuntimeError("GBT target does not match compact nBits decoding")
        version=int(tmpl["version"])
        prev=bytes.fromhex(tmpl["previousblockhash"])[::-1]
        start_nonce=0; started=time.monotonic()
        print(f"height={tmpl['height']} txs={len(txs)} bits={tmpl['bits']} target={target:064x}",flush=True)
        while start_nonce <= 0xffffffff:
            now=int(time.time())
            block_time=max(int(tmpl["mintime"]),min(now,int(tmpl.get("curtime",now))+7200))
            header=(struct.pack("<I",version)+prev+txid_root+
                    struct.pack("<I",block_time)+bytes.fromhex(tmpl["bits"])[::-1]+
                    struct.pack("<I",start_nonce))
            if len(header) != 80:
                raise RuntimeError(f"serialized header is {len(header)} bytes, expected 80")
            digest=dsha(header); total+=1
            if int.from_bytes(digest,"little") <= target:
                block=header+varint(1+len(txs))+cb_full+b"".join(bytes.fromhex(t["data"]) for t in txs)
                result=rpc(args.rpcurl,user,password,"submitblock",[block.hex()])
                print("BLOCK CANDIDATE FOUND; submitblock result:",repr(result),flush=True)
                if result is None: print("Accepted by node (check network/coinbase maturity before any spend).",flush=True)
                break
            start_nonce+=1
            if total % max(1,args.report*1000)==0:
                elapsed=time.monotonic()-started
                print(f"hashes={total} rate={total/max(elapsed,1):.2f} H/s nonce={start_nonce}",flush=True)
            if time.monotonic()-started >= args.refresh:
                break
        else:
            print("Nonce space exhausted; refreshing template.",flush=True)

if __name__=="__main__":
    main()
