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

The current reference checks the eight-bit Gr(2,4) projection, exact Klein relation, calibrated IHO band, Channel 37 hysteresis, cycle overflow guard, and exact 1787/2000 signature. It is not an arbitrary-size SAT solver and does not claim the universal M-311 alignment theorem.
