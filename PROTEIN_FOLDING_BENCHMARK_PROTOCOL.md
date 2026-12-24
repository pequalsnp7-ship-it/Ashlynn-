# M-311 protein-folding validation protocol

## Purpose

Measure whether an M-311-produced structure is closer to a reference experimental structure than independently produced baselines. This is an empirical test, not a Lean theorem. Do not claim validation until predictions and scores are actually generated.

## Benchmark sources

1. **CASP blind-prediction archive:** use the official CASP Prediction Center target, prediction, and assessment archives. CASP17 completed in 2026; use the archived target sequences and official reference structures for a retrospective reproducibility run, and submit future predictions prospectively when a new blind round is available.
   - https://predictioncenter.org/
2. **Public cross-method comparison:** the Bhattacharya-Lab CASP15 benchmark provides 69 CASP15 single-chain targets and predicted structures/metrics for AlphaFold2, RoseTTAFold, ESMFold, and OmegaFold.
   - https://github.com/Bhattacharya-Lab/CASP15
   - https://zenodo.org/doi/10.5281/zenodo.8153086

## Leakage controls

- Freeze and hash the M-311 code, parameters, and model artifacts before evaluation.
- Record target sequence, chain identifier, reference PDB/mmCIF accession, structure release date, and benchmark target ID.
- Deduplicate and cluster sequences before assigning any development/training and test sets; report maximum sequence identity between partitions.
- Do not tune parameters against held-out reference coordinates or held-out metric results.
- For the CASP retrospective set, disclose that reference structures and community predictions are public and that the experiment is retrospective, not a blind prospective CASP submission.
- Keep a final untouched test partition. Record every exclusion and missing-residue policy.

## Required inputs and outputs

For every target, preserve:
- FASTA sequence and cryptographic hash;
- experimental reference file and source accession/version;
- M-311 configuration, branch, commit SHA, and exact run command;
- predicted structure file and hash;
- independent baseline prediction files and their software/model versions;
- residue mapping and alignment used for scoring;
- raw metric output and tool versions.

## Metrics

Report at minimum:
- lDDT (local distance agreement);
- TM-score (global topology similarity);
- GDT-TS (global distance test);
- C-alpha RMSD, with alignment protocol stated;
- stereochemical/geometry validation and clash statistics;
- per-target runtime, memory, failed predictions, and uncertainty/calibration where available.

Do not collapse all results into one score. Report per-target values, medians, distributions, confidence intervals, and paired comparisons against each baseline. Stratify by target difficulty, length, and sequence novelty where possible.

## Independent baselines

At minimum compare to AlphaFold2, RoseTTAFold, ESMFold, and OmegaFold using the same target sequences and the same scoring pipeline. Use published CASP15 predictions as a reproducibility check where the same target set is used; for a fair contemporary run, obtain fresh outputs with recorded versions and settings.

## Pass/fail interpretation

- A Lean kernel proof establishes only the formal properties of the encoded mathematics.
- A successful benchmark establishes only measured performance on the specified test set.
- Neither alone proves universal folding correctness, thermodynamic optimality, or generalization to all proteins.
- Report negative results and failed targets; do not discard them from aggregate statistics.

## Current status

Protocol authored. No target dataset has been fetched, no M-311 structure predictions have been generated, and no benchmark scores have been computed in this work session.
