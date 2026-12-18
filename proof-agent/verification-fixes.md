# M-311 CI regression fixes

This branch exists to run the repository's source-level regression checks against the current mainline fixes.

- Rational Channel-37 hysteresis proofs now expose the exact strict gap between release and crossing thresholds before deriving contradiction.
- The natural-number descent-chain theorem supplies explicit bounds for both list indices.
- Clifford geometric-product signs use the ordered-basis inversion convention: left-blade basis index i crosses only lower-index right-blade basis vectors.
- Run-43 phase-only tests skip on branches that do not contain the phase-specific Lean modules; they remain active where those modules exist.
- Dashboard publication preserves a static artifact when the repository integration cannot enable GitHub Pages.
