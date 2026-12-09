import Lake
open Lake DSL

package run50_kernel_replay

require mathlib from git "https://github.com/leanprover-community/mathlib4" @ "v4.7.0"

lean_lib AshlynnNSIS where
  srcDir := "."
  roots := #[`Ashlynn_NSIS_M311_Darwinistic_Ranking, `KernelAudit]
