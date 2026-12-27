# Ashlynn M-311 Wireless Collector (Android)

Prototype field collector for authorized two-device wireless measurements. It records BLE beacon RSSI, optional advertised transmit-power metadata, phone orientation from the rotation-vector sensor, session timestamps, and operator-entered test labels. It can also request Wi-Fi Direct peer discovery; Android does not expose peer RSSI through the standard discovery callback.

## Build

Requirements: Android Studio or Gradle 8.9 with JDK 17 and Android SDK platform 35.

From this directory:

```bash
gradle :app:assembleDebug
```

Install `app/build/outputs/apk/debug/app-debug.apk` on both Samsung Galaxy A17 5G test phones. Allow Nearby Devices permissions and enable Bluetooth.

## Two-phone test

1. Put both phones in the same test session and record the environment, approximate separation, and obstruction labels in the app.
2. Press **Start BLE measurement** on both phones. Each advertises the same test service UUID and scans for the other phone's advertisement.
3. Run a fixed protocol: stationary clear line-of-sight, several measured distances, body obstruction, one wall, phone rotation, and controlled movement. Repeat each condition and keep the test schedule consistent.
4. Press **Stop measurement**, then **Share CSV file** to export each phone's own observations.
5. Preserve raw CSV files unchanged. Record phone OS/build, app commit, trial condition, and any deviations in a separate session log.

## Data interpretation and limitations

- RSSI is a receiver-reported BLE signal-strength observation, not a calibrated distance or a complete measure of application throughput, latency, or packet delivery.
- Advertised TX power is optional and may be absent. Blank values are expected; do not substitute a guessed value.
- Orientation is the phone's rotation-vector estimate, not a calibrated antenna boresight or absolute pose.
- Wi-Fi Direct discovery logs peer counts only. This prototype does not capture third-party traffic, bypass encryption, or infer plaintext.
- Device clocks may not be synchronized precisely. Use the session ID and event sequence; synchronize clocks before trials if cross-device timing is central.
- Android may throttle BLE scanning/advertising, and background execution may be restricted. Keep the app visible during pilot measurements.
- This is a data-collection prototype, not a validated predictive model or a field-certified RF instrument.

## Next engineering steps

1. Add a synchronized session-start protocol and explicit device role labels.
2. Add BLE advertisement sequence numbers and application-level acknowledgment/round-trip measurements.
3. Add a Wi-Fi Direct data-channel test for owned devices, logging packet delivery and latency.
4. Adapt the Python baseline to the collector's actual BLE schema; preserve train/test separation by session and environment.
5. Implement the M-311 geometric state and compare it against simple baselines on held-out trials.
