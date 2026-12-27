import unittest

from research.wireless.m311_wireless_baseline import (
    Sample,
    _grouped_split,
    free_space_path_loss_db,
    sample_from_row,
    evaluate,
)


class WirelessBaselineTests(unittest.TestCase):
    def test_free_space_path_loss_reference(self):
        value = free_space_path_loss_db(1.0, 2.4e9)
        self.assertAlmostEqual(value, 40.05, delta=0.1)

    def test_aligned_boresights_have_unit_alignment_and_zero_wedge(self):
        row = {
            "session_id": "s1",
            "tx_x_m": "0", "tx_y_m": "0", "tx_z_m": "0",
            "rx_x_m": "2", "rx_y_m": "0", "rx_z_m": "0",
            "tx_azimuth_deg": "0", "tx_elevation_deg": "0",
            "rx_azimuth_deg": "180", "rx_elevation_deg": "0",
            "frequency_hz": "2400000000",
            "tx_power_dbm": "10", "rssi_dbm": "-45",
        }
        sample = sample_from_row(row)
        self.assertAlmostEqual(sample.tx_alignment, 1.0, places=10)
        self.assertAlmostEqual(sample.rx_alignment, 1.0, places=10)
        self.assertAlmostEqual(sample.tx_wedge_norm, 0.0, places=10)
        self.assertAlmostEqual(sample.rx_wedge_norm, 0.0, places=10)

    def test_rejects_coincident_antennas(self):
        row = {
            "session_id": "s1",
            "tx_x_m": "0", "tx_y_m": "0", "tx_z_m": "0",
            "rx_x_m": "0", "rx_y_m": "0", "rx_z_m": "0",
            "tx_azimuth_deg": "0", "tx_elevation_deg": "0",
            "rx_azimuth_deg": "0", "rx_elevation_deg": "0",
            "frequency_hz": "2400000000",
            "tx_power_dbm": "10", "rssi_dbm": "-45",
        }
        with self.assertRaises(ValueError):
            sample_from_row(row)

    def test_holdout_split_is_by_session(self):
        samples = [
            Sample(str(session), 1.0 + i, 2.4e9, 50.0, 40.0 + i,
                   0.1 * i, 0.2 * i, 0.3, 0.4, 0.5)
            for session in range(4)
            for i in range(3)
        ]
        train, test = _grouped_split(samples, 0.25)
        self.assertTrue({s.session_id for s in train}.isdisjoint(
            {s.session_id for s in test}
        ))

    def test_evaluation_reports_both_models(self):
        samples = []
        for session in range(4):
            for i in range(8):
                fspl = 42.0 + 0.7 * i + 0.2 * session
                tx = -0.8 + 0.21 * i
                rx = 0.75 - 0.13 * i
                tw = 0.1 + 0.07 * i
                rw = 0.8 - 0.05 * i
                axis = -0.6 + 0.09 * (i + session)
                target = 4.0 + 1.02 * fspl - 1.5 * tx + 0.8 * rx
                target += 0.4 * tw - 0.3 * rw + 0.2 * axis
                samples.append(Sample(
                    str(session), 1.0 + i, 2.4e9, target, fspl,
                    tx, rx, tw, rw, axis
                ))
        result = evaluate(samples)
        self.assertIn("distance_frequency_baseline", result)
        self.assertIn("geometry_augmented", result)
        self.assertEqual(result["experiment"]["test_samples"], 8)
        self.assertEqual(result["geometry_augmented"]["metrics"]["count"], 8)


if __name__ == "__main__":
    unittest.main()
