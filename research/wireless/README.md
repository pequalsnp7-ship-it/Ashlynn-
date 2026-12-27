# Ashlynn NSIS / M-311: Geometric Wireless Measurement Benchmark

**Status: research prototype; no phone measurements or performance result are claimed yet.**

This work package turns the M-311 geometric-state idea into a falsifiable phone-to-phone wireless-channel experiment. It begins with an auditable classical baseline and a session-held-out evaluation. It does not claim a new cryptographic attack, a polynomial-time result, or a validated electromagnetic field solver.

## Research question

Do geometric invariants derived from transmitter/receiver position and orientation improve prediction of measured wireless path loss on sessions and devices not used for fitting, compared with a free-space/log-distance baseline?

This is deliberately narrower than "M-311 solves wireless propagation." A positive result must survive preregistered splits, device holdouts, uncertainty estimates, and independent reproduction.

## Why this is timely

There is an established and active research foundation:

- **Wi-GATr** uses a geometric-algebra transformer for wireless propagation, including scene geometry and antenna pose. Its ICLR 2025 paper evaluates received-power and delay-spread prediction and reports real-world transfer results. See [ICLR 2025 paper](https://proceedings.iclr.cc/paper_files/paper/2025/file/70596d70542c51c8d9b4e423f4bf2736-Paper-Conference.pdf) and [arXiv:2406.14995](https://arxiv.org/abs/2406.14995).
- **GAI-NeRF** (April 2026) explores geometric-algebra-informed neural radiance fields for wireless-channel prediction and reports indoor real-world datasets. See [arXiv:2604.11983](https://arxiv.org/abs/2604.11983).
- **ChannelLM** (published October 1, 2026) combines environment reconstruction, radio-propagation features, and channel prediction for 6G digital-twin scenarios. See [npj Wireless Technology (2026)](https://www.nature.com/articles/s44459-026-00088-1).
- The **CAEZ-WIFI** project publishes real-world Wi-Fi CSI datasets and a software-defined measurement testbed, including a dataset collected with an iPhone 15 Pro. See [ETH Zurich CAEZ-WIFI](https://iip.ethz.ch/datasets/caez.html).

These works establish that geometry-aware wireless prediction is a serious research area. They do **not** establish that M-311 improves on them. That is the experimental question.

## What this first implementation does

The Python module at research/wireless/m311_wireless_baseline.py:

1. Reads a CSV of measurements collected by an authorized phone test application or RF instrument.
2. Derives link distance and free-space path loss.
3. Converts phone azimuth/elevation into unit boresight vectors.
4. Computes geometric-algebra-inspired invariants:
   - transmitter boresight dot link direction;
   - receiver boresight dot reverse link direction;
   - bivector magnitude |a ^ b| for each antenna/link pair;
   - transmitter/receiver boresight dot product.
5. Fits two transparent ridge-regression baselines:
   - distance/frequency only;
   - distance/frequency plus geometric invariants.
6. Holds out complete measurement sessions, rather than randomly splitting rows, and reports MAE, RMSE, and mean error.

The dot and wedge-derived quantities are invariant under a common rigid rotation of the coordinate frame. In this first version they are Euclidean 3D geometric features, not a full spacetime-algebra Maxwell solver.

## Measurement CSV schema

The CSV must include:

    session_id,tx_x_m,tx_y_m,tx_z_m,rx_x_m,rx_y_m,rx_z_m,tx_azimuth_deg,tx_elevation_deg,rx_azimuth_deg,rx_elevation_deg,frequency_hz,tx_power_dbm,rssi_dbm

Coordinates are in metres in one consistent local frame. Azimuth is measured from +x toward +y; elevation is measured above the xy-plane. Antenna boresight directions must use the same convention. tx_power_dbm and rssi_dbm must be calibrated/traceable measurements for the same link and frequency. Record the instrument, phone model, OS version, radio mode, channel/bandwidth, firmware, measurement uncertainty, environment, and timestamp in a companion metadata file.

Do not assume Android exposes peer-link RSSI or Wi-Fi CSI through public APIs on every model. For Wi-Fi Direct, Bluetooth, or USB transport, record only values the device actually exposes. If peer RSSI, transmit power, or CSI is unavailable, use a supported external RF instrument/testbed or mark the field unavailable; do not substitute access-point RSSI and label it peer-link RSSI.

## Minimum experiment

- Two phones under test; record exact model, radio chipset where known, OS/build, and antenna orientation.
- Run separate test campaigns for Wi-Fi Direct and Bluetooth. USB-C is a transport/control baseline, not an RF channel measurement.
- Use a quiet, documented environment first, then repeat with controlled obstruction and multipath conditions.
- Capture at least 10 independent sessions per environment and vary distance, phone orientation, and device placement. More sessions and multiple device pairs are needed for generalization claims.
- Randomize test order and include repeated reference positions to estimate drift.
- Synchronize timestamps as well as possible; report synchronization uncertainty.
- Keep raw measurements immutable and hash each CSV/metadata file for provenance.

## Evaluation protocol

1. Freeze the CSV schema, feature definitions, model settings, and split policy before examining held-out results.
2. Split by complete session and, in a second experiment, by held-out device pair.
3. Compare the two included models on identical held-out records.
4. Report MAE/RMSE with bootstrap confidence intervals resampled by session, not by individual packet.
5. Report performance separately by radio mode, band, environment, distance range, and device pair.
6. Include a null/ablation model without orientation features.
7. Publish raw data (with consent and privacy review), collection scripts, exact software versions, and all failed as well as successful runs.

A claim of improvement requires the geometry-augmented model to beat the baseline on held-out sessions and held-out device pairs, with uncertainty intervals and no leakage. A claim of a new physical law or breakthrough requires substantially stronger independent evidence.

## Running

From the repository root:

    python -m unittest tests.test_m311_wireless_baseline -v
    python research/wireless/m311_wireless_baseline.py measurements.csv --output report.json

Python standard library only.

## Scope and safety

This is a measurement and prediction project. It does not intercept third-party traffic, bypass Wi-Fi/Bluetooth encryption, recover plaintext from ciphertext, or attempt unauthorized access. Packet payloads are unnecessary for channel prediction. Use only test devices, networks, and data for which the operator has permission.

## Milestones

- [x] Define a falsifiable wireless-channel research question.
- [x] Add a reproducible CSV-based geometric measurement baseline.
- [x] Add unit tests for reference path loss, alignment, wedge magnitude, and session holdout.
- [ ] Run the unit tests in repository CI and record the exact run.
- [ ] Build/validate the Android measurement collector and document API limitations per device.
- [ ] Collect and publish a consented, hashed phone-to-phone dataset.
- [ ] Compare against Wi-GATr/GAI-NeRF-compatible baselines where their code/data permit.
- [ ] Obtain independent reproduction before making a public breakthrough claim.

**Public-claims rule:** Until the unchecked milestones are complete, describe this as a new M-311 research prototype and experiment proposal—not a demonstrated breakthrough.
