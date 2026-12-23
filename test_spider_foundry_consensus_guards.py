import unittest

from M311_Bitcoin_Consensus_Guards import (
    parse_transaction, validate_gbt_transactions, merkle_root_checked, dsha,
)


def compact(n):
    if n < 0xfd:
        return bytes([n])
    if n <= 0xffff:
        return b"\xfd" + n.to_bytes(2, "little")
    raise ValueError("test helper only supports small CompactSize values")


def sample_tx(witness=False):
    version = (2).to_bytes(4, "little")
    vin = (
        b"\x01" + b"\x11" * 32 + (0).to_bytes(4, "little") +
        b"\x00" + b"\xff" * 4
    )
    vout = b"\x01" + (1000).to_bytes(8, "little") + b"\x01\x51"
    if witness:
        return version + b"\x00\x01" + vin + vout + b"\x01\x01\x01" + b"\x00" * 4
    return version + vin + vout + b"\x00" * 4


class ConsensusGuardTests(unittest.TestCase):
    def test_legacy_txid_equals_wtxid(self):
        parsed = parse_transaction(sample_tx().hex())
        self.assertEqual(parsed["txid"], parsed["wtxid"])
        self.assertFalse(parsed["has_witness"])
        self.assertFalse(parsed["is_coinbase"])

    def test_witness_txid_differs_from_wtxid(self):
        parsed = parse_transaction(sample_tx(True))
        self.assertTrue(parsed["has_witness"])
        self.assertNotEqual(parsed["txid"], parsed["wtxid"])

    def test_gbt_metadata_must_match_raw_transaction(self):
        raw = sample_tx(True)
        parsed = parse_transaction(raw)
        entry = {"data": raw.hex(), "txid": parsed["txid"], "hash": parsed["wtxid"], "depends": []}
        self.assertEqual(validate_gbt_transactions([entry])[0]["txid"], parsed["txid"])
        entry["txid"] = "00" * 32
        with self.assertRaisesRegex(ValueError, "txid"):
            validate_gbt_transactions([entry])

    def test_noncanonical_compact_size_is_rejected(self):
        raw = (2).to_bytes(4, "little") + b"\xfd\x01\x00" + b"\x00" * 4
        with self.assertRaisesRegex(ValueError, "non-canonical"):
            parse_transaction(raw)

    def test_trailing_bytes_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "trailing"):
            parse_transaction(sample_tx() + b"\x00")

    def test_coinbase_in_gbt_transaction_list_is_rejected(self):
        raw = (
            (2).to_bytes(4, "little") + b"\x01" + b"\x00" * 32 +
            b"\xff" * 4 + b"\x01\x01" + b"\xff" * 4 +
            b"\x01" + (1).to_bytes(8, "little") + b"\x01\x51" + b"\x00" * 4
        )
        parsed = parse_transaction(raw)
        self.assertTrue(parsed["is_coinbase"])
        entry = {"data": raw.hex(), "txid": parsed["txid"], "hash": parsed["wtxid"]}
        with self.assertRaisesRegex(ValueError, "coinbase"):
            validate_gbt_transactions([entry])

    def test_dependency_must_point_to_earlier_template_entry(self):
        raw = sample_tx()
        parsed = parse_transaction(raw)
        entry = {"data": raw.hex(), "txid": parsed["txid"], "depends": [1]}
        with self.assertRaisesRegex(ValueError, "dependency"):
            validate_gbt_transactions([entry])


    def test_block_weight_includes_header_count_and_witness_discount(self):
        from M311_Bitcoin_Consensus_Guards import block_resource_usage
        legacy = parse_transaction(sample_tx())
        witness = parse_transaction(sample_tx(True))
        usage = block_resource_usage([legacy, witness])
        self.assertEqual(usage["total_size"], 80 + 1 + legacy["raw_size"] + witness["raw_size"])
        self.assertEqual(usage["stripped_size"], 80 + 1 + legacy["stripped_size"] + witness["stripped_size"])
        self.assertEqual(usage["weight"], 3 * usage["stripped_size"] + usage["total_size"])

    def test_superfluous_witness_record_is_rejected(self):
        raw = (2).to_bytes(4, "little") + b"\x00\x01" + sample_tx()[4:-4] + b"\x00" + b"\x00" * 4
        with self.assertRaisesRegex(ValueError, "superfluous witness"):
            parse_transaction(raw)

    def test_merkle_mutation_is_detected(self):
        leaf = dsha(b"one")
        _, mutated = merkle_root_checked([leaf, leaf])
        self.assertTrue(mutated)
        _, odd_duplicate_is_not_mutation = merkle_root_checked([leaf, dsha(b"two"), dsha(b"three")])
        self.assertFalse(odd_duplicate_is_not_mutation)


if __name__ == "__main__":
    unittest.main()
