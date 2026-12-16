import tempfile
import unittest
from pathlib import Path
from autonomous_engine import AutonomousEngine, TASKS

class AutonomousEngineTests(unittest.TestCase):
    def test_task_fingerprint_is_stable(self):
        with tempfile.TemporaryDirectory() as d:
            engine = AutonomousEngine(Path(d))
            first = engine.fingerprint(TASKS[0])
            second = engine.fingerprint(TASKS[0])
            self.assertEqual(first, second)

    def test_task_ledger_persists_status(self):
        with tempfile.TemporaryDirectory() as d:
            engine = AutonomousEngine(Path(d))
            fp = engine.fingerprint(TASKS[0])
            engine.record("sample", fp, "PASS", 1.0, 0, "ok", "passed")
            previous = engine.previous("sample")
            self.assertEqual(previous[0], fp)
            self.assertEqual(previous[1], "PASS")
            self.assertEqual(previous[2], 1)

if __name__ == "__main__":
    unittest.main()
