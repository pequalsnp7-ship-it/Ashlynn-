import Lake
open Lake DSL

package «ashlynn-m311» where
  version := v!"0.1.0"

require mathlib from git
  "https://github.com/leanprover-community/mathlib4" @ "v4.19.0"

-- Each top-level source file is a Lake library root. Registering every
-- imported root lets Lake compile dependency oleans before the aggregate.
lean_lib M311_Egan_Minkowski_Foundation
lean_lib M311_Bitcoin_Entry11_Frequency_IHO_SEB
lean_lib M311_Bitcoin_Entry11_NSIS_Bridge
lean_lib M311_Plucker_Klein
lean_lib M311_SAT_Witness_Verifier
lean_lib M311_SEB_NonProgress_Witness
lean_lib M311_Progress_Rank_Contract
lean_lib M311_SAT_Exhaustive_Decision
lean_lib M311_SAT_Population_Bridge
lean_lib M311_SAT_Symbolic_Population
lean_lib M311

-- Recovered original modules are isolated from the existing M311 certificate root.
lean_lib M311_Population_Spectral_SEB
lean_lib M311_Coupled_Population_Dynamics
lean_lib M311_Potential_Bounded_Progress
lean_lib M311_Polynomial_Potential_Bound
lean_lib M311_Coordinated_Resonance_Escape
lean_lib M311_Global_Reachability_Obstruction
lean_lib M311_SAT_Scalable_Register
lean_lib M311_Input_Derived_Population_Capacity
lean_lib M311_Boolean_Problem_Encoding
lean_lib M311_IHO_Frequency_Plucker_Exact
lean_lib M311_Unified_State_Commuting_Bridge
lean_lib M311_Recovery
lean_lib M311_Recovery_Axiom_Audit
lean_lib M311_SAT_UNSAT_Certificate
lean_lib M311_SAT_Register_Bridge
