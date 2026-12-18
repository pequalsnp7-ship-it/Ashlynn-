import unittest
import run43_team
class Run43TeamTests(unittest.TestCase):
    def test_source_lane(self):
        self.assertEqual(run43_team.source_lane()["status"],"PASS")
    def test_red_team_lane(self):
        self.assertEqual(run43_team.red_team_lane()["status"],"PASS")
if __name__=="__main__":
    unittest.main()
