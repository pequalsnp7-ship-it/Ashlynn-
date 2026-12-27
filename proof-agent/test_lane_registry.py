import importlib.util
import sys
import tempfile
import unittest
from pathlib import Path

class LaneRegistryTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        path = Path(__file__).with_name("lane_registry.py")
        spec = importlib.util.spec_from_file_location("m311_lane_registry_test", path)
        self.module = importlib.util.module_from_spec(spec)
        sys.modules[spec.name] = self.module
        spec.loader.exec_module(self.module)
        self.module.DB_PATH = str(Path(self.tmp.name) / "lanes.sqlite3")

    def tearDown(self):
        self.tmp.cleanup()

    def test_exactly_one_thousand_unique_lanes(self):
        m = self.module
        page = m.snapshot(0, 100)
        self.assertEqual(page["lane_count"], 1000)
        self.assertEqual(page["total_filtered"], 1000)
        self.assertEqual(len(page["lanes"]), 100)
        self.assertEqual(page["lanes"][0]["lane_id"], "lane-0000")
        self.assertEqual(page["lanes"][-1]["lane_id"], "lane-0099")
        tail = m.snapshot(900, 100)
        self.assertEqual(tail["lanes"][-1]["lane_id"], "lane-0999")
        self.assertEqual(len({x["lane_id"] for x in page["lanes"] + tail["lanes"]}), 200)

    def test_task_domains_are_partitioned_and_filterable(self):
        m = self.module
        page = m.snapshot(0, 100, domain="bitcoin")
        self.assertGreater(page["total_filtered"], 0)
        self.assertTrue(all(x["domain"] == "bitcoin" for x in page["lanes"]))
        self.assertGreater(len({x["domain"] for x in m.snapshot(0, 100)["lanes"]}), 1)

    def test_bounded_dispatch_and_lane_isolation(self):
        m = self.module
        for i in range(12):
            m.set_lane(f"lane-{i:04d}", "start")
        result = m.dispatch(worker_limit=4)
        self.assertEqual(len(result["leased"]), 4)
        self.assertEqual(result["active"], 4)
        snap = m.snapshot(0, 20)
        statuses = {x["lane_id"]: x["status"] for x in snap["lanes"]}
        self.assertEqual(sum(v == "leased" for v in statuses.values()), 4)
        self.assertEqual(sum(v == "queued" for v in statuses.values()), 8)
        m.set_lane("lane-0000", "checkpoint", {"checkpoint": {"cursor": 7}, "counters": {"steps": 9}})
        self.assertEqual(m.snapshot(0, 1)["lanes"][0]["checkpoint"], {"cursor": 7})
        m.set_lane("lane-0000", "stop")
        self.assertEqual(m.snapshot(0, 1)["lanes"][0]["status"], "stopped")

    def test_lane_reassignment_does_not_mutate_neighbor(self):
        m = self.module
        before = m.snapshot(0, 2)["lanes"]
        m.set_lane("lane-0000", "assign", {"domain": "seb", "task": "SEB shard custom"})
        after = m.snapshot(0, 2)["lanes"]
        self.assertEqual(after[0]["domain"], "seb")
        self.assertEqual(after[0]["task"], "SEB shard custom")
        self.assertEqual(after[1]["domain"], before[1]["domain"])

if __name__ == "__main__":
    unittest.main()
