#!/usr/bin/env python3
"""
ASHLYNN NSIS / M-311 — Bitcoin GBT Boolean-state bridge.

Consumes a COMPLETE Bitcoin getblocktemplate result. It verifies each raw
transaction against the supplied txid/wtxid, checks dependency ordering,
preserves all source bytes, and exposes the actual template as packed Boolean
fields without allocating millions of Python bool objects.

This is an input/consensus-data bridge, NOT a claim that the present M-311
controller predicts SHA-256d preimages or has found a valid block. It does not
enumerate nonces, alter transactions, invent a Merkle root, or submit a block.

Python 3.10+, standard library only.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import struct
from dataclasses import dataclass
from typing import Iterator, Sequence


def sha256d(data: bytes) -> bytes:
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()


def compact_size(n: int) -> bytes:
    if n < 0:
        raise ValueError("negative CompactSize")
    if n < 0xFD:
        return bytes((n,))
    if n <= 0xFFFF:
        return b"\xfd" + struct.pack("<H", n)
    if n <= 0xFFFFFFFF:
        return b"\xfe" + struct.pack("<I", n)
    if n <= 0xFFFFFFFFFFFFFFFF:
        return b"\xff" + struct.pack("<Q", n)
    raise ValueError("CompactSize overflow")


class Reader:
    def __init__(self, data: bytes):
        self.data = data
        self.pos = 0

    def take(self, n: int) -> bytes:
        if n < 0 or self.pos + n > len(self.data):
            raise ValueError("truncated transaction serialization")
        out = self.data[self.pos:self.pos + n]
        self.pos += n
        return out

    def varint(self) -> tuple[int, bytes]:
        first = self.take(1)[0]
        if first < 0xFD:
            return first, bytes((first,))
        if first == 0xFD:
            raw = self.take(2)
            value = struct.unpack("<H", raw)[0]
            if value < 0xFD:
                raise ValueError("non-canonical CompactSize")
            return value, b"\xfd" + raw
        if first == 0xFE:
            raw = self.take(4)
            value = struct.unpack("<I", raw)[0]
            if value <= 0xFFFF:
                raise ValueError("non-canonical CompactSize")
            return value, b"\xfe" + raw
        raw = self.take(8)
        value = struct.unpack("<Q", raw)[0]
        if value <= 0xFFFFFFFF:
            raise ValueError("non-canonical CompactSize")
        return value, b"\xff" + raw


@dataclass(frozen=True)
class ParsedTransaction:
    raw: bytes
    stripped: bytes
    txid: str
    wtxid: str
    has_witness: bool
    input_count: int
    output_count: int


def parse_transaction(raw: bytes) -> ParsedTransaction:
    """Parse a complete legacy or SegWit transaction and recompute both IDs."""
    if len(raw) < 10:
        raise ValueError("transaction is too short")

    r = Reader(raw)
    version = r.take(4)

    has_witness = False
    if r.pos + 2 <= len(raw) and raw[r.pos] == 0:
        flag = raw[r.pos + 1]
        if flag != 0:
            if flag != 1:
                raise ValueError("unsupported SegWit transaction flag")
            r.take(2)
            has_witness = True

    vin_start = r.pos
    input_count, _ = r.varint()
    if input_count == 0:
        raise ValueError("transaction has no inputs")

    for _ in range(input_count):
        r.take(36)  # outpoint
        script_len, _ = r.varint()
        r.take(script_len)
        r.take(4)   # sequence

    output_count, _ = r.varint()
    if output_count == 0:
        raise ValueError("transaction has no outputs")

    for _ in range(output_count):
        r.take(8)   # value
        script_len, _ = r.varint()
        r.take(script_len)

    outputs_end = r.pos

    if has_witness:
        for _ in range(input_count):
            item_count, _ = r.varint()
            for _ in range(item_count):
                item_len, _ = r.varint()
                r.take(item_len)

    locktime = r.take(4)
    if r.pos != len(raw):
        raise ValueError("trailing bytes after transaction locktime")

    stripped = version + raw[vin_start:outputs_end] + locktime
    txid = sha256d(stripped)[::-1].hex()
    wtxid = sha256d(raw)[::-1].hex() if has_witness else txid

    return ParsedTransaction(
        raw=raw,
        stripped=stripped,
        txid=txid,
        wtxid=wtxid,
        has_witness=has_witness,
        input_count=input_count,
        output_count=output_count,
    )


@dataclass(frozen=True)
class TemplateTransaction:
    index: int
    parsed: ParsedTransaction
    depends: tuple[int, ...]
    fee: int | None
    weight: int | None
    sigops: int | None


@dataclass(frozen=True)
class PackedBooleanField:
    """MSB-first Boolean sequence stored compactly as bytes."""
    name: str
    data: bytes

    @property
    def bit_length(self) -> int:
        return len(self.data) * 8

    def bit(self, index: int) -> bool:
        if index < 0 or index >= self.bit_length:
            raise IndexError(index)
        return bool((self.data[index // 8] >> (7 - index % 8)) & 1)

    def iter_bits(self) -> Iterator[bool]:
        for byte in self.data:
            for shift in range(7, -1, -1):
                yield bool((byte >> shift) & 1)


@dataclass(frozen=True)
class M311TemplateState:
    height: int
    version: int
    previous_hash_display: str
    bits_display: str
    curtime: int
    mintime: int
    maxtime: int | None
    coinbase_value: int
    witness_commitment: str | None
    transactions: tuple[TemplateTransaction, ...]
    fields: tuple[PackedBooleanField, ...]

    @property
    def total_boolean_coordinates(self) -> int:
        return sum(field.bit_length for field in self.fields)

    def iter_boolean_state(self) -> Iterator[tuple[str, bool]]:
        for field in self.fields:
            for bit in field.iter_bits():
                yield field.name, bit


def _hex32(value: str, label: str) -> bytes:
    if not isinstance(value, str) or len(value) != 64:
        raise ValueError(f"{label} must be 32-byte hex")
    try:
        raw = bytes.fromhex(value)
    except ValueError as exc:
        raise ValueError(f"{label} is not valid hex") from exc
    if len(raw) != 32:
        raise ValueError(f"{label} must be 32 bytes")
    return raw


def _uint32_le(value: int, label: str) -> bytes:
    if not isinstance(value, int) or not 0 <= value <= 0xFFFFFFFF:
        raise ValueError(f"{label} must fit UInt32")
    return struct.pack("<I", value)


def _u64_le(value: int, label: str) -> bytes:
    if not isinstance(value, int) or not 0 <= value <= 0xFFFFFFFFFFFFFFFF:
        raise ValueError(f"{label} must fit UInt64")
    return struct.pack("<Q", value)


def _dependency_bytes(dependencies: Sequence[int]) -> bytes:
    return compact_size(len(dependencies)) + b"".join(
        compact_size(x) for x in dependencies
    )


def ingest_template(template: dict) -> M311TemplateState:
    """Validate and encode one complete getblocktemplate response."""
    required = (
        "height", "version", "previousblockhash", "bits",
        "curtime", "mintime", "coinbasevalue", "transactions",
    )
    missing = [key for key in required if key not in template]
    if missing:
        raise ValueError("GBT missing fields: " + ", ".join(missing))

    height = int(template["height"])
    version = int(template["version"])
    curtime = int(template["curtime"])
    mintime = int(template["mintime"])
    maxtime = template.get("maxtime")
    maxtime = int(maxtime) if maxtime is not None else None
    coinbase_value = int(template["coinbasevalue"])

    if height < 0 or coinbase_value < 0:
        raise ValueError("negative height or coinbase value")
    if mintime > curtime:
        raise ValueError("GBT curtime is below mintime")
    if maxtime is not None and (maxtime < mintime or curtime > maxtime):
        raise ValueError("GBT time bounds are inconsistent")

    previous_display = str(template["previousblockhash"]).lower()
    previous_wire = _hex32(previous_display, "previousblockhash")[::-1]

    bits_display = str(template["bits"]).lower()
    if len(bits_display) != 8:
        raise ValueError("nBits must be exactly four bytes of hex")
    try:
        bits_wire = bytes.fromhex(bits_display)[::-1]
    except ValueError as exc:
        raise ValueError("nBits is not valid hex") from exc

    raw_transactions = template["transactions"]
    if not isinstance(raw_transactions, list):
        raise ValueError("GBT transactions must be an array")

    parsed_items: list[TemplateTransaction] = []
    txid_wire: list[bytes] = []
    wtxid_wire: list[bytes] = []

    for zero_index, item in enumerate(raw_transactions):
        if not isinstance(item, dict) or "data" not in item:
            raise ValueError(f"transaction {zero_index + 1} has no data field")
        try:
            raw = bytes.fromhex(item["data"])
        except (TypeError, ValueError) as exc:
            raise ValueError(f"transaction {zero_index + 1} data is invalid hex") from exc

        parsed = parse_transaction(raw)

        expected_txid = item.get("txid")
        if expected_txid is not None and parsed.txid != str(expected_txid).lower():
            raise ValueError(
                f"transaction {zero_index + 1} txid mismatch: "
                f"template={expected_txid}, computed={parsed.txid}"
            )

        expected_wtxid = item.get("hash")
        if expected_wtxid is not None and parsed.wtxid != str(expected_wtxid).lower():
            raise ValueError(
                f"transaction {zero_index + 1} wtxid mismatch: "
                f"template={expected_wtxid}, computed={parsed.wtxid}"
            )

        dependencies = tuple(int(x) for x in item.get("depends", []))
        if len(set(dependencies)) != len(dependencies):
            raise ValueError(f"transaction {zero_index + 1} repeats a dependency")
        for dependency in dependencies:
            # GBT dependency indexes are one-based positions in this full
            # transactions array, and dependencies must precede this entry.
            if dependency < 1 or dependency > zero_index:
                raise ValueError(
                    f"transaction {zero_index + 1} has invalid dependency "
                    f"index {dependency}; full GBT array is required"
                )

        fee = int(item["fee"]) if "fee" in item else None
        weight = int(item["weight"]) if "weight" in item else None
        sigops = int(item["sigops"]) if "sigops" in item else None
        if fee is not None and fee < 0:
            raise ValueError(f"transaction {zero_index + 1} has negative fee")
        if weight is not None and weight < 0:
            raise ValueError(f"transaction {zero_index + 1} has negative weight")
        if sigops is not None and sigops < 0:
            raise ValueError(f"transaction {zero_index + 1} has negative sigops")

        parsed_items.append(TemplateTransaction(
            index=zero_index + 1,
            parsed=parsed,
            depends=dependencies,
            fee=fee,
            weight=weight,
            sigops=sigops,
        ))
        txid_wire.append(bytes.fromhex(parsed.txid)[::-1])
        wtxid_wire.append(bytes.fromhex(parsed.wtxid)[::-1])

    witness_commitment = template.get("default_witness_commitment")
    if witness_commitment is not None:
        try:
            commitment_bytes = bytes.fromhex(str(witness_commitment))
        except ValueError as exc:
            raise ValueError("default_witness_commitment is invalid hex") from exc
        if len(commitment_bytes) < 38 or not commitment_bytes.startswith(bytes.fromhex("6a24aa21a9ed")):
            raise ValueError("default_witness_commitment has invalid script prefix/length")
        witness_commitment = str(witness_commitment).lower()

    # Each field boundary remains explicit. Large transaction payloads remain
    # packed; the Boolean sequence is streamed on demand.
    metadata_bytes = json.dumps(
        {key: value for key, value in template.items() if key != "transactions"},
        sort_keys=True,
        separators=(",", ":"),
        ensure_ascii=False,
    ).encode("utf-8")

    fields: list[PackedBooleanField] = [
        PackedBooleanField("template_metadata_json", metadata_bytes),
        PackedBooleanField("version_le", _uint32_le(version, "version")),
        PackedBooleanField("previous_block_hash_wire", previous_wire),
        PackedBooleanField("nBits_le", bits_wire),
        PackedBooleanField("curtime_le", _uint32_le(curtime, "curtime")),
        PackedBooleanField("mintime_le", _uint32_le(mintime, "mintime")),
        PackedBooleanField("maxtime_le", _uint32_le(maxtime if maxtime is not None else 0xFFFFFFFF, "maxtime")),
        PackedBooleanField("height_le", _u64_le(height, "height")),
        PackedBooleanField("coinbase_value_le", _u64_le(coinbase_value, "coinbasevalue")),
        PackedBooleanField("transaction_count", compact_size(len(parsed_items))),
    ]

    for tx in parsed_items:
        prefix = f"tx[{tx.index}]"
        fields.extend((
            PackedBooleanField(prefix + ".raw", tx.parsed.raw),
            PackedBooleanField(prefix + ".txid_wire", bytes.fromhex(tx.parsed.txid)[::-1]),
            PackedBooleanField(prefix + ".wtxid_wire", bytes.fromhex(tx.parsed.wtxid)[::-1]),
            PackedBooleanField(prefix + ".depends", _dependency_bytes(tx.depends)),
        ))
        if tx.fee is not None:
            fields.append(PackedBooleanField(prefix + ".fee_sats", _u64_le(tx.fee, prefix + ".fee")))
        if tx.weight is not None:
            fields.append(PackedBooleanField(prefix + ".weight", _u64_le(tx.weight, prefix + ".weight")))
        if tx.sigops is not None:
            fields.append(PackedBooleanField(prefix + ".sigops", _u64_le(tx.sigops, prefix + ".sigops")))

    if witness_commitment is not None:
        fields.append(PackedBooleanField(
            "default_witness_commitment",
            bytes.fromhex(witness_commitment),
        ))

    return M311TemplateState(
        height=height,
        version=version,
        previous_hash_display=previous_display,
        bits_display=bits_display,
        curtime=curtime,
        mintime=mintime,
        maxtime=maxtime,
        coinbase_value=coinbase_value,
        witness_commitment=witness_commitment,
        transactions=tuple(parsed_items),
        fields=tuple(fields),
    )


def merkle_root_from_txids(txids_display: Sequence[str]) -> bytes:
    """Return the 32-byte internal-order Merkle root; coinbase is not included."""
    if not txids_display:
        return b"\x00" * 32
    layer = [ _hex32(txid, "txid")[::-1] for txid in txids_display ]
    while len(layer) > 1:
        if len(layer) & 1:
            layer.append(layer[-1])
        layer = [
            sha256d(layer[i] + layer[i + 1])
            for i in range(0, len(layer), 2)
        ]
    return layer[0]


def self_test() -> None:
    # A minimal legacy transaction.
    legacy = (
        struct.pack("<I", 2) + b"\x01" +
        b"\x11" * 32 + struct.pack("<I", 0) +
        b"\x01\x51" + struct.pack("<I", 0xFFFFFFFF) +
        b"\x01" + struct.pack("<Q", 1000) + b"\x01\x51" +
        struct.pack("<I", 0)
    )
    p_legacy = parse_transaction(legacy)
    assert not p_legacy.has_witness
    assert p_legacy.txid == p_legacy.wtxid

    # A SegWit transaction with one 32-byte witness item.
    segwit = (
        struct.pack("<I", 2) + b"\x00\x01" + b"\x01" +
        b"\x22" * 32 + struct.pack("<I", 1) +
        b"\x00" + struct.pack("<I", 0xFFFFFFFD) +
        b"\x01" + struct.pack("<Q", 2000) + b"\x01\x51" +
        b"\x01\x20" + b"\x00" * 32 +
        struct.pack("<I", 0)
    )
    p_segwit = parse_transaction(segwit)
    assert p_segwit.has_witness
    assert p_segwit.txid != p_segwit.wtxid
    assert parse_transaction(p_segwit.raw) == p_segwit

    # First complete transaction supplied in the user's GBT excerpt.
    supplied_raw = bytes.fromhex("02000000000101a324f6e816f905756e4c5948f0311486466ecdcb1a7b607cd5b355acdd1ae8000100000000fdffffff020000000000000000076a5d0414011400c81e000000000000160014e7814287fccb5873308d520c81c1fb3b2890478c0246304302205a0a456ab2b1caf8ed4b83c8ef0c583fde70a82ed27ec336d697b360004577b0021f66dcf91d91e3aa420b1da23203529aace416923ad3ae53906cbda4c40756b3012102021a1c748a81bb964158cb9b76cf2857ca447613afb0825316e0b7ff6ec4cda500000000")
    supplied = parse_transaction(supplied_raw)
    assert supplied.txid == "3c4bf37537f84f8c789121db80c15c74f49470c7b30299c75a5d0f5d86e56b0a"
    assert supplied.wtxid == "59d796aeff7df51f426ee0922e4e011ec7cd86a5d7aea8ee43c03b09030d0890"

    template = {
        "height": 900000,
        "version": 0x20000000,
        "previousblockhash": "00" * 32,
        "bits": "207fffff",
        "curtime": 1700000000,
        "mintime": 1699999900,
        "maxtime": 1700000100,
        "coinbasevalue": 5000000000,
        "transactions": [
            {
                "data": legacy.hex(),
                "txid": p_legacy.txid,
                "hash": p_legacy.wtxid,
                "depends": [],
                "fee": 100,
                "weight": 400,
            },
            {
                "data": segwit.hex(),
                "txid": p_segwit.txid,
                "hash": p_segwit.wtxid,
                "depends": [1],
                "fee": 200,
                "weight": 500,
            },
        ],
    }

    state = ingest_template(template)
    assert len(state.transactions) == 2
    assert state.transactions[1].depends == (1,)
    assert state.total_boolean_coordinates > 0
    assert sum(1 for _ in state.iter_boolean_state()) == state.total_boolean_coordinates
    assert len(merkle_root_from_txids([p_legacy.txid, p_segwit.txid])) == 32

    # Corrupted transaction metadata must be rejected, not silently trusted.
    corrupt = dict(template)
    corrupt["transactions"] = [dict(template["transactions"][0], txid="00" * 32)]
    try:
        ingest_template(corrupt)
    except ValueError as exc:
        assert "txid mismatch" in str(exc)
    else:
        raise AssertionError("corrupt txid was accepted")

    print(
        "PASS: legacy tx parse; SegWit tx parse; txid/wtxid recomputation; "
        "full-array dependency order; packed Boolean state; Merkle-root input; "
        "corrupt metadata rejection"
    )


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Validate and encode a complete Bitcoin GBT JSON file as M-311 Boolean state"
    )
    parser.add_argument("template_json", nargs="?", help="file containing the complete getblocktemplate result")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()

    if args.self_test:
        self_test()
        if not args.template_json:
            return

    if not args.template_json:
        parser.error("provide a complete GBT JSON file or --self-test")

    with open(args.template_json, "r", encoding="utf-8") as handle:
        obj = json.load(handle)

    # Accept either the raw result object or a JSON-RPC {result: ...} wrapper.
    template = obj.get("result", obj)
    state = ingest_template(template)

    print("M-311 GBT INPUT VALIDATED")
    print("Height:", state.height)
    print("Transactions:", len(state.transactions))
    print("Boolean coordinates:", state.total_boolean_coordinates)
    print("Packed fields:", len(state.fields))
    print("Witness commitment supplied:", state.witness_commitment is not None)
    print("No nonce search or block submission was performed.")


if __name__ == "__main__":
    main()
