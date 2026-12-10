# Frequency and Pluecker encoding gate

The `nsis-frequency-plucker-encoding` branch adds
`M311_Frequency_Plucker_Encoding.lean` to the aggregate `M311` import.

The module specifies:
- Channel 37 and IHO values as integer fixed-point ticks at scale 10,000;
- a constructive decoder to the rational controller state;
- a theorem that admissible integer ticks decode to the existing rational IHO/frequency bands;
- exact tick identities for the crossing, hysteresis release, IHO interval,
  low/high multipliers, and 0.8935 reference;
- a six-slot Pluecker serialization with pack/unpack round trips;
- the Klein relation directly over serialized slots, including the M-311
  residue-ring instantiation.

All proof obligations are intended to be discharged constructively. The CI
run and Lean `#print axioms` output are required before these theorems are
marked kernel-checked.
