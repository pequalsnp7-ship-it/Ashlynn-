import unittest

from solo_governor import SoloEvidence, SoloGovernor


class SoloGovernorTests(unittest.TestCase):
    def test_monitor_never_hashes_or_submits(self):
        g = SoloGovernor(1)
        e = SoloEvidence(True, True, True, True, True, True, True)
        s = g.snapshot(e)
        self.assertEqual(s["stage"], "MONITOR")
        self.assertFalse(s["hashing_authorized"])
        self.assertFalse(s["block_submission_authorized"])

    def test_prepare_stages_but_does_not_hash_or_submit(self):
        g = SoloGovernor(2)
        e = SoloEvidence(True, True, True, True, True, True, True)
        s = g.snapshot(e)
        self.assertEqual((s["max_lanes"], s["max_logical_agents"]), (25, 250))
        self.assertFalse(s["hashing_authorized"])
        self.assertFalse(s["block_submission_authorized"])

    def test_active_requires_mainnet_fresh_template_and_worker(self):
        g = SoloGovernor(3)
        self.assertFalse(g.hashing_authorized(SoloEvidence()))
        e = SoloEvidence(True, True, True, True)
        self.assertTrue(g.hashing_authorized(e))
        self.assertEqual(g.snapshot(e)["max_lanes"], 100)

    def test_active_fails_closed_on_wrong_network(self):
        g = SoloGovernor(3)
        e = SoloEvidence(True, False, True, True)
        self.assertFalse(g.hashing_authorized(e))

    def test_submission_requires_full_block_pow_and_node_validation(self):
        g = SoloGovernor(3)
        ready = dict(bitcoin_network=True, mainnet=True, template_fresh=True,
                     external_hash_worker_connected=True)
        self.assertFalse(g.submission_authorized(SoloEvidence(**ready)))
        self.assertFalse(g.submission_authorized(SoloEvidence(
            **ready, candidate_is_full_block=True, candidate_pow_valid=True,
            independent_node_consensus_valid=False)))
        self.assertTrue(g.submission_authorized(SoloEvidence(
            **ready, candidate_is_full_block=True, candidate_pow_valid=True,
            independent_node_consensus_valid=True)))

    def test_invalid_tier_rejected(self):
        with self.assertRaises(ValueError):
            SoloGovernor(4)


if __name__ == "__main__":
    unittest.main()
