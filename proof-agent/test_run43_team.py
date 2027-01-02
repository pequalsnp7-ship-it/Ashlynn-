import unittest
from pathlib import Path
import run43_team

ROOT = Path(__file__).resolve().parents[1]
PHASE_MODULES = {
    "M311_IHO_Frequency_Plucker_Exact.lean",
    "M311_Unified_State_Commuting_Bridge.lean",
    "M311_Coupled_Population_Dynamics.lean",
    "M311_Coordinated_Resonance_Escape.lean",
}
RED_TEAM_MODULES = {
    "M311_Coupled_Population_Dynamics.lean",
    "M311_Coordinated_Resonance_Escape.lean",
    "M311_SEB_NonProgress_Witness.lean",
    "M311_Unified_State_Commuting_Bridge.lean",
}


class Run43TeamTests(unittest.TestCase):
    def test_source_lane(self):
        result = run43_team.source_lane()
        missing = {name for name in PHASE_MODULES if not (ROOT / name).is_file()}
        if missing:
            self.assertEqual(result["status"], "BLOCKED")
            self.assertEqual(set(result["missing_optional_phase_modules"]), missing)
        else:
            self.assertEqual(result["status"], "PASS")

    def test_red_team_lane(self):
        result = run43_team.red_team_lane()
        missing = {name for name in RED_TEAM_MODULES if not (ROOT / name).is_file()}
        if missing:
            self.assertEqual(result["status"], "BLOCKED")
            self.assertEqual(set(result["missing_artifacts"]), missing)
        else:
            self.assertEqual(result["status"], "PASS")


if __name__ == "__main__":
    unittest.main()
