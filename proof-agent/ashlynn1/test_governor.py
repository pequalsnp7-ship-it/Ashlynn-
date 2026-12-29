import unittest

from governor import Decision, Observation, Stage, decide, telemetry_record


class GovernorTests(unittest.TestCase):
    def obs(self, **updates):
        values = dict(temperature_c=30.0, battery_pct=80.0, cpu_pct=20.0,
                      memory_pct=30.0, external_worker_connected=True)
        values.update(updates)
        return Observation(**values)

    def test_run_stage(self):
        self.assertEqual(decide(self.obs()).stage, Stage.RUN)

    def test_throttle_on_heat(self):
        result = decide(self.obs(temperature_c=43.0))
        self.assertEqual((result.stage, result.hash_intensity_pct),
                         (Stage.THROTTLE, 35))

    def test_pause_on_critical_heat(self):
        self.assertEqual(decide(self.obs(temperature_c=48.0)).stage, Stage.PAUSE)

    def test_pause_without_worker(self):
        self.assertEqual(decide(self.obs(external_worker_connected=False)).stage,
                         Stage.PAUSE)

    def test_telemetry_does_not_invent_hashes(self):
        record = telemetry_record(
            self.obs(), Decision(Stage.RUN, 100, "all_safety_signals_nominal"),
            hashes_seen=0, accepted_shares=0, rejected_shares=0,
            stale_jobs=0, uptime_seconds=1)
        self.assertEqual(record["worker"], "Ashlynn1")
        self.assertEqual(record["hashes_seen"], 0)
        self.assertFalse(record["block_accepted"])

    def test_negative_counter_rejected(self):
        with self.assertRaises(ValueError):
            telemetry_record(
                self.obs(), Decision(Stage.RUN, 100, "nominal"),
                hashes_seen=-1, accepted_shares=0, rejected_shares=0,
                stale_jobs=0, uptime_seconds=1)


if __name__ == "__main__":
    unittest.main()
