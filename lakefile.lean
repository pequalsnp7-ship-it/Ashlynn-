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
lean_lib M311Core
lean_lib M311_SAT_Witness_Verifier
lean_lib M311_SEB_NonProgress_Witness
lean_lib M311_Progress_Rank_Contract
lean_lib M311_No_Strict_Rank_For_Current_SEB
lean_lib M311_Axiom_Audit
lean_lib M311_SAT_Exhaustive_Decision
lean_lib M311_SAT_Population_Bridge
lean_lib M311_SAT_Symbolic_Population
lean_lib M311_Formula_Coupled_Population
lean_lib M311_SAT_SEB_Coupling
lean_lib M311_SEB_Coupled_WellFounded
lean_lib M311

lean_lib M311_SAT_Scalable_Register
lean_lib M311_SAT_Register_Bridge
lean_lib M311_Fixed_Register_Capacity

lean_lib M311_Spectral_Eigenvalue_Bridge

lean_lib M311_IHO_Additive
lean_lib M311_Plucker_IHO_Frequency
