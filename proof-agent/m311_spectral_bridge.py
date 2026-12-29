"""Run46/Run52 M-311 geometry and certified eigenspace-selection bridge.

The source CNF is retained as immutable literal-factor records. The IHO
operator is exact integer arithmetic with additive shared-variable/shared-clause
incidence. Jacobi supplies only a proposed top eigenvector; the certificate
checker converts its binary64 coordinates to exact dyadic Fractions, checks
the residual exactly, and derives a conservative alignment lower bound for
each Boolean assignment. This is ranking evidence only, never SAT evidence.
"""
from __future__ import annotations
from dataclasses import dataclass
from fractions import Fraction
from functools import lru_cache
from hashlib import sha256
from math import isqrt, sqrt
import random
from typing import Optional, Sequence, Tuple

Matrix = Tuple[Tuple[int, ...], ...]

@dataclass(frozen=True, order=True)
class LiteralFactor:
    clause_index: int
    occurrence_index: int
    variable_index: int
    polarity: int

    def __post_init__(self):
        if min(self.clause_index, self.occurrence_index, self.variable_index) < 0:
            raise ValueError("factor indices must be nonnegative")
        if self.polarity not in (-1, 1):
            raise ValueError("factor polarity must be -1 or +1")

@dataclass(frozen=True)
class Plucker6:
    p12: int
    p13: int
    p14: int
    p23: int
    p24: int
    p34: int

    def residual(self) -> int:
        return self.p12*self.p34 - self.p13*self.p24 + self.p14*self.p23

    def as_tuple(self) -> Tuple[int, ...]:
        return (self.p12, self.p13, self.p14, self.p23, self.p24, self.p34)

@dataclass(frozen=True)
class FactorChart:
    factor: LiteralFactor
    row1: Tuple[int, int, int, int]
    row2: Tuple[int, int, int, int]
    bivector: Plucker6

    def __post_init__(self):
        if self.bivector != minors(self.row1, self.row2):
            raise ValueError("chart does not match source frame")
        if self.bivector.residual() != 0:
            raise ValueError("chart is outside the Klein quadric")

@dataclass(frozen=True)
class M311ProblemState:
    variable_count: int
    clause_count: int
    factors: Tuple[LiteralFactor, ...]
    charts: Tuple[FactorChart, ...]

    def __post_init__(self):
        if tuple(c.factor for c in self.charts) != self.factors:
            raise ValueError("chart/source factor alignment failure")
        if any(f.variable_index >= self.variable_count for f in self.factors):
            raise ValueError("factor variable index outside CNF")
        if any(f.clause_index >= self.clause_count for f in self.factors):
            raise ValueError("factor clause index outside CNF")

def minors(a: Tuple[int, int, int, int], b: Tuple[int, int, int, int]) -> Plucker6:
    return Plucker6(*(a[i]*b[j]-a[j]*b[i]
        for i,j in ((0,1),(0,2),(0,3),(1,2),(1,3),(2,3))))

def encode_factor(f: LiteralFactor) -> FactorChart:
    v, c, o, sign = f.variable_index+1, f.clause_index+1, f.occurrence_index+1, f.polarity
    a, b = (1, v, c, sign), (0, 1, o, 1)
    return FactorChart(f, a, b, minors(a, b))

def encode_cnf(variable_count: int, clauses: Sequence[Sequence[Tuple[int, bool]]]) -> M311ProblemState:
    factors = []
    for ci, clause in enumerate(clauses):
        for oi, (vi, positive) in enumerate(clause):
            factors.append(LiteralFactor(ci, oi, vi, 1 if positive else -1))
    fs = tuple(factors)
    return M311ProblemState(variable_count, len(clauses), fs,
        tuple(encode_factor(f) for f in fs))

def shear_chart(chart: FactorChart, source_axis: int, target_axis: int, amount: int) -> FactorChart:
    if not (0 <= source_axis < 4 and 0 <= target_axis < 4) or source_axis == target_axis:
        raise ValueError("a unimodular shear requires distinct axes in {0,1,2,3}")
    a, b = list(chart.row1), list(chart.row2)
    a[target_axis] += amount*a[source_axis]
    b[target_axis] += amount*b[source_axis]
    aa, bb = tuple(a), tuple(b)
    return FactorChart(chart.factor, aa, bb, minors(aa, bb))

@dataclass(frozen=True)
class CoupledM311State:
    source: M311ProblemState
    charts: Tuple[FactorChart, ...]

    def __post_init__(self):
        if len(self.charts) != len(self.source.factors):
            raise ValueError("factor/chart cardinality mismatch")
        if tuple(c.factor for c in self.charts) != self.source.factors:
            raise ValueError("source factor order changed")
        if any(c.bivector.residual() != 0 for c in self.charts):
            raise ValueError("state left Plucker variety")

    @classmethod
    def seed(cls, source: M311ProblemState) -> "CoupledM311State":
        return cls(source, source.charts)

    def mutate(self, src_axis: int, dst_axis: int, amount: int) -> "CoupledM311State":
        return CoupledM311State(self.source, tuple(
            shear_chart(c, src_axis, dst_axis, amount) for c in self.charts))

    def recombine(self, other: "CoupledM311State", mask: Sequence[bool]) -> "CoupledM311State":
        if self.source != other.source or len(mask) != len(self.charts):
            raise ValueError("geometry recombination requires identical source and mask width")
        return CoupledM311State(self.source, tuple(
            b if take_b else a for a, b, take_b in zip(self.charts, other.charts, mask)))

    @lru_cache(maxsize=512)
    def coupling_operator(self) -> Matrix:
        fs, n = self.source.factors, len(self.source.factors)
        rows = [[0]*n for _ in range(n)]
        for i, fi in enumerate(fs):
            for j in range(i+1, n):
                fj = fs[j]
                # Canonical additive IHO incidence: shared variable + shared clause.
                incidence = int(fi.variable_index == fj.variable_index) + int(fi.clause_index == fj.clause_index)
                if incidence:
                    pi, pj = self.charts[i].bivector.as_tuple(), self.charts[j].bivector.as_tuple()
                    overlap = abs(sum(x*y for x, y in zip(pi, pj)))
                    rows[i][j] = rows[j][i] = incidence*(1+overlap)
        for i in range(n):
            rows[i][i] = sum(rows[i])
        return tuple(tuple(row) for row in rows)

    @lru_cache(maxsize=512)
    def coupling_energy(self) -> int:
        q = self.coupling_operator()
        x = [c.bivector.p12 for c in self.charts]
        return sum(x[i]*q[i][j]*x[j] for i in range(len(x)) for j in range(len(x)))

    @lru_cache(maxsize=512)
    def spectral_invariants(self) -> Tuple[int, int]:
        q = self.coupling_operator()
        n = len(q)
        return (sum(q[i][i] for i in range(n)),
                sum(q[i][j]*q[j][i] for i in range(n) for j in range(n)))

    @lru_cache(maxsize=512)
    def eigensystem(self, tolerance: float = 1e-12, max_sweeps: int = 10000):
        a = [list(map(float, row)) for row in self.coupling_operator()]
        n = len(a)
        v = [[float(i == j) for j in range(n)] for i in range(n)]
        if n == 0:
            return (), ()
        for _ in range(max_sweeps):
            p, q, largest = 0, 0, 0.0
            for i in range(n):
                for j in range(i+1, n):
                    if abs(a[i][j]) > largest:
                        p, q, largest = i, j, abs(a[i][j])
            if largest <= tolerance:
                break
            tau = (a[q][q]-a[p][p])/(2.0*a[p][q])
            t = (1.0 if tau >= 0 else -1.0)/(abs(tau)+sqrt(1.0+tau*tau))
            c, sn = 1.0/sqrt(1.0+t*t), t/sqrt(1.0+t*t)
            app, aqq, apq = a[p][p], a[q][q], a[p][q]
            a[p][p], a[q][q] = app-t*apq, aqq+t*apq
            a[p][q] = a[q][p] = 0.0
            for k in range(n):
                if k != p and k != q:
                    akp, akq = a[k][p], a[k][q]
                    a[k][p] = a[p][k] = c*akp-sn*akq
                    a[k][q] = a[q][k] = sn*akp+c*akq
                vkp, vkq = v[k][p], v[k][q]
                v[k][p], v[k][q] = c*vkp-sn*vkq, sn*vkp+c*vkq
        pairs = sorted(((a[i][i], tuple(v[k][i] for k in range(n)))
                        for i in range(n)), key=lambda z: z[0], reverse=True)
        return tuple(x for x, _ in pairs), tuple(vec for _, vec in pairs)

    def invariant_report(self) -> bool:
        return (tuple(c.factor for c in self.charts) == self.source.factors
            and all(c.bivector.residual() == 0 for c in self.charts))

def mutate_geometry(state: CoupledM311State, seed: int) -> CoupledM311State:
    rng = random.Random(seed)
    if not state.charts:
        return state
    src = rng.randrange(4)
    dst = (src+1+rng.randrange(3)) % 4
    amount = rng.choice((-2, -1, 1, 2))
    return state.mutate(src, dst, amount)

def _fraction_matrix(q: Matrix, threshold: Fraction):
    n = len(q); a = threshold.numerator; b = threshold.denominator
    return [[Fraction((a if i == j else 0)-b*q[i][j], b) for j in range(n)] for i in range(n)]

def _positive_definite_at(q: Matrix, threshold: Fraction) -> bool:
    """Exact no-pivot LDL test for threshold*I-Q positive definite."""
    n = len(q)
    if n == 0:
        return True
    a = _fraction_matrix(q, threshold)
    d = []
    lower = [[Fraction(int(i == j)) for j in range(n)] for i in range(n)]
    for k in range(n):
        pivot = a[k][k]-sum(lower[k][j]*lower[k][j]*d[j] for j in range(k))
        if pivot <= 0:
            return False
        d.append(pivot)
        for i in range(k+1, n):
            numer = a[i][k]-sum(lower[i][j]*lower[k][j]*d[j] for j in range(k))
            lower[i][k] = numer/pivot
    return True

@lru_cache(maxsize=512)
def _top_eigenvalue_interval(q: Matrix, bits: int = 12) -> tuple[Fraction, Fraction]:
    n = len(q)
    if n == 0:
        return Fraction(0), Fraction(0)
    delta = max((q[i][i] for i in range(n)), default=0)
    lo, hi = Fraction(0), Fraction(max(1, 2*delta+1))
    if not _positive_definite_at(q, hi):
        raise ValueError("IHO operator failed exact signless-Laplacian upper-bound check")
    for _ in range(bits):
        mid = (lo+hi)/2
        if _positive_definite_at(q, mid):
            hi = mid
        else:
            lo = mid
    return lo, hi

def _ceil_sqrt_fraction(x: Fraction, scale: int = 10**9) -> Fraction:
    if x < 0:
        raise ValueError("negative squared norm")
    k = isqrt(x.numerator*scale*scale//x.denominator)
    while Fraction(k*k, scale*scale) < x:
        k += 1
    return Fraction(k, scale)

def _exact_vector(vec: Sequence[float]) -> tuple[Fraction, ...]:
    return tuple(Fraction.from_float(float(x)) for x in vec)

@dataclass(frozen=True)
class EigenspaceSelectionCertificate:
    matrix_sha256: str
    eigenvalue_lower: Fraction
    eigenvalue_upper: Fraction
    rayleigh_quotient: Fraction
    residual_norm_upper: Fraction
    sin_angle_upper: Fraction
    alignment_lower: Fraction
    spectral_separation_lower: Fraction
    simple_top_eigenspace: bool

def certify_candidate_eigenspace(state: CoupledM311State, assignment: Sequence[bool],
                                 bits: int = 12) -> Optional[EigenspaceSelectionCertificate]:
    """Fail-closed exact-dyadic residual and certified top-eigenspace alignment."""
    q = tuple(tuple(int(x) for x in row) for row in state.coupling_operator())
    n = len(q)
    if n == 0 or any(len(row) != n for row in q):
        return None
    if any(q[i][j] != q[j][i] for i in range(n) for j in range(n)):
        return None
    if any(q[i][j] < 0 for i in range(n) for j in range(n)):
        return None
    if any(q[i][i] != sum(q[i][j] for j in range(n) if j != i) for i in range(n)):
        return None
    if len(assignment) != state.source.variable_count:
        return None
    lo, hi = _top_eigenvalue_interval(q, bits)
    eigenvalues, eigenvectors = state.eigensystem()
    if not eigenvectors:
        return None
    v = _exact_vector(eigenvectors[0])
    vv = sum(x*x for x in v)
    if vv == 0:
        return None
    qv = tuple(sum(Fraction(q[i][j])*v[j] for j in range(n)) for i in range(n))
    mu = sum(v[i]*qv[i] for i in range(n))/vv
    residual_sq = sum((qv[i]-mu*v[i])**2 for i in range(n))/vv
    residual = _ceil_sqrt_fraction(residual_sq)
    trace = sum(q[i][i] for i in range(n))
    gap = mu-(Fraction(trace)-lo)
    if gap <= residual:
        return None
    sin_angle = residual/gap
    separation = max(Fraction(0), gap-residual)/max(Fraction(1), Fraction(trace))
    separation = min(Fraction(1), separation)
    factors = state.source.factors
    if len(factors) != n:
        return None
    x = tuple(Fraction(1 if bool(assignment[f.variable_index]) == (f.polarity == 1) else -1)
              for f in factors)
    xx = sum(z*z for z in x)
    if xx == 0:
        return None
    projection = (sum(v[i]*x[i] for i in range(n))**2)/(vv*xx)
    alignment = max(Fraction(0), projection-sin_angle)
    canonical = (";".join(",".join(str(z) for z in row) for row in q)).encode()
    return EigenspaceSelectionCertificate(sha256(canonical).hexdigest(), lo, hi, mu,
        residual, sin_angle, alignment, separation, True)

@dataclass(frozen=True)
class AssignmentPluckerFrame:
    variable: int
    p12: int
    p13: int
    p14: int
    p23: int
    p24: int
    p34: int

    @property
    def coordinates(self) -> Tuple[int, int, int, int, int, int]:
        return (self.p12, self.p13, self.p14, self.p23, self.p24, self.p34)

    @property
    def klein_residual(self) -> int:
        return self.p12*self.p34-self.p13*self.p24+self.p14*self.p23

def encode_assignment(assignment: Sequence[bool]) -> Tuple[AssignmentPluckerFrame, ...]:
    frames = []
    for i, value in enumerate(assignment):
        b = int(bool(value))
        a, c = (1, 0, 0, b), (0, 1, b, 0)
        p = tuple(a[x]*c[y]-a[y]*c[x] for x, y in ((0,1),(0,2),(0,3),(1,2),(1,3),(2,3)))
        frames.append(AssignmentPluckerFrame(i, *p))
    return tuple(frames)

def decode_assignment(frames: Sequence[AssignmentPluckerFrame]) -> Optional[Tuple[bool, ...]]:
    out = []
    for i, frame in enumerate(frames):
        if frame.variable != i or frame.klein_residual != 0 or frame.p12 != 1 or frame.p13 not in (0,1):
            return None
        b = bool(frame.p13)
        if frame != encode_assignment(out + [b])[-1]:
            return None
        out.append(b)
    return tuple(out)

def assignment_round_trip(assignment: Sequence[bool]) -> bool:
    bits = tuple(bool(x) for x in assignment)
    return decode_assignment(encode_assignment(bits)) == bits
