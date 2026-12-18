import M311

/-!
Kernel dependency audit for the integrated M-311 Boolean encoding,
population dynamics, spectral/SEB layer, IHO/Pluecker representation,
and unified-state commuting bridge.

The CI job scans this output for sorryAx. Standard Lean/mathlib foundations
such as propext, Classical.choice, and Quot.sound are reported transparently.
-/

#print axioms M311.Complexity.InputCapacity.capacity_is_input_derived
#print axioms M311.Complexity.InputCapacity.population_configuration_cardinality
#print axioms M311.Complexity.SAT.Scalable.decode_encode_assignment
#print axioms M311.Complexity.BooleanEncoding.decodeRole_eq_population_assignment
#print axioms M311.PopulationSpectrum.consensus_eigen_equation
#print axioms M311.PopulationSpectrum.transverse_eigen_equation
#print axioms M311.PopulationSpectrum.coordinate_decomposition
#print axioms M311.PopulationSpectrum.centered_sum_zero
#print axioms M311.CoupledPopulation.exactCoupledStep_decreases
#print axioms M311.ExactIHOPlucker.pluckerOf_satisfies_klein
#print axioms M311.Bitcoin.Entry11.nextMode_idempotent
#print axioms M311.Complexity.Progress.descending_nat_chain_bound
#print axioms M311.Unified.stepM311_commutes
#print axioms M311.Unified.iterateM311_commutes
#print axioms M311.Unified.unified_joint_admissibility

#print axioms M311.CoupledPopulation.exactCoordinatedPairStep_decreases
#print axioms M311.CoupledPopulation.exactCoupledStep_uses_coordinated_fallback
#print axioms M311.CoupledPopulation.exactCoupledStep_decreases_of_pair
#print axioms M311.Complexity.SAT.CoordinatedResonance.exact_controller_uses_coordinated_escape
#print axioms M311.Complexity.SAT.CoordinatedResonance.coordinated_escape_contrasts_local_trap


#print axioms M311.Complexity.SAT.CoordinatedResonance.witnessFormula_is_sat
#print axioms M311.Complexity.SAT.CoordinatedResonance.no_lagrangian_decreasing_single_flip
#print axioms M311.Complexity.SAT.CoordinatedResonance.coordinated_resonance_escapes_trap
#print axioms M311.Complexity.SAT.CoordinatedResonance.coordinated_resonance_lagrangian_decreases

#print axioms M311.Complexity.SAT.CoordinatedResonance.coordinatedPairStep_decreases
