"""Canonical M-311 Boolean state encoding.

311 bits, little-endian coordinates (coordinate 0 is the least-significant bit),
with the admissible integer domain 0 <= value < 2**311 - 45.
"""
from __future__ import annotations

M311_BITS = 311
M311_P_STAR = (1 << M311_BITS) - 45
M311_MASK = (1 << M311_BITS) - 1


def _strict_int(value: object, name: str) -> int:
    if type(value) is not int:
        raise TypeError(f"{name} must be an int (bool is not accepted)")
    return value


def m311_encode(value: int) -> tuple[bool, ...]:
    value = _strict_int(value, "value")
    if not 0 <= value < M311_P_STAR:
        raise ValueError(f"value must satisfy 0 <= value < {M311_P_STAR}")
    return tuple(bool((value >> i) & 1) for i in range(M311_BITS))


def m311_decode(bits: tuple[bool, ...] | list[bool]) -> int:
    if not isinstance(bits, (tuple, list)):
        raise TypeError("bits must be a tuple or list")
    if len(bits) != M311_BITS:
        raise ValueError(f"bits must contain exactly {M311_BITS} coordinates")
    if any(type(bit) is not bool for bit in bits):
        raise TypeError("every coordinate must be a strict bool")
    value = sum((1 << i) for i, bit in enumerate(bits) if bit)
    if value >= M311_P_STAR:
        raise ValueError("decoded bit vector is outside the admissible M-311 domain")
    return value


def pack_nonce_salt(nonce: int, salt: int) -> int:
    nonce = _strict_int(nonce, "nonce")
    salt = _strict_int(salt, "salt")
    if not 0 <= nonce < (1 << 32):
        raise ValueError("nonce must be uint32")
    if not 0 <= salt < (1 << 32):
        raise ValueError("salt must be uint32")
    packed = nonce | (salt << 32)
    if packed >= M311_P_STAR:
        raise AssertionError("uint32 nonce/salt packing exceeded M-311 capacity")
    return packed


def recover_nonce_salt(packed: int) -> tuple[int, int]:
    packed = _strict_int(packed, "packed")
    if not 0 <= packed < M311_P_STAR:
        raise ValueError("packed value outside admissible M-311 domain")
    if packed >> 64:
        raise ValueError("packed value has nonzero bits above nonce/salt fields")
    return packed & 0xFFFFFFFF, (packed >> 32) & 0xFFFFFFFF


def to_bytes_le(value: int) -> bytes:
    """Canonical fixed-width 39-byte little-endian interchange representation."""
    m311_encode(value)  # strict domain validation
    return value.to_bytes(39, "little")


def from_bytes_le(raw: bytes) -> int:
    if not isinstance(raw, bytes):
        raise TypeError("raw must be bytes")
    if len(raw) != 39:
        raise ValueError("canonical M-311 byte representation must be exactly 39 bytes")
    value = int.from_bytes(raw, "little")
    if value >= M311_P_STAR:
        raise ValueError("byte representation outside admissible M-311 domain")
    return value
