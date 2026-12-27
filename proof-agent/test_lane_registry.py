import importlib.util
from pathlib import Path

def load_registry(tmp_path, monkeypatch):
    path = Path(__file__).with_name("lane_registry.py")
    spec = importlib.util.spec_from_file_location("m311_lane_registry_test", path)
    module = importlib.util.module_from_spec(spec)
    import sys
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    monkeypatch.setattr(module, "DB_PATH", str(tmp_path / "lanes.sqlite3"))
    return module

def test_bootstrap_has_exactly_one_thousand_unique_lanes(tmp_path, monkeypatch):
    m = load_registry(tmp_path, monkeypatch)
    page = m.snapshot(0, 100)
    assert page["lane_count"] == 1000
    assert page["total_filtered"] == 1000
    assert len(page["lanes"]) == 100
    assert page["lanes"][0]["lane_id"] == "lane-0000"
    assert page["lanes"][-1]["lane_id"] == "lane-0099"
    tail = m.snapshot(900, 100)
    assert tail["lanes"][-1]["lane_id"] == "lane-0999"
    assert len({x["lane_id"] for x in page["lanes"] + tail["lanes"]}) == 200

def test_task_domains_are_partitioned_and_filterable(tmp_path, monkeypatch):
    m = load_registry(tmp_path, monkeypatch)
    page = m.snapshot(0, 100, domain="bitcoin")
    assert page["total_filtered"] > 0
    assert all(x["domain"] == "bitcoin" for x in page["lanes"])
    assert len({x["domain"] for x in m.snapshot(0, 100)["lanes"]}) > 1

def test_bounded_dispatch_and_lane_isolation(tmp_path, monkeypatch):
    m = load_registry(tmp_path, monkeypatch)
    for i in range(12):
        m.set_lane(f"lane-{i:04d}", "start")
    result = m.dispatch(worker_limit=4)
    assert len(result["leased"]) == 4
    assert result["active"] == 4
    snap = m.snapshot(0, 20)
    statuses = {x["lane_id"]: x["status"] for x in snap["lanes"]}
    assert sum(v == "leased" for v in statuses.values()) == 4
    assert sum(v == "queued" for v in statuses.values()) == 8
    m.set_lane("lane-0000", "checkpoint", {"checkpoint": {"cursor": 7}, "counters": {"steps": 9}})
    assert m.snapshot(0, 1)["lanes"][0]["checkpoint"] == {"cursor": 7}
    m.set_lane("lane-0000", "stop")
    assert m.snapshot(0, 1)["lanes"][0]["status"] == "stopped"

def test_lane_reassignment_does_not_mutate_neighbor(tmp_path, monkeypatch):
    m = load_registry(tmp_path, monkeypatch)
    before = m.snapshot(0, 2)["lanes"]
    m.set_lane("lane-0000", "assign", {"domain": "seb", "task": "SEB shard custom"})
    after = m.snapshot(0, 2)["lanes"]
    assert after[0]["domain"] == "seb"
    assert after[0]["task"] == "SEB shard custom"
    assert after[1]["domain"] == before[1]["domain"]
