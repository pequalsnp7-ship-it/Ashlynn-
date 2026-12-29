# Ashlynn NSIS / M-311 Bitcoin miner

Recovered integrated source on branch `m311-recovered-operational-miner-20261228`.

## Files
- `ashlynn_nsis_m311_solo.py`: integrated NSIS rotor, population/eigenvalue selector, SEB/IHO/Grassmannian components, Stratum pool mode, and direct Bitcoin Core solo mode.
- `m311_boolean_state.py`: strict 311-coordinate Boolean state codec over (P^*=2^{311}-45).

## Direct Bitcoin Core solo mode
Requires a synchronized Bitcoin Core mainnet node with RPC access and a payout address you control.

Environment:
- `BITCOIN_CORE_RPC_URL` (default `http://127.0.0.1:8332/`)
- `BITCOIN_CORE_COOKIE` (path to Core's RPC cookie; recommended), or `BITCOIN_CORE_RPC_USER` and `BITCOIN_CORE_RPC_PASSWORD`
- `PAYOUT_ADDRESS` (required)
- `WORKERS` (default 100 processes; set to a value your machine can sustain)
- `TARGET_BLOCKS` (default 5 local-node-accepted blocks)
- `TEMPLATE_REFRESH_SECONDS` (default 30)

Run: `python ashlynn_nsis_m311_solo.py --solo`

## Pool mode
Set `POOL_ADDRESS`, `WORKER_NAME`, `POOL_PASSWORD`, `POOL_HOST`, `POOL_PORT`, and `WORKERS`; run `python ashlynn_nsis_m311_solo.py --pool`.

## Mining boundary
The rotor and M-311 population components schedule candidate lanes. Bitcoin consensus is still checked with exact SHA-256d for every candidate. The rotor does not shortcut SHA-256d or improve the per-hash probability. Python CPU hashing is not competitive with dedicated ASIC hardware. Pool acceptance and local Core acceptance are distinct; neither alone proves public-chain confirmation or payout.
