"""Independent Bitcoin transaction/template guards for SPIDER FOUNDRY.

Standard-library-only parsing. Computes txid/wtxid from raw transaction bytes,
rejects non-canonical CompactSize encodings and trailing bytes, validates GBT
dependency ordering, and detects mutated transaction Merkle trees.
"""
import hashlib


def dsha(data):
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()


def _compact_size(data, offset):
    if offset >= len(data):
        raise ValueError("truncated CompactSize")
    first = data[offset]
    offset += 1
    if first < 0xfd:
        return first, offset
    if first == 0xfd:
        end = offset + 2
        if end > len(data):
            raise ValueError("truncated CompactSize uint16")
        value = int.from_bytes(data[offset:end], "little")
        if value < 0xfd:
            raise ValueError("non-canonical CompactSize uint16")
        return value, end
    if first == 0xfe:
        end = offset + 4
        if end > len(data):
            raise ValueError("truncated CompactSize uint32")
        value = int.from_bytes(data[offset:end], "little")
        if value <= 0xffff:
            raise ValueError("non-canonical CompactSize uint32")
        return value, end
    end = offset + 8
    if end > len(data):
        raise ValueError("truncated CompactSize uint64")
    value = int.from_bytes(data[offset:end], "little")
    if value <= 0xffffffff:
        raise ValueError("non-canonical CompactSize uint64")
    return value, end


def _take(data, offset, size, label):
    end = offset + size
    if size < 0 or end > len(data):
        raise ValueError("truncated transaction " + label)
    return end


def parse_transaction(raw_or_hex):
    """Parse legacy or SegWit serialization and return independently computed IDs."""
    if isinstance(raw_or_hex, str):
        try:
            raw = bytes.fromhex(raw_or_hex)
        except ValueError as exc:
            raise ValueError("transaction data is not valid hexadecimal") from exc
    else:
        raw = bytes(raw_or_hex)
    if len(raw) < 10:
        raise ValueError("transaction is too short")
    pos = 4  # version
    if raw[pos:pos + 1] == b"\x00":
        if pos + 1 >= len(raw) or raw[pos + 1] == 0:
            raise ValueError("invalid witness marker/flag")
        if raw[pos + 1] != 1:
            raise ValueError("unsupported witness flag")
        has_witness = True
        pos += 2
    else:
        has_witness = False

    base_start = pos
    vin_count, pos = _compact_size(raw, pos)
    if vin_count == 0:
        raise ValueError("transaction has no inputs")
    for _ in range(vin_count):
        pos = _take(raw, pos, 36, "input outpoint")
        script_len, pos = _compact_size(raw, pos)
        pos = _take(raw, pos, script_len, "input script")
        pos = _take(raw, pos, 4, "input sequence")

    vout_count, pos = _compact_size(raw, pos)
    if vout_count == 0:
        raise ValueError("transaction has no outputs")
    for _ in range(vout_count):
        pos = _take(raw, pos, 8, "output value")
        script_len, pos = _compact_size(raw, pos)
        pos = _take(raw, pos, script_len, "output script")
    base_end = pos

    witness_nonempty = False
    if has_witness:
        for _ in range(vin_count):
            item_count, pos = _compact_size(raw, pos)
            if item_count:
                witness_nonempty = True
            for _ in range(item_count):
                item_len, pos = _compact_size(raw, pos)
                pos = _take(raw, pos, item_len, "witness item")
        if not witness_nonempty:
            raise ValueError("superfluous witness serialization with no witness stack")

    locktime_start = pos
    pos = _take(raw, pos, 4, "locktime")
    if pos != len(raw):
        raise ValueError("trailing bytes after transaction locktime")

    if has_witness:
        stripped = raw[:4] + raw[base_start:base_end] + raw[locktime_start:pos]
    else:
        stripped = raw
    txid = dsha(stripped)[::-1].hex()
    wtxid = dsha(raw)[::-1].hex() if has_witness else txid
    # A coinbase has exactly one input whose outpoint is null and index is UINT32_MAX.
    input_start = base_start
    _, input_start = _compact_size(raw, input_start)
    coinbase = (
        vin_count == 1
        and raw[input_start:input_start + 32] == b"\x00" * 32
        and raw[input_start + 32:input_start + 36] == b"\xff" * 4
    )
    return {
        "txid": txid,
        "wtxid": wtxid,
        "has_witness": has_witness,
        "is_coinbase": coinbase,
        "raw_size": len(raw),
        "stripped_size": len(stripped),
    }


def validate_gbt_transactions(transactions):
    """Verify every GBT raw transaction against its declared txid/wtxid."""
    if not isinstance(transactions, list):
        raise ValueError("GBT transactions must be a list")
    validated = []
    seen = set()
    for index, entry in enumerate(transactions):
        if not isinstance(entry, dict) or not isinstance(entry.get("data"), str):
            raise ValueError("GBT transaction entry lacks raw hexadecimal data")
        parsed = parse_transaction(entry["data"])
        if parsed["is_coinbase"]:
            raise ValueError("GBT transactions list must not contain a coinbase")
        declared_txid = entry.get("txid")
        declared_wtxid = entry.get("hash", declared_txid)
        if not isinstance(declared_txid, str) or parsed["txid"] != declared_txid.lower():
            raise ValueError("GBT txid does not match independently hashed transaction bytes at index " + str(index))
        if not isinstance(declared_wtxid, str) or parsed["wtxid"] != declared_wtxid.lower():
            raise ValueError("GBT wtxid/hash does not match independently hashed transaction bytes at index " + str(index))
        if parsed["txid"] in seen:
            raise ValueError("GBT contains a duplicate transaction id")
        seen.add(parsed["txid"])
        depends = entry.get("depends", [])
        if not isinstance(depends, list):
            raise ValueError("GBT transaction depends field must be a list")
        for parent_index in depends:
            if type(parent_index) is not int or parent_index < 1 or parent_index > index:
                raise ValueError("GBT transaction dependency is not an earlier 1-based template index")
        validated.append(parsed)
    return validated


def merkle_root_checked(leaves):
    """Return (wire-order root, mutated); odd-leaf duplication is not mutation."""
    layer = [bytes(x) for x in leaves]
    if not layer:
        return b"\x00" * 32, False
    if any(len(x) != 32 for x in layer):
        raise ValueError("Merkle leaves must be 32-byte hashes")
    mutated = False
    while len(layer) > 1:
        for i in range(0, len(layer) - 1, 2):
            if layer[i] == layer[i + 1]:
                mutated = True
        if len(layer) & 1:
            layer.append(layer[-1])
        layer = [dsha(layer[i] + layer[i + 1]) for i in range(0, len(layer), 2)]
    return layer[0], mutated


def block_resource_usage(transaction_infos, header_size=80):
    """Compute exact serialized size and BIP141 block weight from parsed tx sizes."""
    if header_size != 80:
        raise ValueError("Bitcoin block header must be exactly 80 bytes")
    count = len(transaction_infos)
    if count < 1:
        raise ValueError("block must contain a coinbase transaction")
    if count < 0xfd:
        count_size = 1
    elif count <= 0xffff:
        count_size = 3
    elif count <= 0xffffffff:
        count_size = 5
    else:
        count_size = 9
    stripped = header_size + count_size
    total = header_size + count_size
    for info in transaction_infos:
        raw_size = info.get("raw_size")
        stripped_size = info.get("stripped_size")
        if type(raw_size) is not int or type(stripped_size) is not int:
            raise ValueError("parsed transaction sizes must be integers")
        if raw_size < stripped_size or stripped_size < 10:
            raise ValueError("invalid parsed transaction sizes")
        total += raw_size
        stripped += stripped_size
    return {"stripped_size": stripped, "total_size": total, "weight": 3 * stripped + total}
