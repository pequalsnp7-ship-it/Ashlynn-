#!/usr/bin/env python3
"""Fail-closed checker for Lean #print axioms output."""
import re
import sys
from pathlib import Path

ALLOWED = {"propext", "Classical.choice", "Quot.sound"}
EXPECTED = {
    "M311.Core.minkowski_metric_expansion",
    "M311.Bitcoin.Entry11.seb_cycle_monotone",
    "M311.Bitcoin.Entry11.seb_preserves_entry_admissible",
    "M311.Bitcoin.Entry11.seb_uses_crossing_and_hysteresis",
    "M311.Bitcoin.Entry11.release_threshold_exact",
    "M311.Bitcoin.Entry11.crossing_is_not_a_ceiling",
    "M311.Bitcoin.Entry11.multiplier_low_exact",
    "M311.Bitcoin.Entry11.multiplier_high_exact",
    "M311.Bitcoin.Entry11.consensus_requires_independent_hash_check",
    "M311.Bitcoin.Entry11.iho_reference_exact",
    "M311.Bitcoin.Entry11.iho_band_width_exact",
    "M311.Bitcoin.Entry11.iho_band_nonempty",
    "M311.Bitcoin.Entry11.hysteresis_gap_exact",
    "M311.Bitcoin.Entry11.release_below_crossing",
    "M311.Bitcoin.Entry11.nextMode_idempotent",
    "M311.Bitcoin.Entry11.seb_transition_iho_admissible",
    "M311.Bitcoin.Entry11.seb_transition_frequency_admissible",
    "M311.Bitcoin.Entry11.calibration_constants_exact",
    "M311.Bitcoin.Entry11.minkowski_value_preserved",
    "M311.Bitcoin.Entry11.controller_preserved_by_minkowski_stage",
    "M311.Bitcoin.Entry11.spectral_data_preserved_by_minkowski_stage",
    "M311.Bitcoin.Entry11.nsis_seb_preserves_cycle_order",
    "M311.Bitcoin.Entry11.nsis_seb_preserves_entry_admissibility",
    "M311.Bitcoin.Entry11.controller_admissibility_preserved_by_minkowski_stage",
    "M311.Geometry.decomposable_coordinates_obey_klein",
    "M311.Geometry.klein_relation_scale",
    "M311.Geometry.zero_on_klein",
    "M311.Geometry.basis12_on_klein",
    "Ashlynn.M311.Bitcoin.wordLE_length",
    "Ashlynn.M311.Bitcoin.serialize_length_80",
    "Ashlynn.M311.Bitcoin.version_encoding_is_little_endian",
    "Ashlynn.M311.Bitcoin.serialization_field_order",
    "M311.Complexity.SAT.evalClause_correct",
    "M311.Complexity.SAT.evalCNF_correct",
    "M311.Complexity.SAT.witness_checker_sound",
    "M311.Complexity.SAT.witness_checker_complete",
    "M311.Complexity.SAT.witness_checker_iff",
    "M311.Complexity.SAT.sat_has_semantic_witness",
    "M311.Complexity.SAT.semantic_witness_proves_sat",
    "M311.Complexity.SAT.exhaustiveDecision_correct",
    "M311.Complexity.SAT.exhaustiveDecision_no_iff",
    "M311.Complexity.SAT.assignment_space_cardinality",
    "M311.Complexity.SAT.exhaustive_candidate_count",
    "M311.Complexity.SAT.mem_verifiedPopulation",
    "M311.Complexity.SAT.verifiedPopulation_nonempty_iff",
    "M311.Complexity.SAT.populationDecision_correct",
    "M311.Complexity.SAT.universalPopulation_cardinality",
    "M311.Complexity.SAT.population_size_is_exponential",
    "M311.Complexity.SAT.mem_symbolicPopulation_iff",
    "M311.Complexity.SAT.mem_symbolicPopulation_iff_semantics",
    "M311.Complexity.SAT.symbolicPopulation_nonempty_iff",
    "M311.Complexity.SAT.symbolicPopulationDecision_correct",
    "M311.Complexity.SAT.symbolicPopulation_is_verifier_predicate",
    "M311.Complexity.Progress.rank_relation_wellFounded",
    "M311.Complexity.Progress.strict_progress_excludes_self_loop",
    "M311.Complexity.Progress.descending_nat_chain_bound",
    "M311.Bitcoin.Entry11.stationary_state_admissible",
    "M311.Bitcoin.Entry11.stationary_state_is_seb_self_loop",
    "M311.Bitcoin.Entry11.current_seb_does_not_force_strict_progress",
    "M311.Bitcoin.Entry11.current_seb_contract_has_no_progress_guarantee",
    "M311.Bitcoin.Entry11.no_strict_nat_rank_for_current_seb",
}
REPORT = re.compile(
    r"^\s*'([^']+)'(?:\s+depends on axioms:\s*\[([^\]]*)\]|\s+does not depend on any axioms)\s*$",
    re.MULTILINE,
)

def main() -> int:
    if len(sys.argv) != 2:
        print("usage: check_axioms.py <lean-audit-log>", file=sys.stderr)
        return 2
    try:
        output = Path(sys.argv[1]).read_text(encoding="utf-8")
    except OSError as exc:
        print(f"cannot read audit log: {exc}", file=sys.stderr)
        return 2

    reports = {}
    for match in REPORT.finditer(output):
        name = match.group(1)
        raw = (match.group(2) or "").strip()
        axioms = {part.strip() for part in raw.split(",") if part.strip()}
        if name in reports:
            print(f"duplicate theorem report: {name}", file=sys.stderr)
            return 1
        reports[name] = axioms

    missing = EXPECTED - reports.keys()
    extra = reports.keys() - EXPECTED
    violations = {
        name: axioms - ALLOWED
        for name, axioms in reports.items()
        if axioms - ALLOWED
    }
    if missing or extra or violations:
        print("AXIOM AUDIT FAILED")
        if missing:
            print("Missing theorem reports:")
            for name in sorted(missing):
                print(f"  {name}")
        if extra:
            print("Unexpected theorem reports:")
            for name in sorted(extra):
                print(f"  {name}")
        for name, axioms in sorted(violations.items()):
            print(f"Unexpected axioms for {name}: {', '.join(sorted(axioms))}")
        return 1

    print(f"AXIOM AUDIT PASSED: all {len(EXPECTED)} theorem reports present.")
    print("All dependencies are within the explicit allowlist.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
