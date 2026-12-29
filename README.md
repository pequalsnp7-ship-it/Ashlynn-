# Ashlynn NSIS / M-311

Private development repository for the Ashlynn NSIS / M-311 Bitcoin mining framework.

## ASIC Stratum V1 integration

ASHLYNN_M311_ASIC_STRATUM_PROXY.py is a transparent Stratum V1 relay for SHA-256 ASICs.

- The ASIC retains its own SHA-256d engine, nonce scheduler, and hardware work allocation.
- The proxy relays Stratum messages and worker credentials unchanged to the upstream pool.
- M-311 observes the three most recent distinct block-template tips and calculates step-64 snap telemetry for each job.
- Standard five-parameter mining.submit messages receive an independent local header/share-target precheck. The proxy never changes a submitted share; the pool remains authoritative.
- Submissions with unsupported/version-rolling fields or incomplete context are relayed unchanged and marked UNVERIFIED locally.
- A pool-accepted share is not necessarily a Bitcoin block. A network-target hit is reported separately.

### Start the proxy

Python 3.10+; standard library only. From the repository directory:

    python ASHLYNN_M311_ASIC_STRATUM_PROXY.py --listen 127.0.0.1 --port 3334 --upstream stratum.ckpool.org --upstream-port 3333

Configure an ASIC on the same machine to use 127.0.0.1:3334 as its Stratum server and enter the pool worker username/password in the ASIC's normal pool settings.

For a separate ASIC on a trusted LAN, bind to the host's LAN interface (or 0.0.0.0) and firewall TCP port 3334 so only the ASIC can reach it. The proxy has no downstream authentication layer; do not expose it to the public internet.

If the upstream pool supports TLS, add --upstream-tls and use its TLS port.

### Verification boundary

M-311 snap state is coordination/telemetry, not a SHA-256 predictor and not a replacement for ASIC nonce allocation. Bitcoin's 80-byte header, SHA-256d, compact network target, and pool acceptance rules remain unchanged. Validate with one ASIC on a low-risk test configuration before expanding to multiple miners.
