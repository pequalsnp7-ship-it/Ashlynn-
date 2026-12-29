#!/usr/bin/env python3
"""
ASHLYNN NSIS / M-311 — 1,000-lane Darwinian engine with Channel 37 control.

Channel 37 values mirror M311_Bitcoin_Entry11_Frequency_IHO_SEB.lean:
  start 14.4; crossing 588.8; low/high multipliers 32 / 33.5;
  hysteresis 0.05; IHO index band [4.2, 4.5]; reference 1787/2000.

The crossing is a mode-switch threshold, NOT a frequency ceiling. Initial
seeding uses the documented start-to-crossing interval; later transitions
may cross above it. The 77-trillion figure is logical scale only, not 77T
running processes or theorem assumptions.

Each lane carries a 640-bit Boolean header-state representation AND an exact
rational Channel 37 controller state. This controller is not a physical ASIC
frequency command, a SHA-256d shortcut, or proof of reduced PoW work.
Bitcoin consensus and pool share acceptance remain independent.

Production M-311 fitness must be supplied by a separately validated evaluator.
The included fitness function is synthetic and exists only for self-tests.
Python 3.10+, standard library only.
"""
from __future__ import annotations

import argparse
import json
import math
import secrets
from dataclasses import dataclass
from fractions import Fraction
from typing import Callable, Sequence

LANE_COUNT = 1000
LOGICAL_AGENT_SCALE = 77_000_000_000_000
STATE_BITS = 640
STATE_BYTES = STATE_BITS // 8

CHANNEL_START = Fraction(72, 5)          # 14.4
CHANNEL_CROSSING = Fraction(2944, 5)    # 588.8
MULTIPLIER_LOW = Fraction(32, 1)
MULTIPLIER_HIGH = Fraction(67, 2)       # 33.5
HYSTERESIS = Fraction(1, 20)            # 0.05
RELEASE_THRESHOLD = CHANNEL_CROSSING - HYSTERESIS
IHO_LOWER = Fraction(21, 5)             # 4.2
IHO_UPPER = Fraction(9, 2)              # 4.5
IHO_REFERENCE = Fraction(1787, 2000)    # 0.8935; separate alignment reference

Fitness = Callable[["Lane"], float]


@dataclass(frozen=True)
class Channel37State:
    frequency: Fraction
    mode: str
    multiplier: Fraction
    cycle: int
    iho_index: Fraction
    alignment_reference: Fraction = IHO_REFERENCE


@dataclass(frozen=True)
class Lane:
    lane_id: int
    state: bytes
    controller: Channel37State
    generation: int
    parent_lane: int | None
    seed_tag: str


def channel37_admissible(s: Channel37State) -> bool:
    return (
        s.frequency >= CHANNEL_START
        and s.mode in ("low", "high")
        and s.multiplier == (MULTIPLIER_LOW if s.mode == "low" else MULTIPLIER_HIGH)
        and IHO_LOWER <= s.iho_index <= IHO_UPPER
        and s.alignment_reference == IHO_REFERENCE
        and s.cycle >= 0
    )


def channel37_next_mode(current_mode: str, next_frequency: Fraction) -> str:
    if current_mode == "low":
        return "high" if CHANNEL_CROSSING <= next_frequency else "low"
    if current_mode == "high":
        return "low" if next_frequency <= RELEASE_THRESHOLD else "high"
    raise ValueError("unknown Channel 37 mode")


def channel37_transition(
    current: Channel37State,
    next_frequency: Fraction,
    next_iho_index: Fraction,
) -> Channel37State:
    """Exact-rational SEB transition matching the Lean Channel 37 contract."""
    if not channel37_admissible(current):
        raise ValueError("current Channel 37 state is not admissible")
    if next_frequency < CHANNEL_START:
        raise ValueError("next frequency violates Channel 37 start threshold")
    if not IHO_LOWER <= next_iho_index <= IHO_UPPER:
        raise ValueError("next IHO index is outside the exact [4.2, 4.5] band")
    next_mode = channel37_next_mode(current.mode, next_frequency)
    next_state = Channel37State(
        frequency=next_frequency,
        mode=next_mode,
        multiplier=MULTIPLIER_LOW if next_mode == "low" else MULTIPLIER_HIGH,
        cycle=current.cycle + 1,
        iho_index=next_iho_index,
        alignment_reference=IHO_REFERENCE,
    )
    if not channel37_admissible(next_state):
        raise AssertionError("Channel 37 transition emitted an inadmissible state")
    assert current.cycle <= next_state.cycle
    return next_state


def random_state(rng) -> bytes:
    return rng.getrandbits(STATE_BITS).to_bytes(STATE_BYTES, "big")


def random_channel37_state(rng) -> Channel37State:
    # Exact hundredths across the documented initialization interval.
    freq_hundredths = rng.randrange(1440, 58881)
    # Exact thousandths inside the declared IHO admissibility band.
    iho_thousandths = rng.randrange(4200, 4501)
    mode = "low"
    frequency = Fraction(freq_hundredths, 100)
    mode = channel37_next_mode(mode, frequency)
    return Channel37State(
        frequency=frequency,
        mode=mode,
        multiplier=MULTIPLIER_LOW if mode == "low" else MULTIPLIER_HIGH,
        cycle=0,
        iho_index=Fraction(iho_thousandths, 1000),
    )


def mutate(state: bytes, probability: float, rng) -> bytes:
    if len(state) != STATE_BYTES:
        raise ValueError("Boolean header state must contain exactly 640 coordinates")
    if not 0.0 <= probability <= 1.0:
        raise ValueError("mutation probability must be in [0, 1]")
    value = int.from_bytes(state, "big")
    for bit in range(STATE_BITS):
        if rng.random() < probability:
            value ^= 1 << bit
    return value.to_bytes(STATE_BYTES, "big")


def crossover(a: bytes, b: bytes, rng) -> bytes:
    if len(a) != STATE_BYTES or len(b) != STATE_BYTES:
        raise ValueError("parents must each contain 640 Boolean coordinates")
    av, bv = int.from_bytes(a, "big"), int.from_bytes(b, "big")
    mask = rng.getrandbits(STATE_BITS)
    return ((av & mask) | (bv & (~mask & ((1 << STATE_BITS) - 1)))).to_bytes(
        STATE_BYTES, "big"
    )


def evolve_channel37_controller(
    a: Channel37State, b: Channel37State, mutation_probability: float, rng
) -> Channel37State:
    """Recombine exact controller coordinates, then apply an admissible SEB step."""
    proposed_frequency = (a.frequency + b.frequency) / 2
    proposed_iho = (a.iho_index + b.iho_index) / 2

    if rng.random() < mutation_probability:
        direction = -1 if rng.randrange(2) == 0 else 1
        proposed_frequency += direction * HYSTERESIS
    if rng.random() < mutation_probability:
        direction = -1 if rng.randrange(2) == 0 else 1
        proposed_iho += direction * Fraction(1, 1000)

    # The start threshold is a lower bound; crossing is not a ceiling.
    proposed_frequency = max(CHANNEL_START, proposed_frequency)
    proposed_iho = min(IHO_UPPER, max(IHO_LOWER, proposed_iho))
    return channel37_transition(a, proposed_frequency, proposed_iho)


class DarwinianLaneEngine:
    """Exactly 1,000 lane contexts with exact-rational Channel 37 state."""

    def __init__(
        self,
        lane_count: int = LANE_COUNT,
        logical_agent_scale: int = LOGICAL_AGENT_SCALE,
        mutation_probability: float = 0.005,
        elite_fraction: float = 0.05,
        seed: int | None = None,
    ):
        if lane_count != LANE_COUNT:
            raise ValueError("this configuration is fixed at exactly 1,000 lanes")
        if logical_agent_scale != LOGICAL_AGENT_SCALE:
            raise ValueError("logical agent scale is fixed at 77 trillion")
        if not 0.0 <= mutation_probability <= 1.0:
            raise ValueError("mutation probability must be in [0, 1]")
        if not 0.0 < elite_fraction < 1.0:
            raise ValueError("elite fraction must be between 0 and 1")
        self.lane_count = lane_count
        self.logical_agent_scale = logical_agent_scale
        self.mutation_probability = mutation_probability
        self.elite_count = max(1, int(lane_count * elite_fraction))
        self.rng = secrets.SystemRandom() if seed is None else _DeterministicTestRandom(seed)
        self.generation = 0
        self.lanes: list[Lane] = []
        self._seed_population()

    def _seed_population(self) -> None:
        tag = "cryptographic-random" if isinstance(self.rng, secrets.SystemRandom) else "deterministic-test-seed"
        self.lanes = [
            Lane(i, random_state(self.rng), random_channel37_state(self.rng),
                 0, None, tag)
            for i in range(self.lane_count)
        ]

    def evolve(self, fitness: Fitness, tournament_size: int = 5) -> dict:
        if not callable(fitness):
            raise TypeError("a validated M-311 lane fitness evaluator is required")
        if tournament_size < 2 or tournament_size > self.lane_count:
            raise ValueError("tournament_size must be between 2 and 1,000")

        scored = []
        for lane in self.lanes:
            score = float(fitness(lane))
            if not math.isfinite(score):
                raise ValueError("fitness evaluator returned a non-finite score")
            scored.append((score, lane))
        scored.sort(key=lambda item: item[0], reverse=True)
        score_by_lane = {lane.lane_id: score for score, lane in scored}

        elites = [lane for _, lane in scored[:self.elite_count]]
        pool = [lane for _, lane in scored]
        next_lanes: list[Lane] = []
        for elite in elites:
            next_lanes.append(Lane(
                len(next_lanes), elite.state, elite.controller,
                self.generation + 1, elite.lane_id, "elite-retained"
            ))

        while len(next_lanes) < self.lane_count:
            p1 = self._tournament(pool, score_by_lane, tournament_size)
            p2 = self._tournament(pool, score_by_lane, tournament_size)
            child_bits = crossover(p1.state, p2.state, self.rng)
            child_bits = mutate(child_bits, self.mutation_probability, self.rng)
            child_controller = evolve_channel37_controller(
                p1.controller, p2.controller, self.mutation_probability, self.rng
            )
            next_lanes.append(Lane(
                len(next_lanes), child_bits, child_controller,
                self.generation + 1, p1.lane_id, "recombined-mutant"
            ))

        self.generation += 1
        self.lanes = next_lanes
        unique = len({(lane.state, lane.controller) for lane in self.lanes})
        return {
            "generation": self.generation,
            "lane_count": self.lane_count,
            "logical_agent_scale": self.logical_agent_scale,
            "materialized_lane_states": len(self.lanes),
            "best_fitness_before_transition": scored[0][0],
            "mean_fitness_before_transition": sum(s for s, _ in scored) / len(scored),
            "elite_retained": self.elite_count,
            "unique_state_count_after_transition": unique,
            "diversity_fraction_after_transition": unique / self.lane_count,
            "mutation_probability": self.mutation_probability,
            "selection": "fitness-ranked tournament selection",
            "recombination": "uniform Boolean crossover + exact-rational controller recombination",
            "mutation": "Boolean bit flips + bounded exact-rational Channel 37 perturbations",
            "channel_37": {
                "start": str(CHANNEL_START),
                "crossing": str(CHANNEL_CROSSING),
                "crossing_is_ceiling": False,
                "low_multiplier": str(MULTIPLIER_LOW),
                "high_multiplier": str(MULTIPLIER_HIGH),
                "hysteresis": str(HYSTERESIS),
                "release_threshold": str(RELEASE_THRESHOLD),
                "iho_band": [str(IHO_LOWER), str(IHO_UPPER)],
                "alignment_reference": str(IHO_REFERENCE),
                "all_lane_controllers_admissible": all(
                    channel37_admissible(lane.controller) for lane in self.lanes
                ),
                "non_elite_controller_cycles_advance": all(
                    lane.controller.cycle > 0
                    for lane in self.lanes if lane.seed_tag == "recombined-mutant"
                ),
            },
            "fitness_source": "caller-supplied evaluator; independently validate before production",
            "bitcoin_share_status": "not a Stratum share; pool acceptance not implied",
        }

    def _tournament(
        self, pool: Sequence[Lane], score_by_lane: dict[int, float], size: int
    ) -> Lane:
        candidates = [pool[self.rng.randrange(len(pool))] for _ in range(size)]
        return max(candidates, key=lambda lane: score_by_lane[lane.lane_id])


class _DeterministicTestRandom:
    """Reproducible RNG for self-tests only; never use as a production seed source."""
    def __init__(self, seed: int):
        import random
        self._rng = random.Random(seed)

    def getrandbits(self, bits: int) -> int:
        return self._rng.getrandbits(bits)

    def random(self) -> float:
        return self._rng.random()

    def randrange(self, start: int, stop: int | None = None) -> int:
        # Match random.Random.randrange(start[, stop]) for seeded self-tests.
        return self._rng.randrange(start) if stop is None else self._rng.randrange(start, stop)


def test_only_fitness(lane: Lane) -> float:
    """Synthetic test objective; not an M-311 or Bitcoin PoW evaluator."""
    bit_cost = int.from_bytes(lane.state, "big").bit_count()
    channel_distance = abs(lane.controller.frequency - CHANNEL_CROSSING)
    iho_center_distance = abs(lane.controller.iho_index - (IHO_LOWER + IHO_UPPER) / 2)
    # Arbitrary synthetic weights solely to exercise both Boolean and controller data.
    return -float(bit_cost) - float(channel_distance) - 100.0 * float(iho_center_distance)


def self_test() -> None:
    engine = DarwinianLaneEngine(seed=311)
    assert len(engine.lanes) == LANE_COUNT
    assert all(len(lane.state) == STATE_BYTES for lane in engine.lanes)
    assert all(channel37_admissible(lane.controller) for lane in engine.lanes)
    assert CHANNEL_START == Fraction(72, 5)
    assert CHANNEL_CROSSING == Fraction(2944, 5)
    assert MULTIPLIER_LOW == 32 and MULTIPLIER_HIGH == Fraction(67, 2)
    assert RELEASE_THRESHOLD == Fraction(11775, 20)
    assert IHO_REFERENCE == Fraction(1787, 2000)

    # Verify exact upward crossing and downward hysteresis behavior.
    low = Channel37State(CHANNEL_START, "low", MULTIPLIER_LOW, 0, IHO_LOWER)
    high = channel37_transition(low, CHANNEL_CROSSING, IHO_LOWER)
    assert high.mode == "high" and high.multiplier == MULTIPLIER_HIGH
    back_low = channel37_transition(high, RELEASE_THRESHOLD, IHO_LOWER)
    assert back_low.mode == "low" and back_low.multiplier == MULTIPLIER_LOW
    assert back_low.cycle == 2

    # Crossing is not a ceiling: an admissible high-mode state can exceed it.
    above_crossing = channel37_transition(high, CHANNEL_CROSSING + 1, IHO_LOWER)
    assert above_crossing.frequency > CHANNEL_CROSSING
    assert above_crossing.mode == "high"

    result = engine.evolve(test_only_fitness)
    assert result["generation"] == 1
    assert result["lane_count"] == 1000
    assert result["logical_agent_scale"] == 77_000_000_000_000
    assert result["elite_retained"] == 50
    assert len(engine.lanes) == 1000
    assert all(len(lane.state) == STATE_BYTES for lane in engine.lanes)
    assert all(channel37_admissible(lane.controller) for lane in engine.lanes)
    assert result["channel_37"]["all_lane_controllers_admissible"]
    assert result["channel_37"]["non_elite_controller_cycles_advance"]
    print("PASS: 1,000 lanes; 77-trillion logical scale; exact Channel 37 constants;")
    print("      randomized Boolean/controller seeding; SEB hysteresis;")
    print("      Darwinian selection, crossover, mutation, elite retention, diversity.")
    print("NOTE: synthetic fitness only; no Lean kernel proof, ASIC command, PoW speedup, or accepted shares.")


def main() -> int:
    parser = argparse.ArgumentParser(description="Ashlynn M-311 Channel 37 Darwinian 1,000-lane engine")
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--dry-run", action="store_true",
                        help="randomly seed 1,000 Boolean + Channel 37 controller states")
    parser.add_argument("--mutation-probability", type=float, default=0.005)
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return 0
    if not args.dry_run:
        parser.error("use --dry-run or --self-test; production evolution requires a validated M-311 evaluator adapter")
    engine = DarwinianLaneEngine(mutation_probability=args.mutation_probability)
    print(json.dumps({
        "mode": "random-seeding-only",
        "lanes": len(engine.lanes),
        "logical_agent_scale": LOGICAL_AGENT_SCALE,
        "materialized_states": len(engine.lanes),
        "state_bits_per_lane": STATE_BITS,
        "channel_37_frequency_range_used_for_initial_seeding": [
            str(CHANNEL_START), str(CHANNEL_CROSSING)
        ],
        "channel_37_crossing_is_ceiling": False,
        "channel_37_iho_band": [str(IHO_LOWER), str(IHO_UPPER)],
        "channel_37_alignment_reference": str(IHO_REFERENCE),
        "all_controller_states_admissible": all(
            channel37_admissible(lane.controller) for lane in engine.lanes
        ),
        "mutation_probability_for_evolution": args.mutation_probability,
        "seed_source": "secrets.SystemRandom",
        "m311_fitness_evaluator": "not connected",
        "bitcoin_stratum_jobs_modified": False,
        "accepted_shares_claimed": False,
    }, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
