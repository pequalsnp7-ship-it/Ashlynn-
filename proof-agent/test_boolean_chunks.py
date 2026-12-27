import itertools
import random
import unittest

from boolean_chunks import encode_boolean_problem


def naive_score(clauses, assignment):
    return sum(
        any(assignment[abs(lit) - 1] == (lit > 0) for lit in clause)
        for clause in clauses
    )


class BooleanChunkEncodingTests(unittest.TestCase):
    def test_chunks_cover_every_clause_once_in_order(self):
        clauses = [[1], [-1, 2], [3, -2], [], [1, -3], [2]]
        problem = encode_boolean_problem(clauses, 3, chunk_size=2)
        self.assertEqual(problem.chunk_count, 3)
        self.assertEqual(problem.covered_clause_indices, tuple(range(len(clauses))))
        self.assertTrue(problem.coverage_exact)
        self.assertEqual(
            [(c.clause_start, c.clause_end) for c in problem.chunks],
            [(0, 2), (2, 4), (4, 6)],
        )

    def test_chunked_score_matches_original_for_all_assignments(self):
        formulas = [
            (3, [[1, 2], [-1, 3], [-2, -3]]),
            (2, [[1, -1], [2], [-2]]),
            (3, [[], [1], [-2, 3]]),
            (1, []),
        ]
        for variables, clauses in formulas:
            for chunk_size in (1, 2, 4, 64):
                problem = encode_boolean_problem(clauses, variables, chunk_size)
                for assignment in itertools.product((False, True), repeat=variables):
                    self.assertEqual(problem.score(assignment),
                                     naive_score(clauses, assignment))
                    self.assertEqual(problem.accepts(assignment),
                                     naive_score(clauses, assignment) == len(clauses))

    def test_randomized_semantic_equivalence(self):
        rng = random.Random(311)
        for _ in range(80):
            variables = rng.randint(1, 6)
            clauses = []
            for _ in range(rng.randint(0, 15)):
                clauses.append([
                    rng.choice((-1, 1)) * rng.randint(1, variables)
                    for _ in range(rng.randint(0, 5))
                ])
            problem = encode_boolean_problem(clauses, variables, chunk_size=3)
            for _ in range(12):
                assignment = tuple(bool(rng.getrandbits(1))
                                   for _ in range(variables))
                self.assertEqual(problem.score(assignment),
                                 naive_score(clauses, assignment))

    def test_tautology_and_empty_clause_semantics(self):
        tautology = encode_boolean_problem([[1, -1]], 1, 1)
        contradiction = encode_boolean_problem([[]], 1, 1)
        self.assertTrue(tautology.accepts((False,)))
        self.assertTrue(tautology.accepts((True,)))
        self.assertFalse(contradiction.accepts((False,)))
        self.assertEqual(contradiction.score((True,)), 0)

    def test_invalid_literals_are_rejected(self):
        for clauses in ([[0]], [[2]], [[-2]]):
            with self.assertRaises(ValueError):
                encode_boolean_problem(clauses, 1)
        with self.assertRaises(ValueError):
            encode_boolean_problem([[1]], 1, 0)

    def test_manifest_has_stable_source_digest(self):
        first = encode_boolean_problem([[1, -2], [2]], 2, 1)
        second = encode_boolean_problem([[1, -2], [2]], 2, 1)
        self.assertEqual(first.source_sha256, second.source_sha256)
        self.assertTrue(first.manifest()["coverage_exact"])


if __name__ == "__main__":
    unittest.main()
