import unittest

from bitcoin_broadcast import btc_from_sats, full_broadcast_report, full_header_record, full_block_record


GENESIS_HEADER = bytes.fromhex(
    "01000000" + "00" * 32 +
    "3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a" +
    "29ab5f49" + "ffff001d" + "1dac2b7c"
)
PAYOUT = "bc1q97zwu5tfzfz9e6c3jkjhecrcrp5cec00slj6rp"


class FullBroadcastTests(unittest.TestCase):
    def test_header_is_exactly_80_bytes_and_all_hashes_full(self):
        r = full_header_record(GENESIS_HEADER)
        self.assertEqual(r["header_length_bytes"], 80)
        self.assertEqual(len(r["header_hex"]), 160)
        self.assertEqual(len(r["sha256d_display_hash"]), 64)
        self.assertEqual(len(r["target_hex_256"]), 64)
        self.assertEqual(r["nonce_hex"], "7c2bac1d")
        self.assertEqual(r["nonce_wire_hex"], "1dac2b7c")
        self.assertEqual(r["sha256d_display_hash"],
                         "000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f")

    def test_header_never_mislabeled_as_full_block(self):
        r = full_broadcast_report(mode="SOLO", payout_address=PAYOUT,
                                  header_bytes=GENESIS_HEADER)
        self.assertEqual(r["candidate"]["payload_kind"], "HEADER_ONLY_NOT_A_BLOCK")
        self.assertEqual(r["network_acceptance"], "NOT_SUBMITTED")
        self.assertEqual(r["payout_address_full"], PAYOUT)

    def test_full_block_contains_untruncated_payload(self):
        raw = GENESIS_HEADER + b"\x01" + b"\x00" * 10
        r = full_block_record(raw)
        self.assertEqual(r["block_hex"], raw.hex())
        self.assertEqual(r["block_length_bytes"], len(raw))
        self.assertEqual(r["header"]["header_hex"], GENESIS_HEADER.hex())

    def test_full_precision_money(self):
        self.assertEqual(btc_from_sats(312500000), "3.12500000")
        self.assertEqual(btc_from_sats(1), "0.00000001")
        with self.assertRaises(ValueError):
            btc_from_sats(-1)

    def test_rpc_response_not_claimed_as_chain_confirmation(self):
        r = full_broadcast_report(mode="SOLO", payout_address=PAYOUT,
                                  block_bytes=GENESIS_HEADER + b"\x01" + b"\x00" * 10,
                                  rpc_submit_result=None)
        self.assertEqual(r["network_acceptance"], "NOT_SUBMITTED")
        r = full_broadcast_report(mode="SOLO", payout_address=PAYOUT,
                                  block_bytes=GENESIS_HEADER + b"\x01" + b"\x00" * 10,
                                  rpc_submit_result={"result": None}, submitted=True)
        self.assertEqual(r["network_acceptance"],
                         "SUBMISSION_RESPONSE_RECEIVED_NOT_CHAIN_CONFIRMED")

    def test_wrong_header_length_rejected(self):
        with self.assertRaises(ValueError):
            full_header_record(b"\x00" * 79)


if __name__ == "__main__":
    unittest.main()
