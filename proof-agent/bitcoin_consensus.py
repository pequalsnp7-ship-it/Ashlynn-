"""Exact Bitcoin 80-byte block-header serialization and proof-of-work checks.

This module is a reference implementation for consensus-boundary regression
vectors. It does not claim a Lean refinement proof or block/transaction
validation. Hash fields are stored in Bitcoin wire order (little-endian
relative to their conventional displayed hexadecimal form).
"""
from __future__ import annotations

from dataclasses import dataclass
from hashlib import sha256


HEADER_SIZE = 80
UINT32_MAX = (1 << 32) - 1
MAINNET_POW_LIMIT = 0xFFFF << (8 * (0x1D - 3))


def _uint32(value: int, field: str) -> int:
    if type(value) is not int or not 0 <= value <= UINT32_MAX:
        raise ValueError(f"{field} must be an unsigned 32-bit integer")
    return value


def double_sha256(payload: bytes) -> bytes:
    """Return SHA256(SHA256(payload)) as the raw 32 digest bytes."""
    if not isinstance(payload, bytes):
        raise TypeError("payload must be bytes")
    return sha256(sha256(payload).digest()).digest()


@dataclass(frozen=True)
class BitcoinHeader:
    version: int
    previous_block: bytes
    merkle_root: bytes
    timestamp: int
    bits: int
    nonce: int

    def __post_init__(self) -> None:
        if type(self.version) is not int or not -(1 << 31) <= self.version < (1 << 31):
            raise ValueError("version must fit signed 32-bit serialization")
        if not isinstance(self.previous_block, bytes) or len(self.previous_block) != 32:
            raise ValueError("previous_block must contain exactly 32 wire-order bytes")
        if not isinstance(self.merkle_root, bytes) or len(self.merkle_root) != 32:
            raise ValueError("merkle_root must contain exactly 32 wire-order bytes")
        _uint32(self.timestamp, "timestamp")
        _uint32(self.bits, "bits")
        _uint32(self.nonce, "nonce")

    def serialize(self) -> bytes:
        result = (
            self.version.to_bytes(4, "little", signed=True)
            + self.previous_block
            + self.merkle_root
            + self.timestamp.to_bytes(4, "little")
            + self.bits.to_bytes(4, "little")
            + self.nonce.to_bytes(4, "little")
        )
        if len(result) != HEADER_SIZE:
            raise AssertionError("internal header serialization is not 80 bytes")
        return result

    @classmethod
    def parse(cls, raw: bytes) -> "BitcoinHeader":
        if not isinstance(raw, bytes) or len(raw) != HEADER_SIZE:
            raise ValueError("Bitcoin block header must be exactly 80 bytes")
        return cls(
            version=int.from_bytes(raw[0:4], "little", signed=True),
            previous_block=raw[4:36],
            merkle_root=raw[36:68],
            timestamp=int.from_bytes(raw[68:72], "little"),
            bits=int.from_bytes(raw[72:76], "little"),
            nonce=int.from_bytes(raw[76:80], "little"),
        )

    def hash_bytes(self) -> bytes:
        """Raw SHA-256d digest; reverse only for conventional display."""
        return double_sha256(self.serialize())

    def hash_hex(self) -> str:
        return self.hash_bytes()[::-1].hex()

    def hash_integer(self) -> int:
        """Interpret the raw digest in Bitcoin's little-endian PoW integer order."""
        return int.from_bytes(self.hash_bytes(), "little")


@dataclass(frozen=True)
class CompactTarget:
    target: int
    negative: bool
    overflow: bool


def decode_compact_target(compact: int) -> CompactTarget:
    """Decode nBits using Bitcoin Core's SetCompact mantissa/exponent rules."""
    _uint32(compact, "compact target")
    size = compact >> 24
    word = compact & 0x007FFFFF
    if size <= 3:
        target = word >> (8 * (3 - size))
    else:
        target = word << (8 * (size - 3))
    negative = word != 0 and (compact & 0x00800000) != 0
    overflow = word != 0 and (
        size > 34 or (word > 0xFF and size > 33) or (word > 0xFFFF and size > 32)
    )
    return CompactTarget(target, negative, overflow)


def valid_proof_of_work(header: BitcoinHeader, pow_limit: int = MAINNET_POW_LIMIT) -> bool:
    """Check canonical nBits range/sign/overflow and the exact SHA256d target test."""
    if type(pow_limit) is not int or not 0 < pow_limit < (1 << 256):
        raise ValueError("pow_limit must be a positive 256-bit integer")
    decoded = decode_compact_target(header.bits)
    if decoded.negative or decoded.overflow or decoded.target == 0:
        return False
    if decoded.target > pow_limit:
        return False
    return header.hash_integer() <= decoded.target
