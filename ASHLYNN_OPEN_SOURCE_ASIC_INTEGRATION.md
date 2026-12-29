# Ashlynn NSIS / M-311 — open-source ASIC solo-mining integration

## Architecture

`Bitcoin Core (mainnet)` → `CKPool solo / Stratum V1` → one or more ASIC miners.

Ashlynn's Python/Lean SHA-256d work remains the independent reference and audit path.
The ASIC itself performs the high-rate SHA-256d nonce search. The ASIC receives
Stratum jobs; it does not receive M-311 Boolean states or Lean proofs. CKPool
validates submitted shares and submits a full candidate block to Bitcoin Core.
A share accepted by CKPool is not a Bitcoin block; only a block accepted by the
Bitcoin network earns the block reward.

## Open-source components

- CKPool solo: https://github.com/ckolivas/ckpool
- CKPool local solo guide: https://github.com/ckolivas/ckpool/blob/master/README-SOLOMINING.md
- Bitaxe hardware and firmware: https://github.com/bitaxeorg
- ESP-Miner / AxeOS: https://github.com/bitaxeorg/ESP-Miner

Bitaxe families include BM1397 (Max), BM1366 (Ultra), BM1368 (Supra), and BM1370
(Gamma / Gamma Turbo). Check the exact board revision and supported firmware before
flashing. This integration does not flash firmware or change ASIC voltage/frequency.

## 1. Set up local CKPool solo

Use a dedicated Linux host on the same LAN as the miners. Run a fully synchronized
Bitcoin Core node and CKPool in solo mode. Follow CKPool's upstream
README-SOLOMINING.md for the matching Bitcoin Core version. The current upstream
guide describes an installer for Bitcoin Core 32.x and CKPool with Stratum V1 on
port 3333 and V2 on 3336; verify current compatibility before installation.

Important:
- Do not expose Bitcoin Core RPC (normally 8332) to the public internet.
- Keep RPC bound to localhost and give CKPool only the RPC permissions it needs.
- Allow inbound TCP 3333 from the miner LAN only. Use 3336 only for miners that
  explicitly support the CKPool Stratum V2 endpoint.
- Wait for Bitcoin Core initial synchronization and CKPool startup before connecting
  miners.
- CKPool solo username is the payout Bitcoin address, optionally followed by a
  worker suffix; password can be `x`.
- Back up node data and CKPool configuration. Verify installer scripts and releases
  before executing them with elevated privileges.

## 2. Bitaxe / AxeOS

ESP-Miner supports configuration through AxeOS REST API. This repository includes
`ASHLYNN_ASIC_BRIDGE.py`, a small standard-library helper that can inspect a Bitaxe
and, when explicitly asked, configure Stratum V1 pool slot 0.

Read-only inspection:

```bash
python3 ASHLYNN_ASIC_BRIDGE.py --device 192.168.1.50
```

Configure a local CKPool (replace host and address):

```bash
python3 ASHLYNN_ASIC_BRIDGE.py \
  --device 192.168.1.50 \
  --pool-host 192.168.1.10 --pool-port 3333 \
  --btc-address YOUR_BITCOIN_ADDRESS --worker ashlynn-01 \
  --apply
```

If AxeOS admin authentication is enabled, add `--password`. The helper does not
store credentials. It reads device information first, changes only the selected
pool slot, and reads device information again. Review output before relying on it.

You can also configure the pool manually in AxeOS:
- Protocol: Stratum V1
- URL: CKPool host LAN IP
- Port: 3333
- Username: payout address.worker-name
- Password: x

## 3. Antminer and other Stratum ASICs

For any Antminer or other device with Stratum V1 support, use its own miner UI:
- URL: `stratum+tcp://CKPOOL_LAN_IP:3333` (or host + port fields)
- Worker/user: `YOUR_BITCOIN_ADDRESS.worker-name`
- Password: `x`

Exact menu names differ by model and firmware. Do not flash Bitaxe firmware onto an
Antminer. Do not use a pool URL from a public service if the goal is self-hosted solo
mining.

## 4. M-311 boundary

The miner's 80-byte Bitcoin header is the canonical serialized input. Boolean
encoding can be used for M-311 representation and analysis, but SHA-256d consensus
verification must remain exact and independent. The checked-in Entry11 Lean module
defines controller invariants; it does not demonstrate that rotor coordinates bias
SHA-256 outcomes or improve ASIC hash rate. The original Newton Rotor recurrence
must be source-recovered before it is connected as a live controller.

Do not route ASIC nonce generation through an unverified heuristic. A candidate
block must pass Bitcoin Core and network consensus regardless of any M-311 score.

## 5. Operational checks

1. Confirm Bitcoin Core reports `chain=main` and is fully synchronized.
2. Confirm CKPool is running in local solo mode and listening on the LAN Stratum port.
3. Confirm each miner connects and reports accepted shares / stable hashrate.
4. Monitor ASIC temperature, fan, power, and hardware errors using vendor/AxeOS
   telemetry. Avoid overclocking until cooling and power limits are known.
5. Confirm CKPool reports a solved block and Bitcoin Core accepts it; then verify
   the block is on the active chain.

A working Stratum connection and accepted shares do not guarantee a block. Solo
mining has a very low probability of finding a block unless total hashrate is large.


## Automatic Bitaxe Gamma discovery

If the miner's IP address is unknown, use the read-only LAN discovery helper.
It scans the local IPv4 /24 by default and identifies devices only when AxeOS
reports both a Gamma board and BM1370 ASIC. It does not write settings.

```bash
python3 ASHLYNN_DISCOVER_BITAXE_GAMMA.py
```

If your LAN uses a different subnet, specify it explicitly:

```bash
python3 ASHLYNN_DISCOVER_BITAXE_GAMMA.py --network 192.168.1.0/24
```

After it prints the Gamma IP, pass that IP to `ASHLYNN_ASIC_BRIDGE.py` for
read-only inspection, then use `--apply` only when the CKPool host and payout
address are correct. Discovery is limited to 1,024 addresses and HTTP AxeOS;
it does not bypass Wi-Fi isolation, VLANs, firewall rules, or authentication.


## One-command Gamma launcher

The repository also includes `ASHLYNN_GAMMA_LAUNCHER.py`. From a terminal in
the repository directory, run:

```bash
python3 ASHLYNN_GAMMA_LAUNCHER.py
```

This runs discovery and read-only telemetry through the existing helper scripts.
It does not install packages or change miner settings. Once a local CKPool host
and payout address have been independently confirmed, pool configuration is
explicitly opt-in:

```bash
python3 ASHLYNN_GAMMA_LAUNCHER.py --pool-host 192.168.1.10 --btc-address YOUR_BITCOIN_ADDRESS --apply
```

Replace both example values. If AxeOS password authentication is enabled, set
the `BITAXE_PASSWORD` environment variable before launching; the password is
not written to the command line or saved by the launcher. The CKPool host must
be the host's LAN address, not loopback. The launcher only reports setup and
telemetry; accepted shares must still be confirmed in CKPool logs.
