"""Ashlynn1 mobile control-plane governor.

This module governs a connected mining worker; it does not pretend that a
phone CPU can economically mine Bitcoin mainnet. Hashing remains on a
configured external ASIC/worker. The governor has three explicit stages:
RUN, THROTTLE, and PAUSE. Telemetry inputs are observations, never invented.
"""
from __future__ import annotations

from dataclasses import dataclass
from enum import Enum


class Stage(str, Enum):
    RUN = "run"
    THROTTLE = "throttle"
    PAUSE = "pause"


@dataclass(frozen=True)
class Limits:
    throttle_temp_c: float = 42.0
    pause_temp_c: float = 47.0
    throttle_battery_pct: float = 25.0
    pause_battery_pct: float = 12.0
    throttle_cpu_pct: float = 75.0
    pause_cpu_pct: float = 92.0
    resume_temp_c: float = 40.0
    resume_battery_pct: float = 30.0


@dataclass(frozen=True)
class Observation:
    temperature_c: float
    battery_pct: float
    cpu_pct: float
    memory_pct: float
    external_worker_connected: bool


@dataclass(frozen=True)
class Decision:
    stage: Stage
    hash_intensity_pct: int
    reason: str


def decide(observation: Observation, limits: Limits = Limits()) -> Decision:
    """Return a conservative 3-stage control decision from live measurements."""
    values = (
        observation.temperature_c, observation.battery_pct,
        observation.cpu_pct, observation.memory_pct,
    )
    if any(not 0 <= v <= 100 for v in values[1:]) or observation.temperature_c < -20:
        raise ValueError("telemetry outside supported physical range")
    if not observation.external_worker_connected:
        return Decision(Stage.PAUSE, 0, "external_worker_disconnected")
    if observation.temperature_c >= limits.pause_temp_c:
        return Decision(Stage.PAUSE, 0, "thermal_pause")
    if observation.battery_pct <= limits.pause_battery_pct:
        return Decision(Stage.PAUSE, 0, "low_battery_pause")
    if observation.cpu_pct >= limits.pause_cpu_pct:
        return Decision(Stage.PAUSE, 0, "cpu_safety_pause")
    if observation.temperature_c >= limits.throttle_temp_c:
        return Decision(Stage.THROTTLE, 35, "thermal_throttle")
    if observation.battery_pct <= limits.throttle_battery_pct:
        return Decision(Stage.THROTTLE, 35, "battery_saver")
    if observation.cpu_pct >= limits.throttle_cpu_pct:
        return Decision(Stage.THROTTLE, 35, "cpu_throttle")
    if observation.memory_pct >= 90:
        return Decision(Stage.THROTTLE, 35, "memory_pressure")
    return Decision(Stage.RUN, 100, "all_safety_signals_nominal")


def telemetry_record(observation: Observation, decision: Decision, *,
                     hashes_seen: int, accepted_shares: int,
                     rejected_shares: int, stale_jobs: int,
                     uptime_seconds: int, worker_name: str = "Ashlynn1") -> dict:
    """Build an honest run record; counters are supplied by the worker."""
    counters = (hashes_seen, accepted_shares, rejected_shares, stale_jobs, uptime_seconds)
    if any(type(value) is not int or value < 0 for value in counters):
        raise ValueError("worker counters must be non-negative integers")
    if worker_name != "Ashlynn1":
        raise ValueError("worker identity must be Ashlynn1")
    return {
        "worker": worker_name,
        "stage": decision.stage.value,
        "hash_intensity_pct": decision.hash_intensity_pct,
        "decision_reason": decision.reason,
        "temperature_c": observation.temperature_c,
        "battery_pct": observation.battery_pct,
        "cpu_pct": observation.cpu_pct,
        "memory_pct": observation.memory_pct,
        "external_worker_connected": observation.external_worker_connected,
        "hashes_seen": hashes_seen,
        "accepted_shares": accepted_shares,
        "rejected_shares": rejected_shares,
        "stale_jobs": stale_jobs,
        "uptime_seconds": uptime_seconds,
        "block_found": False,
        "block_submitted": False,
        "block_accepted": False,
        "note": "Set block fields only from verified node responses."
    }
