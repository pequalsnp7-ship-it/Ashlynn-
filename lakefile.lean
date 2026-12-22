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
lean_lib M311_Bitcoin_Block_Certificate
lean_lib M311_Bitcoin_Compact_Target
lean_lib M311_Bitcoin_Boolean_State
lean_lib M311_Bitcoin_Boolean_Encoding
lean_lib M311_Bitcoin_Scalable_Population
lean_lib M311_Bitcoin_Population_SHA256_Bridge
lean_lib M311_Bitcoin_SHA256
lean_lib M311_Bitcoin_Engine_Reachability
lean_lib M311_Plucker_Klein
lean_lib M311_SAT_Witness_Verifier
lean_lib M311_SEB_NonProgress_Witness
lean_lib M311_Progress_Rank_Contract
lean_lib M311_SAT_Exhaustive_Decision
lean_lib M311_SAT_Population_Bridge
lean_lib M311_SAT_Symbolic_Population
lean_lib M311_SAT_673_Plus_Certificate
lean_lib M311
