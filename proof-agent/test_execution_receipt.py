import base64
import os
import unittest
from unittest.mock import patch

from execution_receipt import make_record, MAGIC
from host_provenance import collect_host_provenance


class ExecutionReceiptTests(unittest.TestCase):
    def test_record_is_canonical_json_with_required_provenance(self):
        import json
        with patch.dict(os.environ, {
            "GITHUB_REPOSITORY": "pequalsnp7-ship-it/Ashlynn-",
            "GITHUB_REF_NAME": "test-branch",
            "GITHUB_SHA": "abc123",
        }, clear=False):
            record = json.loads(make_record())
        self.assertEqual(record["project"], "Ashlynn NSIS / M-311")
        self.assertEqual(record["repository"], "pequalsnp7-ship-it/Ashlynn-")
        self.assertEqual(record["branch"], "test-branch")
        self.assertEqual(record["commit"], "abc123")
        self.assertEqual(record["schema"], "ashlynn-nsis.execution-receipt.v1")
        self.assertIn("Z", record["timestamp_utc"])
        self.assertTrue(record["execution_id"])

    def test_host_provenance_is_disabled_by_default(self):
        with patch.dict(os.environ, {}, clear=True):
            self.assertEqual(collect_host_provenance(), {"collection": "disabled"})

    def test_host_provenance_requires_separate_geo_opt_in(self):
        with patch.dict(os.environ, {"ASHLYNN_PROVENANCE_ENABLED": "1"}, clear=True):
            data = collect_host_provenance()
        self.assertEqual(data["collection"], "enabled")
        self.assertEqual(data["public_ip_geolocation"], "disabled")

    def test_envelope_magic_is_versioned(self):
        self.assertEqual(MAGIC, b"ASHLYNN-OTS-ENC\\x01")


if __name__ == "__main__":
    unittest.main()
