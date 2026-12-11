import unittest,tempfile,os
from qlearning import ProofPolicy
from multivector import Clifford
class ResearchTests(unittest.TestCase):
 def test_q_update(self):
  p=ProofPolicy(path="/tmp/ashlynn-q-test.json",epsilon=0);p.update({"goal":"lemma"},"simp",1,{"goal":"closed"},[],True);self.assertGreater(p.q[p.key({"goal":"lemma"})]["simp"],0)
 def test_clifford_e1_square_positive(self):
  c=Clifford([1,1]);self.assertEqual(c.product({1:1},{1:1}),{0:1})
 def test_clifford_e1_e2_anticommute(self):
  c=Clifford([1,1]);ab=c.product({1:1},{2:1});ba=c.product({2:1},{1:1});self.assertEqual(ab,{3:1});self.assertEqual(ba,{3:-1})
 def test_wedge_same_basis_zero(self):self.assertEqual(Clifford([1]).wedge({1:1},{1:1}),{})
if __name__=="__main__":unittest.main()
