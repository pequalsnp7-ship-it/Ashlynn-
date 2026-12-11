# Ashlynn Private Invention Vault (MVP)

## Security posture
- Keep this repository private and restrict collaborators/Actions permissions.
- Private repo access control is not end-to-end encryption. Use a separate encrypted deployment/storage volume and backups.
- Disclosure payloads are Fernet-encrypted in SQLite. Metadata/event hashes remain visible locally; avoid sensitive metadata.
- Generate a key locally and store it in a secret manager/environment variable, never in git:
  `python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"`
- Bind to 127.0.0.1 for initial testing. Do not expose this MVP to the internet; it lacks authentication, rate limits, hardened migrations, and security review.
- Keep key backups separately. Losing the key means encrypted disclosure payloads cannot be recovered.

## Run locally
```bash
python -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
export VAULT_KEY='(securely set generated key)'
uvicorn app:app --host 127.0.0.1 --port 8765
```
Health: GET /health. POST JSON to /disclosures. GET /events/verify checks local append-only hash chain.

## Scope and limitations
This stores private disclosures, verifies payload hashes, and maintains a tamper-evident local event chain. It does **not** publish a blockchain anchor, create a USPTO application, establish a filing date, or qualify manufacturing compliance. Do not use as legal evidence without independent validation and appropriate counsel. Manufacturing status is evidence completeness only, never certification.

Before production: add authenticated user/role access, CSRF/CORS policy as applicable, encrypted backups, key rotation/recovery, audit export, dependency pinning/SBOM, security review, and externally witnessed timestamp anchoring. Integrations require approved credentials and human-controlled filing/release gates.
