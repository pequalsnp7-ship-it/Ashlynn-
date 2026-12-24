"""Runtime integration for the Ashlynn NSIS / M-311 Bitcoin pipeline.

The module mirrors the available formal contracts: exact Entry-11 SEB
rationals, 640-bit Boolean header encoding, indexed logical-agent capacity,
target-blind lane ownership, nonce multivector representation, measured batch
feedback, and independent SHA-256d target verification.

The 77-trillion population is an indexed logical capacity, not instantiated
processes. Only the 32-bit nonce domain is scanned for each fixed template.
"""
from concurrent.futures import ProcessPoolExecutor
from dataclasses import dataclass
from fractions import Fraction
import hashlib
import struct
import time

LOGICAL_AGENT_COUNT = 77_000_000_000_000
MAX_LANES = 1000
NONCE_SPACE = 1 << 32
P_STAR = (1 << 311) - 45
IHO_REFERENCE_RATIO = Fraction(1787, 2000)
CHANNEL_START = Fraction(72, 5)
CHANNEL_CROSSING = Fraction(2944, 5)
SEB_RELEASE_THRESHOLD = Fraction(11775, 20)
IHO_LOWER = Fraction(21, 5)
IHO_UPPER = Fraction(9, 2)
LOW_MULTIPLIER = Fraction(32, 1)
HIGH_MULTIPLIER = Fraction(67, 2)

def _q(value):
    return value if isinstance(value, Fraction) else Fraction(str(value))

@dataclass(frozen=True)
class M311ControllerState:
    frequency: Fraction = CHANNEL_START
    mode: str = "low"
    multiplier: Fraction = LOW_MULTIPLIER
    cycle: int = 0
    iho_index: Fraction = Fraction(87, 20)

    def validate(self):
        if self.frequency < CHANNEL_START:
            raise ValueError("M-311 frequency is below Channel 37 start")
        if self.mode not in ("low", "high"):
            raise ValueError("M-311 mode must be low or high")
        expected = LOW_MULTIPLIER if self.mode == "low" else HIGH_MULTIPLIER
        if self.multiplier != expected:
            raise ValueError("M-311 multiplier does not match SEB mode")
        if not IHO_LOWER <= self.iho_index <= IHO_UPPER:
            raise ValueError("IHO coordinate is outside exact [4.2, 4.5]")
        if self.cycle < 0:
            raise ValueError("M-311 cycle must be nonnegative")
        return self

def m311_seb_transition(state, next_frequency=None, next_iho=None):
    state.validate()
    frequency = state.frequency if next_frequency is None else _q(next_frequency)
    iho = state.iho_index if next_iho is None else _q(next_iho)
    if frequency < CHANNEL_START:
        raise ValueError("next M-311 frequency is below Channel 37 start")
    if not IHO_LOWER <= iho <= IHO_UPPER:
        raise ValueError("next IHO coordinate is outside exact [4.2, 4.5]")
    if state.mode == "low":
        mode = "high" if frequency >= CHANNEL_CROSSING else "low"
    else:
        mode = "low" if frequency <= SEB_RELEASE_THRESHOLD else "high"
    multiplier = HIGH_MULTIPLIER if mode == "high" else LOW_MULTIPLIER
    return M311ControllerState(frequency, mode, multiplier, state.cycle + 1, iho)

def bytes_to_boolean_bits(data):
    return tuple(bool(byte & (1 << bit)) for byte in data for bit in range(8))

def boolean_bits_to_bytes(bits):
    bits = tuple(bits)
    if len(bits) % 8:
        raise ValueError("Boolean bit-vector length must be a multiple of eight")
    out = bytearray()
    for offset in range(0, len(bits), 8):
        value = 0
        for bit in range(8):
            if bits[offset + bit]:
                value |= 1 << bit
        out.append(value)
    return bytes(out)

def encode_m311_header(header):
    if len(header) != 80:
        raise ValueError("Bitcoin header must be exactly 80 bytes")
    bits = bytes_to_boolean_bits(header)
    if boolean_bits_to_bytes(bits) != header:
        raise AssertionError("Boolean header encoding is not lossless")
    residue = int.from_bytes(header, "little") % P_STAR
    return bits, residue

def nonce_multivector(nonce):
    if not 0 <= nonce < NONCE_SPACE:
        raise ValueError("nonce must fit in 32 bits")
    return tuple(1 if (nonce >> bit) & 1 else 0 for bit in range(32))

def decode_nonce_multivector(coefficients):
    coefficients = tuple(coefficients)
    if len(coefficients) != 32 or any(x not in (0, 1) for x in coefficients):
        raise ValueError("nonce multivector must contain 32 Boolean coefficients")
    return sum(bit << index for index, bit in enumerate(coefficients))

def logical_agent_owner(logical_agent, lane_count):
    if not 0 <= logical_agent < LOGICAL_AGENT_COUNT:
        raise ValueError("logical agent is outside the indexed population")
    if not 1 <= lane_count <= MAX_LANES:
        raise ValueError("lane count must be in 1..1000")
    return logical_agent % lane_count

def feedback_batch_size(boolean_ops_per_second, sha_hashes_per_second):
    ratio = boolean_ops_per_second // max(1, sha_hashes_per_second)
    return 64 * min(1024, max(1, ratio))

def _scan_lane_group(args):
    prefix, target, base_nonce, count, lane_count, lanes, controller, epoch = args
    hits = []
    checked = 0
    target_bits = bytes_to_boolean_bits(target.to_bytes(32, "little"))
    target_value = int.from_bytes(boolean_bits_to_bytes(target_bits), "little")
    logical_base = epoch * NONCE_SPACE + base_nonce

    # Split at logical-agent wraparound. Within each segment, agent indices
    # increase without modular wrap, so each physical lane owns exactly the
    # offsets whose actual indexed agent maps to that lane.
    for lane in lanes:
        segment_start = 0
        while segment_start < count:
            first_agent = (logical_base + segment_start) % LOGICAL_AGENT_COUNT
            segment_count = min(
                count - segment_start,
                LOGICAL_AGENT_COUNT - first_agent
            )
            offset = (lane - first_agent) % lane_count
            while offset < segment_count:
                relative_offset = segment_start + offset
                nonce = base_nonce + relative_offset
                logical_agent = first_agent + offset
                header = prefix + struct.pack("<I", nonce)
                header_bits, p_star_residue = encode_m311_header(header)
                if len(header_bits) != 640:
                    raise AssertionError("640-bit Boolean header width failed")
                if not 0 <= p_star_residue < P_STAR:
                    raise AssertionError("P* residue projection is out of range")
                owner = logical_agent_owner(logical_agent, lane_count)
                if owner != lane:
                    raise AssertionError("target-blind logical lane ownership mismatch")
                mv = nonce_multivector(nonce)
                if decode_nonce_multivector(mv) != nonce:
                    raise AssertionError("nonce multivector round-trip failed")
                controller.validate()
                digest = hashlib.sha256(
                    hashlib.sha256(boolean_bits_to_bytes(header_bits)).digest()
                ).digest()
                checked += 1
                if int.from_bytes(digest, "little") <= target_value:
                    hits.append((nonce, digest[::-1].hex(), logical_agent, owner))
                offset += lane_count
            segment_start += segment_count
    return hits, checked

def scan_nonce_batch(prefix, target, base_nonce, count, lane_count=1000,
                     worker_count=4, controller=None, epoch=0):
    if len(prefix) != 76:
        raise ValueError("header prefix must be exactly 76 bytes")
    if not 0 <= target < (1 << 256):
        raise ValueError("target must fit in 256 bits")
    if not 1 <= lane_count <= MAX_LANES:
        raise ValueError("lane_count must be in 1..1000")
    if not 1 <= worker_count <= lane_count:
        raise ValueError("worker_count must be in 1..lane_count")
    if not 0 <= base_nonce < NONCE_SPACE or not 0 <= count <= NONCE_SPACE - base_nonce:
        raise ValueError("nonce batch is outside the 32-bit domain")
    if controller is None:
        controller = m311_seb_transition(M311ControllerState())
    controller.validate()
    lane_groups = [[lane for lane in range(lane_count) if lane % worker_count == worker]
                   for worker in range(worker_count)]
    tasks = [(prefix, target, base_nonce, count, lane_count, lanes, controller, epoch)
             for lanes in lane_groups]
    started = time.monotonic()
    # Pydroid/Android: a single worker executes in-process. This avoids
    # multiprocessing spawn/fork restrictions and child-process startup.
    # Desktop multi-worker execution remains available when explicitly asked.
    if worker_count == 1:
        results = [_scan_lane_group(tasks[0])]
    else:
        with ProcessPoolExecutor(max_workers=worker_count) as pool:
            results = list(pool.map(_scan_lane_group, tasks))
    hits = [hit for group, _ in results for hit in group]
    checked = sum(number for _, number in results)
    if checked != count:
        raise AssertionError("lane partition omitted or duplicated nonce candidates")
    return hits, checked, time.monotonic() - started

def dsha(data):
    return hashlib.sha256(hashlib.sha256(data).digest()).digest()
