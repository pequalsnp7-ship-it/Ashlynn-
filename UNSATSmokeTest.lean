namespace UNSATSmokeTest

abbrev Assign1 := Bool → Bool
abbrev Lit1 := Bool -- `true` = positive `x`, `false` = negative `¬x`
abbrev Clause3 := Lit1 × Lit1 × Lit1
abbrev CNF3 := List Clause3

def evalLit (a : Assign1) (l : Lit1) : Bool :=
  a true == l

def evalClause (a : Assign1) (c : Clause3) : Bool :=
  let (l1, l2, l3) := c
  evalLit a l1 || evalLit a l2 || evalLit a l3

def evalCNF (a : Assign1) (F : CNF3) : Bool :=
  F.all (evalClause a)

/-- Exhaustive verifier for 1-variable 3-CNF: returns true iff no assignment satisfies F. -/
def verifyUNSAT1 (F : CNF3) : Bool :=
  !([false, true].any (fun b => evalCNF (fun _ => b) F))

-- Concrete unsatisfiable 3-CNF (8 clauses of length 3 over 1 variable).
def unsat3CNF : CNF3 :=
  [ (true, true, true)
  , (true, true, false)
  , (true, false, true)
  , (true, false, false)
  , (false, true, true)
  , (false, true, false)
  , (false, false, true)
  , (false, false, false)
  ]

-- Smoke test: verifier accepts unsat3CNF by kernel reduction.
theorem unsat3CNF_verified : verifyUNSAT1 unsat3CNF = true := by
  decide

-- Semantic cross-check: no assignment satisfies unsat3CNF.
theorem unsat3CNF_no_model : ∀ b : Bool, evalCNF (fun _ => b) unsat3CNF = false := by
  decide

#print axioms unsat3CNF_verified
#print axioms unsat3CNF_no_model

end UNSATSmokeTest
