import Mathlib

/-!
Exact source-factor layer for the Ashlynn NSIS / M-311 geometric encoder.
The source payload is retained alongside its six Plucker coordinates: the
coordinates are a geometric chart, not an asserted lossless quotient.
-/
namespace AshlynnNSIS.M311FactorEncoding

structure LiteralFactor where
  clauseIndex : Nat
  occurrenceIndex : Nat
  variableIndex : Nat
  polarity : Int
  polarity_valid : polarity = 1 ∨ polarity = -1
  deriving DecidableEq, Repr

abbrev Vec4 := Fin 4 → Int
abbrev Plucker6 := Fin 6 → Int

def minor (a b : Vec4) (i j : Fin 4) : Int := a i * b j - a j * b i

def p12 : Fin 6 := 0
def p13 : Fin 6 := 1
def p14 : Fin 6 := 2
def p23 : Fin 6 := 3
def p24 : Fin 6 := 4
def p34 : Fin 6 := 5

def bivectorOfRows (a b : Vec4) : Plucker6 := fun k =>
  if k = p12 then minor a b 0 1 else
  if k = p13 then minor a b 0 2 else
  if k = p14 then minor a b 0 3 else
  if k = p23 then minor a b 1 2 else
  if k = p24 then minor a b 1 3 else minor a b 2 3

def pluckerResidual (p : Plucker6) : Int :=
  p p12 * p p34 - p p13 * p p24 + p p14 * p p23

def factorRows (f : LiteralFactor) : Vec4 × Vec4 :=
  ( ![1, (f.variableIndex + 1 : Nat), (f.clauseIndex + 1 : Nat), f.polarity],
    ![0, 1, (f.occurrenceIndex + 1 : Nat), 1] )

def encodeFactor (f : LiteralFactor) : Plucker6 :=
  bivectorOfRows (factorRows f).1 (factorRows f).2

def FactorChart := LiteralFactor × Plucker6

def encodeFactors (fs : List LiteralFactor) : List FactorChart :=
  fs.map (fun f => (f, encodeFactor f))

def sourceFactors (charts : List FactorChart) : List LiteralFactor :=
  charts.map Prod.fst

theorem sourceFactors_encodeFactors (fs : List LiteralFactor) :
    sourceFactors (encodeFactors fs) = fs := by
  simp [sourceFactors, encodeFactors]

theorem bivectorOfRows_plucker (a b : Vec4) :
    pluckerResidual (bivectorOfRows a b) = 0 := by
  simp [pluckerResidual, bivectorOfRows, p12, p13, p14, p23, p24, p34, minor]
  ring

theorem encodeFactor_plucker (f : LiteralFactor) :
    pluckerResidual (encodeFactor f) = 0 := by
  exact bivectorOfRows_plucker (factorRows f).1 (factorRows f).2

theorem every_encoded_factor_is_plucker_valid (fs : List LiteralFactor) :
    ∀ chart ∈ encodeFactors fs, pluckerResidual chart.2 = 0 := by
  intro chart h
  simp only [encodeFactors, List.mem_map] at h
  rcases h with ⟨f, hf, rfl⟩
  exact encodeFactor_plucker f

end AshlynnNSIS.M311FactorEncoding
