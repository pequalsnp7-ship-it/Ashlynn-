"""Phone-friendly autonomous engine supervisor for Ashlynn1.

Up to 100 execution lanes schedule up to 500 logical agent slots. Logical
agents are task identities/capacity, not 500 independent AI processes or ASICs.
"""
from __future__ import annotations

import os
import threading
import time
from typing import Any

from autonomous_campaign import campaign

GOVERNORS = {
    1: {"name": "MONITOR", "max_lanes": 1, "max_agents": 50},
    2: {"name": "PREPARE", "max_lanes": 25, "max_agents": 250},
    3: {"name": "ACTIVE", "max_lanes": 100, "max_agents": 500},
}


class EngineController:
    def __init__(self) -> None:
        self.lock = threading.RLock()
        self.desired_running = False
        self.volume = 10
        self.block = 2
        self.reconfigure = threading.Event()
        self.thread: threading.Thread | None = None
        self.started = None
        self.finished = None
        self.last_error = None
        self.last_action = "READY"
        self._hybrid = {
            "rpc_endpoint_configured": bool(os.environ.get("ASHLYNN_BTC_RPC_URL")),
            "stratum_host": "stratum.goover.dev",
            "stratum_port": 3333,
            "stratum_connection": "NOT_TESTED",
            "asic_hashing": "NOT_CONNECTED_BY_CONTROLLER",
            "last_template_height": None,
            "last_template_time": None,
        }

    def _profile(self) -> dict[str, Any]:
        base = GOVERNORS[self.block]
        scale = self.volume / 10.0
        return {
            "block": self.block,
            "name": base["name"],
            "volume": self.volume,
            "lanes": max(1, min(100, int(round(base["max_lanes"] * scale)))),
            "agents": max(1, min(500, int(round(base["max_agents"] * scale)))),
            "lane_ceiling": base["max_lanes"],
            "agent_ceiling": base["max_agents"],
        }

    def snapshot(self) -> dict[str, Any]:
        with self.lock:
            p = self._profile()
            running = bool(self.thread and self.thread.is_alive() and self.desired_running)
            return {
                "engine": "Ashlynn1",
                "mode": "HYBRID_M311_BITCOIN_SUPERVISOR",
                "status": "RUNNING" if running else ("STOPPED" if self.finished else "READY"),
                "desired_running": self.desired_running,
                "governor": p,
                "max_lanes": 100,
                "max_logical_agents": 500,
                "agent_semantics": "logical scheduled task slots, not 500 independent AI processes or ASICs",
                "started": self.started,
                "finished": self.finished,
                "last_error": self.last_error,
                "last_action": self.last_action,
                "campaign": campaign.snapshot(),
                "hybrid": dict(self._hybrid),
            }

    def start(self) -> dict[str, Any]:
        with self.lock:
            if self.thread and self.thread.is_alive():
                return self.snapshot()
            self.desired_running = True
            self.finished = None
            self.started = time.time()
            self.last_error = None
            self.last_action = "START_REQUESTED"
            self.reconfigure.clear()
            self.thread = threading.Thread(target=self._supervise, daemon=True,
                                           name="ashlynn1-engine-supervisor")
            self.thread.start()
        return self.snapshot()

    def stop(self) -> dict[str, Any]:
        with self.lock:
            self.desired_running = False
            self.last_action = "STOP_REQUESTED"
            self.reconfigure.set()
        campaign.stop()
        return self.snapshot()

    def set_volume(self, direction: str) -> dict[str, Any]:
        if direction not in ("up", "down"):
            raise ValueError("direction must be up or down")
        with self.lock:
            self.volume = max(1, min(10, self.volume + (1 if direction == "up" else -1)))
            self.last_action = "VOLUME_" + direction.upper()
            active = self.desired_running
            self.reconfigure.set()
        if active:
            campaign.stop()
        return self.snapshot()

    def set_governor(self, block: int) -> dict[str, Any]:
        if type(block) is not int or block not in GOVERNORS:
            raise ValueError("governor block must be 1, 2, or 3")
        with self.lock:
            self.block = block
            self.last_action = "GOVERNOR_" + GOVERNORS[block]["name"]
            active = self.desired_running
            self.reconfigure.set()
        if active:
            campaign.stop()
        return self.snapshot()

    def _supervise(self) -> None:
        first = True
        while True:
            with self.lock:
                if not self.desired_running:
                    self.finished = time.time()
                    self.last_action = "STOPPED"
                    return
                p = self._profile()
                self.reconfigure.clear()
            accepted = campaign.start(None, resume=False, lanes=p["lanes"],
                                      logical_agents=p["agents"])
            if not accepted:
                old = campaign.thread
                if old and old.is_alive():
                    campaign.stop()
                    old.join(timeout=930)
                accepted = campaign.start(None, resume=False, lanes=p["lanes"],
                                          logical_agents=p["agents"])
            if not accepted:
                with self.lock:
                    self.last_error = "Campaign runner did not accept the start request."
                    self.desired_running = False
                    self.finished = time.time()
                return
            with self.lock:
                if first:
                    self.last_action = "CAMPAIGN_STARTED"
                    first = False
                else:
                    self.last_action = "PROFILE_APPLIED"
            active = campaign.thread
            while active and active.is_alive():
                if self.reconfigure.wait(0.5):
                    with self.lock:
                        keep_running = self.desired_running
                    campaign.stop()
                    active.join(timeout=930)
                    if not keep_running:
                        break
                    continue
            with self.lock:
                if not self.desired_running:
                    self.finished = time.time()
                    self.last_action = "STOPPED"
                    return
                if self.reconfigure.is_set():
                    continue
                self.desired_running = False
                self.finished = time.time()
                self.last_action = "CAMPAIGN_FINISHED"
                return


engine = EngineController()
