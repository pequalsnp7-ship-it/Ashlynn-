# OpenTimestamps bridge for Ashlynn NSIS / M-311

This bridge creates a portable OpenTimestamps (`.ots`) proof for an exact Git commit.

## What is committed to the proof

The bridge writes a canonical JSON record containing the repository URL, full Git commit SHA, Git tree SHA, Git commit-time metadata, selected ref, and GitHub Actions run ID. The record is then timestamped with the OpenTimestamps client. Only the record's cryptographic commitment is sent to public calendar servers; the repository contents are not uploaded to those servers.

The `.ots` receipt and matching JSON record are stored under:

```
proofs/opentimestamps/<full-commit-sha>.json
proofs/opentimestamps/<full-commit-sha>.json.ots
```

## Run it

1. Open the repository's **Actions** tab.
2. Select **OpenTimestamps Bitcoin proof**.
3. Choose `stamp`, set `target_ref` to the branch/tag to timestamp, and optionally supply a full 40-character `commit_sha`.
4. Run the workflow. It stamps the manifest, commits the manifest and `.ots` receipt back to the target branch, and also uploads a 90-day Actions artifact.
5. Later, rerun with `upgrade` for that same target ref and commit SHA. Calendar aggregation is asynchronous; an initial receipt may be pending for hours or longer.
6. Once upgraded, rerun with `verify`. A successful verification reports the Bitcoin block attestation.

The workflow needs the repository's normal GitHub Actions `GITHUB_TOKEN` with contents-write permission. It does not need an API key, Bitcoin wallet, or private key.

## Local use

Install the official client:

```bash
python -m pip install --upgrade opentimestamps-client
```

Create a submission:

```bash
python scripts/opentimestamps_bridge.py stamp --repo . --commit <40-character-commit-sha>
```

Upgrade a pending proof after calendar aggregation:

```bash
python scripts/opentimestamps_bridge.py upgrade --repo . --commit <40-character-commit-sha>
```

Verify a completed proof:

```bash
python scripts/opentimestamps_bridge.py verify --repo . --commit <40-character-commit-sha>
```

## Evidence boundaries

- A successful Bitcoin attestation proves that the exact JSON commitment existed no later than the attested Bitcoin block.
- The JSON binds that commitment to a specific Git commit and Git tree. Recompute the Git object IDs and inspect the repository history independently.
- Bitcoin block timestamps have limited time precision; do not present them as an exact wall-clock creation time.
- A timestamp does **not** establish authorship, ownership, inventorship, patent priority, originality, novelty, validity, or mathematical correctness.
- The first `.ots` file is commonly an incomplete submission receipt. It is not a completed Bitcoin proof until it can be upgraded and verified against a Bitcoin block.
- Keep both the exact JSON manifest and its matching `.ots` file. The proof alone does not contain the original document.

The bridge deliberately timestamps a commit identifier rather than claiming that a timestamp certifies the research conclusions.
