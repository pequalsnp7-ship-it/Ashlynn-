#!/usr/bin/env python3
"""
SPIDER FOUNDRY — Pydroid 3 honest mainnet RPC probe
This is NOT a block solver or miner. It verifies access to a Bitcoin Core node
and displays current network difficulty and best height. No credentials are
hard-coded; credentials are entered locally and never printed.
"""

import json
import urllib.request
import urllib.error
import getpass
import hashlib
import time

def rpc(url, user, password, method, params=None):
    payload = json.dumps({
        "jsonrpc": "1.0", "id": "spider-pydroid",
        "method": method, "params": params or []
    }).encode()
    req = urllib.request.Request(url, payload, {
        "Content-Type": "application/json"
    })
    import base64
    token = base64.b64encode((user + ":" + password).encode()).decode()
    req.add_header("Authorization", "Basic " + token)
    with urllib.request.urlopen(req, timeout=30) as response:
        obj = json.loads(response.read().decode())
    if obj.get("error"):
        raise RuntimeError(obj["error"])
    return obj["result"]

def main():
    print("SPIDER FOUNDRY — Bitcoin Core RPC diagnostic")
    url = input("RPC URL [http://127.0.0.1:8332]: ").strip() or "http://127.0.0.1:8332"
    user = input("RPC username: ").strip()
    password = getpass.getpass("RPC password (input hidden): ")
    try:
        info = rpc(url, user, password, "getblockchaininfo")
        net = rpc(url, user, password, "getnetworkinfo")
        mining = rpc(url, user, password, "getmininginfo")
        print("\nRPC CONNECTION: OK")
        print("Chain:", info.get("chain"))
        print("Height:", info.get("blocks"))
        print("Best block:", info.get("bestblockhash"))
        print("Difficulty:", mining.get("difficulty"))
        print("Network hash rate estimate:", mining.get("networkhashps"), "H/s")
        print("Node version:", net.get("subversion"))
        print("\nThis confirms node connectivity only—not mining or block-solving.")
        print("A phone CPU cannot realistically solo-mine Bitcoin mainnet.")
        print("No polynomial-time algorithm for Bitcoin SHA-256d proof-of-work")
        print("is known; M-311 cannot skip or alter the consensus hash test.")
    except Exception as e:
        print("RPC FAILED:", type(e).__name__, str(e))
        print("Check that Bitcoin Core is reachable and RPC is enabled.")
        print("Do not expose RPC credentials or port 8332 to the public internet.")

if __name__ == "__main__":
    main()
