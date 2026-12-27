import Mathlib

namespace Ashlynn3SATRotorBridgeChannel37

abbrev Assignment3 := Bool × Bool × Bool

structure Lit3 where
  idx : Fin 3
  pol : Bool
  deriving DecidableEq, Repr

structure Clause3 where
  lits : Fin 3 → Lit3
  deriving Repr

structure Formula3 where
  clauses : List Clause3
  deriving Repr

def lookup3 (a : Assignment3) : Fin 3 → Bool
  | ⟨0, _⟩ => a.1
  | ⟨1, _⟩ => a.2.1
  | ⟨2, _⟩ => a.2.2

def evalLit (a : Assignment3) (l : Lit3) : Bool :=
  lookup3 a l.idx == l.pol

def evalClause (a : Assignment3) (c : Clause3) : Bool :=
  evalLit a (c.lits 0) || evalLit a (c.lits 1) || evalLit a (c.lits 2)

def verify (φ : Formula3) (a : Assignment3) : Bool :=
  φ.clauses.all (fun c => evalClause a c)

theorem verify_sound (φ : Formula3) (a : Assignment3)
    (h : verify φ a = true) :
    ∀ c ∈ φ.clauses, evalClause a c = true := by
  intro c hc
  unfold verify at h
  exact (List.all_eq_true.mp h) c hc

/-- Explicit external Channel-37 coordinate input (Run 54 audit boundary). -/
structure Channel37Input where
  coord : Nat
  deriving DecidableEq, Repr

/-- Parameterized IHO/SEB rotor contract. The channel coordinate is still
    supplied by the schedule; this structure does not invent its recurrence. -/
structure ParameterizedNewtonRotor (Pop : Type) where
  iho         : Channel37Input → Pop → Pop
  coherent    : Channel37Input → Pop → Prop
  decCoherent : ∀ ch p, Decidable (coherent ch p)
  decode      : Pop → Assignment3

/-- Commit-or-rollback wrapper matching the IHO/SEB gate. -/
def newtonRotorAt {Pop : Type} (r : ParameterizedNewtonRotor Pop)
    (ch : Channel37Input) (p : Pop) : Pop :=
  let q := r.iho ch p
  letI : Decidable (r.coherent ch q) := r.decCoherent ch q
  if decide (r.coherent ch q) then q else p

/-- Fold 64 explicit Channel-37 inputs through the rotor wrapper. -/
def runRotor64 {Pop : Type} (r : ParameterizedNewtonRotor Pop)
    (schedule : Fin 64 → Channel37Input) (init : Pop) : Pop :=
  (List.finRange 64).foldl (fun p i => newtonRotorAt r (schedule i) p) init

/-- Readout candidate produced solely by running the 64-step rotor and decoding. -/
def readout64 {Pop : Type} (r : ParameterizedNewtonRotor Pop)
    (schedule : Fin 64 → Channel37Input) (init : Pop) : Assignment3 :=
  r.decode (runRotor64 r schedule init)

/-- Conditional bridge: if the actual 64-step decoded output passes the
    independent verifier, it satisfies every clause. No SEB decay is assumed. -/
theorem readout64_channel37_verified_sound
    {Pop : Type}
    (φ : Formula3)
    (r : ParameterizedNewtonRotor Pop)
    (schedule : Fin 64 → Channel37Input)
    (init : Pop)
    (hAccepted : verify φ (readout64 r schedule init) = true) :
    ∀ c ∈ φ.clauses, evalClause (readout64 r schedule init) c = true :=
  verify_sound φ (readout64 r schedule init) hAccepted

#print axioms verify_sound
#print axioms readout64_channel37_verified_sound

end Ashlynn3SATRotorBridgeChannel37
