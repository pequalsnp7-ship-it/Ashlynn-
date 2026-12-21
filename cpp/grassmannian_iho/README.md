# M-311 Grassmannian–IHO C++ regression

This executable is an exact-integer reference implementation for the
per-Boolean-coordinate Gr(2,4) frame defined in
`M311_Lossless_Assignment_Grassmannian.lean`, plus the integer Channel-37
hysteresis tick defined in `M311_Integer_SEB_Plucker_Population.lean`.

Build and run:

```sh
g++ -std=c++17 -O2 -Wall -Wextra -Werror -pedantic grassmannian_iho_test.cpp -o m311-test
./m311-test
```

The test covers:
- six Pluecker coordinates in order 12,13,14,23,24,34;
- exact Klein equation and Boolean decode round-trip;
- all 16 four-bit assignments;
- the exact 21-clause Lean regression, including the four-coordinate transition;
- integer IHO hysteresis thresholds 5,888,000 and 5,887,500 and cycle increments.

Scope: this is a finite regression test, not a proof of universal SAT escape,
polynomial SAT decision, or equivalence of a complete C++ population engine
with the Lean kernel model. The IHO cycle counter advances operationally;
that alone is not evidence of Boolean progress.
