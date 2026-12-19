# Ashlynn NSIS / M-311

**Project authorship and credit: Dylan Lawrence and Ailene Holmes.**

Ashlynn NSIS / M-311 is the research and development project identified by these authors. Please preserve this attribution in copies, presentations, derivative project documentation, and references to the framework.

## Proof workbench

The Lean 4 proof workbench and its launch instructions are in [proof-agent](proof-agent/README.md).

The `M-311 Lean 4 Kernel Verification` GitHub Actions workflow installs the
toolchain pinned in `lean-toolchain` with elan, builds the Lake project, and
elaborates `M311.lean` so Lean's kernel checks its imported declarations.
Each run uploads a 90-day verification artifact containing the UTC run time,
commit and Actions run identifiers, Lean version, job status, and SHA-256
hashes of the Lean sources and build configuration. This records CI evidence;
it is not a trusted third-party timestamp or a claim that unproved goals have
been solved.

## Attribution

See [AUTHORS.md](AUTHORS.md) and [CITATION.cff](CITATION.cff) for the project's formal author and citation metadata.
