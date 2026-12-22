# M-311 IHO / Grassmannian C++ integration

This branch adds a reproducible C++ reference component for the exact fixed-point IHO/SEB and rank-two Grassmannian projection already represented in the Lean modules.

## Build and test
```sh
cmake -S cpp -B build
cmake --build build --parallel
ctest --test-dir build --output-on-failure
```

## Implemented
- Lossless input-scalable assignment codec: one exact six-coordinate Plücker frame per Boolean bit, with p13 carrying the bit and exact decode round-trip.
- Exact arbitrary-precision modulus P* = 2^311 - 45.
- Six Plucker minors from a decomposable 2-vector and exact Klein relation check.
- Integer IHO operating band [4.2, 4.5] on a 10,000 scale.
- Channel 37 crossing and hysteresis release thresholds.
- Strict cycle increment with overflow rejection.
- Exact signature identity 8935/10000 = 1787/2000.
- Combined alignment verifier requiring calibrated IHO state, exact signature, and Klein-quadric validity.
- Channel 37 release equality follows the Lean SEB specification: high mode releases at or below 588.75.

## Scope boundary
The 0.8935 signature is used as the compact verifier signature for the same local M-311 controller/geometry state. The combined verifier also checks the calibrated IHO band and Klein relation. It is not itself a SAT predicate and does not prove SAT correctness. The C++ component does not enumerate assignments, does not claim arbitrary-instance SAT solving, and does not establish a universal polynomial-time theorem. The legacy split-vector projection is an 8-bit example and is not lossless by itself. Separately, the new per-bit frame codec is lossless for arbitrary finite assignment lengths and has a Lean-proved round-trip. That representation theorem does not establish that M-311 population dynamics find satisfying assignments or decide arbitrary SAT instances.

## Required Lean correspondence
The next formal integration obligations are to prove that the Lean fixed-point state and C++ integer state encode the same transition; prove exact Plucker/Klein correspondence for the represented vectors; derive a polynomial bit-cost bound for the implemented arithmetic and transition; and connect a genuinely input-scalable M-311 population alignment rule to the independent Boolean certificate checker. No SAT-solving or universal reachability claim is made until those obligations are kernel-checked.
