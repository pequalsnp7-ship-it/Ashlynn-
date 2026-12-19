import unittest
from pathlib import Path
import run43_team

ROOT = Path(__file__).resolve().parents[1]
PROOF_PATH_MODULES = (
    "M311_Population_Spectral_SEB.lean",
    "M311_Coupled_Population_Dynamics.lean",
    "M311_Potential_Bounded_Progress.lean",
    "M311_Polynomial_Potential_Bound.lean",
    "M311_SAT_Scalable_Register.lean",
    "M311_Input_Derived_Population_Capacity.lean",
    "M311_Boolean_Problem_Encoding.lean",
    "M311_IHO_Frequency_Plucker_Exact.lean",
    "M311_Unified_State_Commuting_Bridge.lean",
    "M311_SAT_UNSAT_Certificate.lean",
    "M311_SAT_Register_Bridge.lean",
    "M311_NSIS_Composed_Progress_Kernel.lean",
    "M311_Deterministic_Innovation.lean",
    "M311_Lossless_Assignment_Grassmannian.lean",
    "Ashlynn_NSIS_M311_Complexity_Bounds.lean",
)
HAS_RECOVERY_MODULES = all((ROOT / name).is_file() for name in PROOF_PATH_MODULES)


class Run43TeamTests(unittest.TestCase):
    def test_source_lane(self):
        self.assertEqual(run43_team.source_lane()["status"], "PASS")

    @unittest.skipUnless(HAS_RECOVERY_MODULES, "Recovery proof-path modules are not present")
    def test_proof_scope_lane(self):
        self.assertEqual(run43_team.proof_scope_lane()["status"], "PASS")


if __name__ == "__main__":
    unittest.main()
