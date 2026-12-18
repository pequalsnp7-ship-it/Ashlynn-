import unittest
from pathlib import Path
import run43_team

ROOT = Path(__file__).resolve().parents[1]
PHASE_MODULES = (
    "M311_IHO_Frequency_Plucker_Exact.lean",
    "M311_Unified_State_Commuting_Bridge.lean",
    "M311_Coupled_Population_Dynamics.lean",
    "M311_Coordinated_Resonance_Escape.lean",
    "M311_SEB_NonProgress_Witness.lean",
)
HAS_PHASE_MODULES = all((ROOT / name).is_file() for name in PHASE_MODULES)


@unittest.skipUnless(
    HAS_PHASE_MODULES,
    "Run-43 phase modules are not part of this branch's source set",
)
class Run43TeamTests(unittest.TestCase):
    def test_source_lane(self):
        self.assertEqual(run43_team.source_lane()["status"], "PASS")

    def test_red_team_lane(self):
        self.assertEqual(run43_team.red_team_lane()["status"], "PASS")


if __name__ == "__main__":
    unittest.main()
