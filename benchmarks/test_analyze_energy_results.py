import unittest
from analyze_energy_results import analyze

def row(solver, instance, repeat, verification, joules):
    return {"solver":solver,"instance":instance,"repeat":str(repeat),
            "verification":verification,"rapl_total_joules":str(joules),
            "wall_seconds":"1.0","child_process_cpu_seconds":"0.8","status":"SATISFIABLE"}

class EnergyAnalysisTests(unittest.TestCase):
    def test_paired_saving_only_with_equal_verified_coverage(self):
        rows=[row("m311","a.cnf",1,"verified_sat",2),row("m311","b.cnf",1,"verified_sat",4),
              row("kissat","a.cnf",1,"verified_sat",10),row("kissat","b.cnf",1,"verified_sat",20)]
        c=analyze(rows,"m311",["kissat"])["candidate_vs_baselines"]["kissat"]
        self.assertTrue(c["comparable"])
        self.assertAlmostEqual(c["median_energy_saving_percent"],80.0)

    def test_mismatched_coverage_withholds_saving(self):
        rows=[row("m311","a.cnf",1,"verified_sat",2),row("kissat","a.cnf",1,"verified_sat",10),
              row("kissat","b.cnf",1,"verified_sat",20)]
        c=analyze(rows,"m311",["kissat"])["candidate_vs_baselines"]["kissat"]
        self.assertFalse(c["comparable"])
        self.assertIn("coverage differs",c["reason"])

    def test_missing_energy_measurement_withholds_saving(self):
        candidate=row("m311","a.cnf",1,"verified_sat","")
        baseline=row("kissat","a.cnf",1,"verified_sat",10)
        c=analyze([candidate,baseline],"m311",["kissat"])["candidate_vs_baselines"]["kissat"]
        self.assertFalse(c["comparable"])
        self.assertIn("energy measurement missing",c["reason"])

    def test_unchecked_unsat_does_not_count_as_solved(self):
        rows=[row("m311","u.cnf",1,"unsat_solver_report_only",1)]
        s=analyze(rows,"m311",[])["solvers"]["m311"]
        self.assertEqual(s["verified_runs"],0)
        self.assertEqual(s["solved_instances"],0)

if __name__=="__main__": unittest.main()
