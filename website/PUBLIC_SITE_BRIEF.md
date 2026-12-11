# Ashlynn NSIS public website — positioning and safety requirements

Create a responsive, accessible public website explaining Ashlynn NSIS/M-311 in plain language and rigorous technical language. The site should communicate current verified work, long-term ambitions, and evidence distinctions without presenting conjectures as established science.

## Audience and purpose
Researchers, engineers, potential U.S. manufacturing partners, funders, public agencies, patent counsel, and interested public. Explain the project as a research framework exploring mathematical representations, Boolean state, geometry, spectral participation, information constraints, and M-311 dynamics to investigate whether complex problems expose simpler structure under alternative formulations.

## Required pages
- Home: mission, concise plain-language explanation, clear status labels.
- How it works: Boolean problem encoding; proposed representation/projection onto M-311 structures; candidate generation/evolution; decoding; independent verification; complexity accounting.
- Research: documented hypotheses, experiments, counterexamples, open proof obligations, reproducible artifacts, Lean 4 kernel evidence.
- Proof & evidence ledger: distinguish KERNEL-CHECKED, VERIFIED-COMPUTATION, EXPERIMENTAL, CLAIMED/REPORTED, OPEN, and REFUTED; include source commits, theorem names, assumptions, Lean version, and reproducible commands.
- Inventions & IP: describe private invention intake and drafting workflow; no confidential details, unpublished claims, contributor personal data, keys, or raw disclosures on public pages.
- U.S. supply chain & manufacturing: domestic sourcing preference, resilience, supplier qualification, and evidence-based readiness; do not imply “Made in USA” or compliance without substantiation.
- Future roadmap: proof engine and Lean integration; persistent evidence warehouse; representation-discovery research; private encrypted invention vault; verified timestamp anchoring; attorney-reviewable USPTO preparation; manufacturing dossiers; opportunity and public research monitoring; accessible dashboard.
- Partners & opportunities: collaboration and contact route, U.S. supplier/manufacturing interest, funding opportunities.
- Governance/security: responsible disclosure, privacy, human approval gates, auditability, and defensive/authorized research.

## Scientific and legal integrity
- Never claim P=NP, universal polynomial-time solving, or a completed kernel proof absent a precise theorem and independently reproducible Lean kernel check.
- Do not conflate empirical performance with worst-case complexity.
- Explain that a projection/representation must preserve Boolean semantics and account for encoding/decoding/precision/verification costs.
- Avoid claiming patent issuance, filing dates, inventorship, ownership, novelty, or manufacturing certification without authoritative evidence.
- No fabricated metrics, partnerships, awards, federal endorsement, user testimonials, or live monitoring.
- Keep U.S.-supply-chain priority as an evidenced design objective, not an unsubstantiated certification.

## UX and accessibility
Responsive mobile-first, WCAG 2.2 AA target, keyboard accessible, readable contrast, reduced-motion support, plain-language summaries, definitions/tooltips, and downloadable accessible research notes. Do not require animation to understand the system.

## Security
Public website must be isolated from private vault and internal research services. No public access to vault API, database, secrets, unpublished patent materials, internal telemetry, private repository, or contributor records. Use static/public sanitized content unless security-reviewed API endpoints are intentionally exposed. Deploy with TLS, secure headers, minimal analytics, privacy notice, backups, dependency scanning, and reviewed release process.

## Honest status display
Every feature must have a state: PLANNED, SPECIFIED, IMPLEMENTED, TESTED, DEPLOYED, or VERIFIED. Show last checked timestamp and evidence URL for VERIFIED/DEPLOYED claims. Never display a static demo as live telemetry.

## Deliverables
Public website source, content, tests, deployment configuration, accessibility checks, and a preview URL only after a real deployment. Keep deployment credentials in provider secrets, not Git.
