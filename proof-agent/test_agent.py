import unittest
from app import sat,verify
class T(unittest.TestCase):
 def test_sat(self): self.assertTrue(verify([[1,2],[-1,3],[-2,-3]],[True,False,True]))
 def test_false(self): self.assertFalse(verify([[1],[-1]],[True]))
 def test_type(self): self.assertFalse(verify([[1]],[1]))
if __name__=='__main__':unittest.main()
