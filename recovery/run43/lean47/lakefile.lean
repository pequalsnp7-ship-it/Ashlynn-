import Lake
open Lake DSL

package ashlynn_nsis_run43_kernel_replay where

require mathlib from git "https://github.com/leanprover-community/mathlib4" @ "v4.7.0"

lean_lib Run43 where
  srcDir := "src"
  roots := #[
    `Ashlynn_NSIS_IHO_Dynamics,
    `Ashlynn_NSIS_M311_Assignment_Grassmannian,
    `Ashlynn_NSIS_M311_Factor_Encoding,
    `Ashlynn_NSIS_M311_Frequency_SEB_IHO,
    `Ashlynn_NSIS_M311_IHO_Additive,
    `Ashlynn_NSIS_M311_Plucker_Embedding,
    `Ashlynn_NSIS_M311_Plucker_Transition,
    `Ashlynn_NSIS_M311_Run41_CombinedTransition,
    `Ashlynn_NSIS_M311_SEB_Reachability,
    `Run43KernelAudit,
    `Ashlynn_NSIS_M311_Candidate_Codec_Contract,
    `Ashlynn_NSIS_Finite_Assignment_Bridge,
    `Ashlynn_NSIS_DIMACS_Boundary,
    `Ashlynn_NSIS_Verifier_Boundary
  ]
