# SPIDER FOUNDRY — public Bitcoin RPC setup

The miner can read a Mainnet template from a public Bitcoin Core-compatible endpoint and submit a completed block to either that same endpoint or a separate authorized Bitcoin Core node.

## Provider choice

- **PublicNode Mainnet read/template endpoint:** `https://bitcoin-rpc.publicnode.com/`
- **Pimlico:** not compatible with Bitcoin Core mining RPC. Pimlico's documented interface is for EVM account-abstraction bundler/paymaster calls, not Bitcoin `getblocktemplate` or `submitblock`.
- A public endpoint may restrict mining or submission methods. Template access does not imply permission to submit blocks. For dependable submission, use a node you control or an explicitly authorized provider endpoint.

## Run with PublicNode

The default payout script is set to the user-provided Mainnet address `bc1q97zwu5tfzfz9e6c3jkjhecrcrp5cec00slj6rp` (P2WPKH). Its scriptPubKey is `00142f84ee516912445ceb1195a57ce07818698ce1ef`. Override it with `--payout-script <SCRIPT_PUBKEY_HEX>` if needed.

```sh
python SPIDER_FOUNDRY_GBT_CPU.py
```

The default read endpoint is PublicNode. It is unauthenticated and rate-limited. The miner checks that the endpoint reports Bitcoin Mainnet, is not in initial block download, and serves `getblocktemplate`.

## Separate template and submission endpoints

If the public endpoint permits template reads but not block submission, configure a separate authorized Mainnet submission node. Both endpoints must report the same best-block hash before mining starts.

```sh
export BITCOIN_RPC_URL="https://bitcoin-rpc.publicnode.com/"
export BITCOIN_SUBMIT_RPC_URL="https://YOUR_AUTHORIZED_BITCOIN_CORE_RPC/"
export BITCOIN_SUBMIT_RPC_USER="YOUR_RPC_USER"
export BITCOIN_SUBMIT_RPC_PASSWORD="YOUR_RPC_PASSWORD"
python SPIDER_FOUNDRY_GBT_CPU.py --payout-script <SCRIPT_PUBKEY_HEX>
```

Alternatively, use a local Bitcoin Core node and its cookie file:

```sh
python SPIDER_FOUNDRY_GBT_CPU.py \
  --rpcurl http://127.0.0.1:8332/ \
  --cookie ~/.bitcoin/.cookie \
  --payout-script <SCRIPT_PUBKEY_HEX>
```

For a separate submission node, set `--submit-rpcurl` and its `--submit-rpcuser` / `--submit-rpcpassword`, or `--submit-cookie`. Keep credentials in environment variables or local protected files; never commit them.

## What the four-block governor means

The process stops after four `submitblock` calls return JSON `null`, Bitcoin Core's accepted response. Rejections, stale results, and duplicates do not count. Acceptance by one node is not proof of independent propagation or eventual chain inclusion.

## Important performance limit

This is a correctness/integration prototype using Python's standard-library SHA-256 implementation. It is not competitive with specialized ASIC mining hardware. Public RPC is suitable for connectivity experiments, not high-throughput nonce scanning. No Mainnet block is claimed until an actual candidate is independently validated and accepted.
