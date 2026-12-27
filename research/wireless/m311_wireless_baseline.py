#!/usr/bin/env python3
"""Reproducible, measurement-only baseline for M-311 wireless channel experiments.

Input is a CSV exported by an authorized phone test app or RF instrument.
This module does not capture traffic, control radios, or infer plaintext.
It compares a free-space/log-distance baseline with a geometry-augmented
least-squares model using transmitter/receiver positions and orientations.

Required CSV columns:
session_id,tx_x_m,tx_y_m,tx_z_m,rx_x_m,rx_y_m,rx_z_m,
tx_azimuth_deg,tx_elevation_deg,rx_azimuth_deg,rx_elevation_deg,
frequency_hz,tx_power_dbm,rssi_dbm

All evaluation splits are grouped by session_id to reduce leakage.
Only the Python standard library is required.
"""
from __future__ import annotations

import argparse
import csv
import json
import math
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable, Sequence

C_M_S = 299_792_458.0
REQUIRED = (
    "session_id", "tx_x_m", "tx_y_m", "tx_z_m",
    "rx_x_m", "rx_y_m", "rx_z_m",
    "tx_azimuth_deg", "tx_elevation_deg",
    "rx_azimuth_deg", "rx_elevation_deg",
    "frequency_hz", "tx_power_dbm", "rssi_dbm",
)


@dataclass(frozen=True)
class Sample:
    session_id: str
    distance_m: float
    frequency_hz: float
    path_loss_db: float
    fspl_db: float
    tx_alignment: float
    rx_alignment: float
    tx_wedge_norm: float
    rx_wedge_norm: float
    antenna_axis_dot: float


def _number(row: dict[str, str], key: str) -> float:
    try:
        value = float(row[key])
    except (KeyError, TypeError, ValueError) as exc:
        raise ValueError(f"missing or invalid numeric column: {key}") from exc
    if not math.isfinite(value):
        raise ValueError(f"non-finite numeric value in column: {key}")
    return value


def _unit_boresight(azimuth_deg: float, elevation_deg: float) -> tuple[float, float, float]:
    az = math.radians(azimuth_deg)
    el = math.radians(elevation_deg)
    ce = math.cos(el)
    return (ce * math.cos(az), ce * math.sin(az), math.sin(el))


def _dot(a: Sequence[float], b: Sequence[float]) -> float:
    return sum(x * y for x, y in zip(a, b))


def _norm(a: Sequence[float]) -> float:
    return math.sqrt(_dot(a, a))


def _wedge_norm(a: Sequence[float], b: Sequence[float]) -> float:
    """Magnitude of the bivector a ^ b; invariant under common rotations."""
    aa, bb, ab = _dot(a, a), _dot(b, b), _dot(a, b)
    return math.sqrt(max(0.0, aa * bb - ab * ab))


def free_space_path_loss_db(distance_m: float, frequency_hz: float) -> float:
    if distance_m <= 0 or frequency_hz <= 0:
        raise ValueError("distance_m and frequency_hz must be positive")
    return 20.0 * math.log10(4.0 * math.pi * distance_m * frequency_hz / C_M_S)


def sample_from_row(row: dict[str, str]) -> Sample:
    missing = [name for name in REQUIRED if name not in row]
    if missing:
        raise ValueError("missing required columns: " + ", ".join(missing))

    tx = tuple(_number(row, f"tx_{axis}_m") for axis in ("x", "y", "z"))
    rx = tuple(_number(row, f"rx_{axis}_m") for axis in ("x", "y", "z"))
    delta = tuple(r - t for t, r in zip(tx, rx))
    distance = _norm(delta)
    if distance <= 0:
        raise ValueError("transmitter and receiver positions must differ")

    direction = tuple(v / distance for v in delta)
    tx_axis = _unit_boresight(
        _number(row, "tx_azimuth_deg"), _number(row, "tx_elevation_deg")
    )
    rx_axis = _unit_boresight(
        _number(row, "rx_azimuth_deg"), _number(row, "rx_elevation_deg")
    )
    reverse_direction = tuple(-v for v in direction)

    frequency = _number(row, "frequency_hz")
    tx_power = _number(row, "tx_power_dbm")
    rssi = _number(row, "rssi_dbm")
    if frequency <= 0:
        raise ValueError("frequency_hz must be positive")

    return Sample(
        session_id=str(row["session_id"]),
        distance_m=distance,
        frequency_hz=frequency,
        path_loss_db=tx_power - rssi,
        fspl_db=free_space_path_loss_db(distance, frequency),
        tx_alignment=_dot(tx_axis, direction),
        rx_alignment=_dot(rx_axis, reverse_direction),
        tx_wedge_norm=_wedge_norm(tx_axis, direction),
        rx_wedge_norm=_wedge_norm(rx_axis, reverse_direction),
        antenna_axis_dot=_dot(tx_axis, rx_axis),
    )


def load_csv(path: str | Path) -> list[Sample]:
    with open(path, newline="", encoding="utf-8") as handle:
        reader = csv.DictReader(handle)
        missing = [name for name in REQUIRED if name not in (reader.fieldnames or [])]
        if missing:
            raise ValueError("CSV missing required columns: " + ", ".join(missing))
        samples = [sample_from_row(row) for row in reader]
    if len(samples) < 4:
        raise ValueError("at least four measurements are required")
    return samples


def _solve(matrix: list[list[float]], vector: list[float]) -> list[float]:
    """Gaussian elimination with partial pivoting."""
    n = len(vector)
    a = [list(matrix[i]) + [vector[i]] for i in range(n)]
    for col in range(n):
        pivot = max(range(col, n), key=lambda r: abs(a[r][col]))
        if abs(a[pivot][col]) < 1e-12:
            raise ValueError("singular regression design; collect more varied samples")
        a[col], a[pivot] = a[pivot], a[col]
        scale = a[col][col]
        for j in range(col, n + 1):
            a[col][j] /= scale
        for row in range(n):
            if row == col:
                continue
            factor = a[row][col]
            for j in range(col, n + 1):
                a[row][j] -= factor * a[col][j]
    return [a[i][n] for i in range(n)]


def fit_ridge(features: Sequence[Sequence[float]], targets: Sequence[float],
              ridge: float = 1e-6) -> list[float]:
    if not features or len(features) != len(targets):
        raise ValueError("features and targets must be non-empty and equally sized")
    width = len(features[0])
    if any(len(row) != width for row in features):
        raise ValueError("inconsistent feature widths")
    xtx = [[0.0] * width for _ in range(width)]
    xty = [0.0] * width
    for row, target in zip(features, targets):
        for i in range(width):
            xty[i] += row[i] * target
            for j in range(width):
                xtx[i][j] += row[i] * row[j]
    for i in range(1, width):  # do not penalize intercept
        xtx[i][i] += ridge
    return _solve(xtx, xty)


def _features(sample: Sample, geometric: bool) -> list[float]:
    base = [1.0, sample.fspl_db]
    if geometric:
        base.extend((
            sample.tx_alignment,
            sample.rx_alignment,
            sample.tx_wedge_norm,
            sample.rx_wedge_norm,
            sample.antenna_axis_dot,
        ))
    return base


def _metrics(actual: Sequence[float], predicted: Sequence[float]) -> dict[str, float]:
    errors = [p - a for a, p in zip(actual, predicted)]
    return {
        "count": len(errors),
        "mae_db": sum(abs(e) for e in errors) / len(errors),
        "rmse_db": math.sqrt(sum(e * e for e in errors) / len(errors)),
        "mean_error_db": sum(errors) / len(errors),
    }


def _grouped_split(samples: Sequence[Sample], test_fraction: float
                   ) -> tuple[list[Sample], list[Sample]]:
    sessions = sorted({s.session_id for s in samples})
    if len(sessions) < 2:
        raise ValueError("need at least two distinct session_id groups for holdout testing")
    n_test = max(1, math.ceil(len(sessions) * test_fraction))
    n_test = min(n_test, len(sessions) - 1)
    test_sessions = set(sessions[-n_test:])
    train = [s for s in samples if s.session_id not in test_sessions]
    test = [s for s in samples if s.session_id in test_sessions]
    return train, test


def evaluate(samples: Sequence[Sample], test_fraction: float = 0.25) -> dict:
    if not 0.05 <= test_fraction <= 0.5:
        raise ValueError("test_fraction must be between 0.05 and 0.5")
    train, test = _grouped_split(samples, test_fraction)
    y_train = [s.path_loss_db for s in train]
    y_test = [s.path_loss_db for s in test]

    outputs = {}
    for label, geometric in (("distance_frequency_baseline", False),
                             ("geometry_augmented", True)):
        x_train = [_features(s, geometric) for s in train]
        x_test = [_features(s, geometric) for s in test]
        coefficients = fit_ridge(x_train, y_train)
        predictions = [
            sum(c * x for c, x in zip(coefficients, row)) for row in x_test
        ]
        outputs[label] = {
            "metrics": _metrics(y_test, predictions),
            "coefficients": coefficients,
        }

    outputs["experiment"] = {
        "total_samples": len(samples),
        "train_samples": len(train),
        "test_samples": len(test),
        "train_sessions": sorted({s.session_id for s in train}),
        "test_sessions": sorted({s.session_id for s in test}),
        "target": "measured_path_loss_db = tx_power_dbm - rssi_dbm",
        "split": "held-out session groups; no row-wise random split",
        "note": (
            "This is a transparent regression baseline, not a validated RF "
            "propagation solver. Improvement must be shown on independent "
            "sessions and devices before making performance claims."
        ),
    }
    return outputs


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv_file", help="authorized phone/RF measurement CSV")
    parser.add_argument("--test-fraction", type=float, default=0.25)
    parser.add_argument("--output", help="optional JSON output path")
    args = parser.parse_args()

    report = evaluate(load_csv(args.csv_file), args.test_fraction)
    rendered = json.dumps(report, indent=2, sort_keys=True)
    if args.output:
        Path(args.output).write_text(rendered + "\n", encoding="utf-8")
    print(rendered)


if __name__ == "__main__":
    main()
