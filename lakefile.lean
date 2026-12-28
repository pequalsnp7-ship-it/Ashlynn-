import Lake
open Lake DSL

package «ashlynn-m311» where
  version := v!"0.1.0"

require mathlib from git
  "https://github.com/leanprover-community/mathlib4" @ "v4.19.0"

-- Each top-level source file is a Lake library root. Registering every
-- imported root lets Lake compile dependency oleans before the aggregate.
lean_lib M311_Egan_Minkowski_Foundation
lean_lib M311_Bitcoin_Header_Serialization
lean_lib LeanSha256
lean_lib M311_Bitcoin_SHA256d
lean_lib M311_Bitcoin_Candidate_Bridge
lean_lib M311_Bitcoin_Merkle_Bridge
lean_lib M311_Bitcoin_RawTransactions
lean_lib M311_Bitcoin_Transaction_Parser
lean_lib M311_Bitcoin_Entry11_Frequency_IHO_SEB
lean_lib M311_Bitcoin_Entry11_NSIS_Bridge
lean_lib M311_Plucker_Klein
lean_lib M311_SAT_Witness_Verifier
lean_lib M311_SAT_Resolution_Certificate
lean_lib M311_SEB_NonProgress_Witness
lean_lib M311_Progress_Rank_Contract
lean_lib M311_SAT_Exhaustive_Decision
lean_lib M311_SAT_Population_Bridge
lean_lib M311_SAT_Symbolic_Population
lean_lib M311_SAT_Rep_Transition
lean_lib M311_SAT_Readout64
lean_lib M311_SAT_Rotor_Readout64_Bridge
lean_lib M311_SAT_Rotor_Bridge_Channel37
lean_lib M311_SAT_3Var_Canonical_Bridge
lean_lib M311_SAT_NSIS_Execution_Invariants
lean_lib M311_SAT_NSIS_Population_Invariant
lean_lib M311_SAT_IHO_Cayley
lean_lib M311_IHO_Frequency_Plucker
lean_lib M311_Plucker_Frame_Action
lean_lib M311_IHO_Cayley_Gr24
lean_lib M311
lean_lib M311_SAT_FiniteWitness
lean_lib M311_SAT_Boolean_Chunks
lean_lib M311_SAT_Boolean_Rep_Bridge

-- One library root owns the nested Telemetry namespace. Listing the
-- concrete roots ensures Lake schedules all three imported modules before
-- the aggregate M311 target.
lean_lib Telemetry where
  roots := #[`Telemetry.V7.Permutation, `Telemetry.V7.Channel37, `Telemetry.V7.Verification]
