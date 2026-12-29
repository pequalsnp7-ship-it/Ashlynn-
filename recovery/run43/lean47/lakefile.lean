import Lake
open Lake DSL

package ashlynn_nsis_run43_kernel_replay where

require mathlib from git "https://github.com/leanprover-community/mathlib4" @ "v4.7.0"

lean_lib Run43 where
  srcDir := "src"
  roots := #[`Ashlynn_NSIS_M311_Frequency_SEB_IHO, `Run43KernelAudit]
