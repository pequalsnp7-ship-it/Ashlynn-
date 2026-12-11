"""Exact rational multivector primitives for a declared Clifford signature."""
from fractions import Fraction
class Clifford:
 def __init__(self,signature):
  if any(x not in (-1,0,1) for x in signature):raise ValueError("signature entries must be -1,0,+1")
  self.sig=tuple(signature);self.n=len(signature);self.dim=1<<self.n
 def _gp_basis(self,a,b):
  # Basis blades encoded bit masks; sign from swaps, metric contractions from overlap.
  sign=1
  for i in range(self.n):
   if (a>>i)&1:
    higher=b & ~((1<<(i+1))-1)
    if higher.bit_count()%2:sign=-sign
  overlap=a&b
  for i,s in enumerate(self.sig):
   if (overlap>>i)&1:
    if s==0:return 0,0
    sign*=s
  return sign,a^b
 def product(self,A,B):
  out={}
  for a,x in A.items():
   for b,y in B.items():
    s,k=self._gp_basis(a,b)
    if s:out[k]=out.get(k,Fraction(0))+s*Fraction(x)*Fraction(y)
  return {k:v for k,v in out.items() if v}
 def wedge(self,A,B):
  out={}
  for a,x in A.items():
   for b,y in B.items():
    if a&b:continue
    s,k=self._gp_basis(a,b);out[k]=out.get(k,Fraction(0))+s*Fraction(x)*Fraction(y)
  return {k:v for k,v in out.items() if v}
 def grade(self,A,g):return {k:v for k,v in A.items() if k.bit_count()==g}
