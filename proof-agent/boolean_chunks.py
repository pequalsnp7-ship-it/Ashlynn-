"""Lossless chunked Boolean encoding for M-311 CNF inputs.

Each clause is represented by positive/negative variable bitmasks. Chunks
partition the original clause sequence exactly once. Every candidate remains
one global Boolean assignment; chunk scores are additive and only the complete
sum can be compared with the original clause count.
"""
from __future__ import annotations

from dataclasses import dataclass
import hashlib
import json
from typing import Sequence


@dataclass(frozen=True)
class ClauseBits:
    source_index: int
    positive_mask: int
    negative_mask: int


@dataclass(frozen=True)
class BooleanClauseChunk:
    chunk_index: int
    clause_start: int
    clauses: tuple[ClauseBits, ...]

    @property
    def clause_end(self) -> int:
        return self.clause_start + len(self.clauses)


@dataclass(frozen=True)
class BooleanChunkedProblem:
    variable_count: int
    clause_count: int
    chunk_size: int
    chunks: tuple[BooleanClauseChunk, ...]
    source_sha256: str

    @property
    def chunk_count(self) -> int:
        return len(self.chunks)

    @property
    def covered_clause_indices(self) -> tuple[int, ...]:
        return tuple(clause.source_index for chunk in self.chunks
                     for clause in chunk.clauses)

    @property
    def coverage_exact(self) -> bool:
        return self.covered_clause_indices == tuple(range(self.clause_count))

    def pack_assignment(self, assignment: Sequence[bool]) -> int:
        if len(assignment) != self.variable_count:
            raise ValueError("assignment length does not match variable_count")
        packed = 0
        for index, value in enumerate(assignment):
            if type(value) is not bool:
                raise TypeError("assignment entries must be bool")
            if value:
                packed |= 1 << index
        return packed

    def score_packed(self, packed: int) -> tuple[int, tuple[int, ...]]:
        if packed < 0 or packed >> self.variable_count:
            raise ValueError("packed assignment has bits outside the variable range")
        variable_mask = (1 << self.variable_count) - 1
        score = 0
        chunk_scores = []
        for chunk in self.chunks:
            local = 0
            for clause in chunk.clauses:
                positive_true = (packed & clause.positive_mask) != 0
                negative_true = (((~packed) & variable_mask) &
                                 clause.negative_mask) != 0
                if positive_true or negative_true:
                    local += 1
            chunk_scores.append(local)
            score += local
        return score, tuple(chunk_scores)

    def score(self, assignment: Sequence[bool]) -> int:
        return self.score_packed(self.pack_assignment(assignment))[0]

    def accepts(self, assignment: Sequence[bool]) -> bool:
        return self.score(assignment) == self.clause_count

    def manifest(self) -> dict:
        return {
            "encoding": "signed-literal-positive-negative-bitmasks-v1",
            "variable_count": self.variable_count,
            "clause_count": self.clause_count,
            "chunk_size": self.chunk_size,
            "chunk_count": self.chunk_count,
            "source_sha256": self.source_sha256,
            "coverage_exact": self.coverage_exact,
            "chunks": [
                {"chunk_index": c.chunk_index, "clause_start": c.clause_start,
                 "clause_end": c.clause_end, "clause_count": len(c.clauses)}
                for c in self.chunks
            ],
        }


def encode_boolean_problem(
    clauses: Sequence[Sequence[int]],
    variables: int,
    chunk_size: int = 64,
) -> BooleanChunkedProblem:
    """Encode a complete signed-literal CNF without changing Boolean semantics."""
    if type(variables) is not int or variables < 1:
        raise ValueError("variables must be a positive integer")
    if type(chunk_size) is not int or chunk_size < 1:
        raise ValueError("chunk_size must be a positive integer")

    canonical: list[list[int]] = []
    encoded: list[ClauseBits] = []
    for clause_index, raw_clause in enumerate(clauses):
        if not isinstance(raw_clause, (list, tuple)):
            raise TypeError(f"clause {clause_index} must be a list or tuple")
        row: list[int] = []
        positive = 0
        negative = 0
        for literal in raw_clause:
            if type(literal) is not int or literal == 0 or abs(literal) > variables:
                raise ValueError(f"invalid literal {literal!r} in clause {clause_index}")
            row.append(literal)
            bit = 1 << (abs(literal) - 1)
            if literal > 0:
                positive |= bit
            else:
                negative |= bit
        canonical.append(row)
        encoded.append(ClauseBits(clause_index, positive, negative))

    chunks = tuple(
        BooleanClauseChunk(
            chunk_index=index // chunk_size,
            clause_start=index,
            clauses=tuple(encoded[index:index + chunk_size]),
        )
        for index in range(0, len(encoded), chunk_size)
    )
    digest_payload = json.dumps(
        {"variables": variables, "clauses": canonical},
        separators=(",", ":"), sort_keys=True,
    ).encode("utf-8")
    problem = BooleanChunkedProblem(
        variable_count=variables,
        clause_count=len(encoded),
        chunk_size=chunk_size,
        chunks=chunks,
        source_sha256=hashlib.sha256(digest_payload).hexdigest(),
    )
    if not problem.coverage_exact:
        raise AssertionError("internal encoding error: clause coverage is not exact")
    return problem
