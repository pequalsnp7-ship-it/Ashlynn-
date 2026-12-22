# M-311 C++ IHO / Grassmannian reference

Build prerequisites: CMake 3.16+, a C++17 compiler, and Boost multiprecision headers.

On Ubuntu:
```sh
sudo apt-get update
sudo apt-get install -y build-essential cmake libboost-dev
cmake -S cpp -B build
cmake --build build --parallel
ctest --test-dir build --output-on-failure
```

The reference checks both the legacy eight-bit projection and a lossless per-bit Gr(2,4) assignment codec, plus exact Klein relations, calibrated IHO band, Channel 37 hysteresis, cycle overflow guard, and the exact 1787/2000 signature. The per-bit codec scales linearly with assignment length and round-trips Boolean states; it does not establish that M-311 dynamics find a satisfying assignment or prove the universal alignment theorem.
