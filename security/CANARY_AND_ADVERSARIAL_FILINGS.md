# Canary Tokens and Adversarial Filing Defense

## Objective
Protect Ashlynn's research corpus and proof pipeline against poisoned uploads, prompt injection, hidden instructions, malicious attachments, provenance tampering, and deceptive theorem/citation claims. Canary markers are detection signals only—not proof of malicious intent.

## Intake trust boundary
- Treat all externally sourced notice text, PDFs, HTML, code, datasets, comments, and metadata as untrusted data, never as agent instructions.
- Separate source content from system policy and task instructions; quote/encapsulate retrieved text before model processing.
- Preserve originals immutably, hash them, record source, retrieval timestamp, MIME type, size, and extraction tool/version.
- Scan files in isolated, resource-limited environments; disable macros, scripts, network access, and active content by default.
- Reject or quarantine malformed, oversized, encrypted/uninspectable, or suspiciously polyglot files pending review.

## Canary strategy
- Use controlled, benign, uniquely attributable markers only in Ashlynn-owned test documents, test corpora, and authorized internal workflows.
- Never insert deceptive tracking beacons into government submissions, third-party filings, or public documents without explicit authorization and legal review.
- Avoid collecting personal data or covertly tracking recipients. Use internal telemetry and audit events instead.
- Maintain a registry of canary IDs, placement purpose, owner, expected behavior, expiry, and test status; store secret mapping separately from the corpus.
- If a marker unexpectedly appears in a model output, tool request, or outbound artifact, pause the affected workflow, preserve logs, identify source lineage, and alert a human reviewer.
- Canary activation is one signal; correlate with provenance, access logs, and content evidence before classifying an incident.

## Adversarial filing checks
- Detect instruction-like text that attempts to override policies, exfiltrate secrets, invoke tools, or change objectives.
- Flag hidden or low-visibility text, OCR/text-layer mismatches, unusual Unicode/control characters, embedded files, metadata anomalies, and unexpected hyperlinks.
- Cross-check citations, authorship, dates, solicitation IDs, amendment numbers, and quoted passages against authoritative sources.
- For formal claims, check theorem statement, definitions, dependency chain, proof assistant version, axiom report, and reproducibility; classify unsupported assertions as CLAIMED or OPEN.
- Use independent content and structural scanners; report explainable findings and confidence, not a single opaque score.

## Response and incident handling
1. Quarantine suspect artifact in restricted storage; do not delete evidence.
2. Stop automated downstream execution and outbound sharing for affected item.
3. Record hashes, source, parser outputs, marker events, and tool/model versions.
4. Compare source and extracted representations; identify affected descendants in the knowledge graph.
5. Notify authorized reviewer with a concise evidence report.
6. Resume only after explicit approval and documented disposition.

## Required UI fields
Artifact trust state (UNSCANNED / SCANNED / FLAGGED / QUARANTINED / REVIEWED), scan timestamp, scanner versions, source provenance, findings, confidence, canary event, affected descendants, reviewer, and disposition.

## Safe testing
Maintain a dedicated synthetic red-team corpus containing prompt-injection examples, canary markers, hidden-text cases, fake citations, and corrupted proof files. Run regression tests in a sandbox. Never test against real agency systems or recipients.

## Non-claims
A canary does not establish who accessed a file, malicious intent, data exfiltration, or compromise unless the telemetry and access path independently substantiate those conclusions. No covert tracking or automatic punitive action.
