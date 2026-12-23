#!/usr/bin/env python3
"""Non-invasive PublicNode Bitcoin RPC capability probe.

Calls getblockchaininfo and getblocktemplate, then submits only malformed
hex ("00") to determine whether submitblock is exposed. It never submits a
valid block and cannot establish permission to submit an accepted block.
"""
import json
import urllib.error
import urllib.request

URL = "https://bitcoin-rpc.publicnode.com/"
def call(method, params):
    body = json.dumps({"jsonrpc": "2.0", "id": method, "method": method, "params": params}).encode()
    req = urllib.request.Request(URL, body, {"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=25) as response:
            raw = response.read().decode("utf-8", "replace")
            return response.status, json.loads(raw)
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", "replace")
        raise RuntimeError(f"{method}: HTTP {exc.code}: {detail}") from exc

status, chain = call("getblockchaininfo", [])
assert status == 200 and chain.get("result", {}).get("chain") == "main", chain
assert not chain["result"].get("initialblockdownload"), "PublicNode reports initial block download"
print("PASS: getblockchaininfo reports synchronized Bitcoin Mainnet")

status, template = call("getblocktemplate", [{"rules": ["segwit"]}])
assert status == 200 and isinstance(template.get("result"), dict), template
print("PASS: getblocktemplate is exposed; template height =", template["result"].get("height"))

status, submit = call("submitblock", ["00"])
assert status == 200, submit
error = submit.get("error")
result = submit.get("result")
message = str(error or result or "")
assert message and ("decode" in message.lower() or "block" in message.lower() or error), submit
assert error is None or error.get("code") != -32601, submit
print("PASS: submitblock method is exposed and processed the deliberately malformed probe.")
print("LIMIT: this does NOT prove that a valid block would be accepted; no valid block was submitted.")
