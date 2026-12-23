import os
import tempfile
import unittest

from SPIDER_FOUNDRY_GBT_CPU import (
    configure_rpc_tls,
    validate_btcd_configuration,
)


class RPCBackendTests(unittest.TestCase):
    def test_btcd_requires_https(self):
        with self.assertRaisesRegex(ValueError, "requires HTTPS"):
            validate_btcd_configuration(
                "http://127.0.0.1:8334", "user", "pass", None, "/tmp/rpc.cert"
            )

    def test_btcd_requires_full_access_credentials(self):
        with self.assertRaisesRegex(ValueError, "full-access"):
            validate_btcd_configuration(
                "https://127.0.0.1:8334", "", "", None, "/tmp/rpc.cert"
            )

    def test_btcd_rejects_core_cookie_auth(self):
        with self.assertRaisesRegex(ValueError, "cookie authentication"):
            validate_btcd_configuration(
                "https://127.0.0.1:8334", "user", "pass", "/tmp/.cookie", "/tmp/rpc.cert"
            )

    def test_btcd_requires_existing_ca_certificate(self):
        with self.assertRaisesRegex(ValueError, "rpc.cert"):
            validate_btcd_configuration(
                "https://127.0.0.1:8334", "user", "pass", None, "/no/such/rpc.cert"
            )

    def test_tls_ca_must_be_https(self):
        with self.assertRaisesRegex(ValueError, "HTTPS"):
            configure_rpc_tls("http://localhost:8332", "/tmp/rpc.cert")

    def test_tls_context_uses_supplied_ca(self):
        with tempfile.NamedTemporaryFile(mode="w", delete=False) as cert:
            cert.write("not a certificate")
            path = cert.name
        try:
            with self.assertRaises(Exception):
                configure_rpc_tls("https://localhost:8334", path)
        finally:
            os.unlink(path)


if __name__ == "__main__":
    unittest.main()
