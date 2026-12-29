"""Offline tests for the exclusive Ashlynn1 mainnet mode boundary."""
import unittest

from bitcoin_mode_controller import MainnetModeController


class MainnetModeControllerTests(unittest.TestCase):
    def test_modes_are_mutually_exclusive_and_switch_stops_previous(self):
        c = MainnetModeController({})
        c.select("OCEAN_POOL")
        self.assertEqual(c.snapshot()["mode"], "OCEAN_POOL")
        c.select("SOLO")
        s = c.snapshot()
        self.assertEqual(s["mode"], "SOLO")
        self.assertFalse(s["running"])
        self.assertTrue(s["modes_mutually_exclusive"])

    def test_ocean_pool_preflight_does_not_claim_auth_or_hashing(self):
        c = MainnetModeController({
            "ASHLYNN_OCEAN_STRATUM_URL": "stratum+tcp://127.0.0.1:1",
            "ASHLYNN_BTC_ADDRESS": "bc1qexample",
        })
        p = c.preflight("OCEAN_POOL", timeout=0.01)
        self.assertEqual(p.checks["stratum_authentication"], "NOT_TESTED")
        self.assertEqual(p.checks["asic_worker"], "NOT_CONNECTED")
        self.assertIn("ASIC Stratum authentication and accepted-share telemetry are not connected to this controller.", p.blockers)
        self.assertFalse(c.snapshot()["hashing_claimed"])

    def test_solo_requires_rpc_and_external_worker_bridge(self):
        c = MainnetModeController({
            "ASHLYNN_BTC_RPC_URL": "https://rpc.example.invalid",
            "ASHLYNN_BTC_ADDRESS": "bc1qexample",
        })
        p = c.preflight("SOLO")
        self.assertEqual(p.checks["rpc_endpoint"], "CONFIGURED")
        self.assertEqual(p.checks["external_hash_worker"], "NOT_CONNECTED")
        self.assertTrue(any("ASIC/block-template work bridge" in x for x in p.blockers))
        self.assertFalse(c.snapshot()["block_submission_claimed"])

    def test_unknown_or_invalid_mode_rejected(self):
        c = MainnetModeController({})
        with self.assertRaises(ValueError):
            c.select("HYBRID")
        with self.assertRaises(ValueError):
            c.preflight()

    def test_switch_clears_previous_mode_preflight(self):
        c = MainnetModeController({})
        c.preflight("SOLO")
        c.select("OCEAN_POOL")
        self.assertIsNone(c.snapshot()["preflight"])

    def test_malformed_pool_port_is_reported_not_raised(self):
        c = MainnetModeController({
            "ASHLYNN_OCEAN_STRATUM_URL": "stratum+tcp://pool.example:invalid",
            "ASHLYNN_BTC_ADDRESS": "bc1qexample",
        })
        p = c.preflight("OCEAN_POOL")
        self.assertEqual(p.checks["pool_endpoint"], "MISSING_OR_INVALID")

    def test_stop_clears_mode(self):
        c = MainnetModeController({})
        c.select("SOLO")
        r = c.stop()
        self.assertEqual(r["status"], "STOPPED")
        self.assertIsNone(c.snapshot()["mode"])

    def test_m311_is_hardware_independent(self):
        c = MainnetModeController({})
        s = c.snapshot()
        self.assertTrue(s["m311_model_hardware_independent"])
        self.assertFalse(s["bm1370_limits_in_m311_model"])
        self.assertFalse(s["asic_frequency_or_voltage_changed"])


if __name__ == "__main__":
    unittest.main()
