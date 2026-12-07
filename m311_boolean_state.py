"""Canonical Python implementation of the Ashlynn NSIS / M-311 encoding.

The integer domain is [0, 2**311 - 45). Bit/byte order is little-endian.
This module is an encoding layer only; it does not implement search, population
transitions, Bitcoin consensus, or mining.
"""
from __future__ import annotations

from typing import Any

M311_BITS = 311
M311_P_STAR = (1 << M311_BITS) - 45
M311_MASK = (1 << M311_BITS) - 1
M311_BYTE_WIDTH = (M311_BITS + 7) // 8  # 39 bytes; only 7 high bits are used
BooleanState = tuple[bool, ...]


def _require_integer(value: int, name: str) -> None:
    if type(value) is not int:
        raise TypeError(f"{name} must be an integer (bool is not accepted)")


def _require_uint32(value: int, name: str) -> None:
    _require_integer(value, name)
    if not 0 <= value <= 0xFFFFFFFF:
        raise ValueError(f"{name} must be uint32")


def m311_encode(value: int) -> BooleanState:
    """Encode an admissible integer as 311 little-endian Boolean coordinates."""
    _require_integer(value, "M-311 state")
    if not 0 <= value < M311_P_STAR:
        raise ValueError("State outside M-311 admissible range")
    return tuple(bool((value >> i) & 1) for i in range(M311_BITS))


def m311_decode(state: tuple[bool, ...] | list[bool]) -> int:
    """Decode exactly 311 strict Boolean coordinates and enforce P* admissibility."""
    if not isinstance(state, (tuple, list)):
        raise TypeError("State must be a tuple or list")
    if len(state) != M311_BITS:
        raise ValueError("State must contain exactly 311 bits")
    if any(type(bit) is not bool for bit in state):
        raise TypeError("Every coordinate must be Boolean")
    value = sum(1 << i for i, bit in enumerate(state) if bit)
    if value >= M311_P_STAR:
        raise ValueError("Boolean state violates P* admissibility")
    return value


def m311_state_from_nonce(nonce: int, salt: int) -> BooleanState:
    """Injectively pack uint32 nonce in bits 0..31 and salt in bits 32..63."""
    _require_uint32(nonce, "Nonce")
    _require_uint32(salt, "Salt")
    return m311_encode(nonce | (salt << 32))


def m311_recover_nonce_salt(state: tuple[bool, ...] | list[bool]) -> tuple[int, int]:
    value = m311_decode(state)
    if value >> 64:
        raise ValueError("State contains coordinates outside nonce/salt region")
    return value & 0xFFFFFFFF, (value >> 32) & 0xFFFFFFFF


def m311_to_bytes(state: tuple[bool, ...] | list[bool]) -> bytes:
    """Canonical 39-byte little-endian interchange representation."""
    return m311_decode(state).to_bytes(M311_BYTE_WIDTH, "little", signed=False)


def m311_from_bytes(raw: bytes | bytearray) -> BooleanState:
    """Decode canonical 39-byte little-endian representation."""
    if not isinstance(raw, (bytes, bytearray)):
        raise TypeError("Encoded state must be bytes or bytearray")
    if len(raw) != M311_BYTE_WIDTH:
        raise ValueError("Encoded state must be exactly 39 bytes")
    return m311_encode(int.from_bytes(raw, "little", signed=False))


def m311_validate(state: Any) -> bool:
    try:
        m311_decode(state)
        return True
    except (TypeError, ValueError):
        return False


def m311_framework_info() -> dict[str, Any]:
    return {
        "framework": "ASHLYNN NSIS",
        "module": "M311_BOOLEAN_STATE_ENCODING",
        "version": "1.0",
        "bits": M311_BITS,
        "modulus": M311_P_STAR,
        "minimum": 0,
        "maximum": M311_P_STAR - 1,
        "excluded_upper_values": 45,
        "endianness": "little",
        "coordinate_type": "Boolean",
        "nonce_width": 32,
        "salt_width": 32,
        "remaining_coordinates": 247,
        "byte_width": M311_BYTE_WIDTH,
        "status": "ENCODING_LAYER_ONLY",
    }
