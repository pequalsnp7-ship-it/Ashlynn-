import Std
import Ashlynn_NSIS_Verifier_Boundary

/-!
Ashlynn NSIS / M-311 — exact-source DIMACS boundary.

This module is deliberately limited to the input/verifier boundary.  It does
not implement candidate generation, ranking, M-311 dynamics, or an UNSAT
procedure.  In particular it imports no hash, target, or gradient machinery.

The parser consumes the original DIMACS text as a String and retains that
exact String in a source-indexed result.  It does not canonicalize, hash, sort,
or deduplicate clauses.  Comments and whitespace are lexical only.  Clause
terminators are significant: a `0` with no pending literals creates an empty
clause; no body tokens with a declared count of zero creates the empty CNF.
-/

namespace AshlynnNSIS.DIMACS

open AshlynnNSIS

/-- DIMACS whitespace within a line. Newlines are split separately. -/
def isWhitespace : Char → Bool
  | ' '  => true
  | '\t' => true
  | '\r' => true
  | _    => false

/-- Split a character stream at LF while retaining every other character. -/
def splitLinesAux : List Char → List Char → List (List Char)
  | [], current => [current.reverse]
  | '\n' :: rest, current => current.reverse :: splitLinesAux rest []
  | c :: rest, current => splitLinesAux rest (c :: current)

def splitLines (s : String) : List (List Char) :=
  splitLinesAux s.toList []

/-- Remove leading horizontal/CR whitespace for comment-line recognition. -/
def dropWhitespace : List Char → List Char
  | [] => []
  | c :: cs => if isWhitespace c then dropWhitespace cs else c :: cs

/-- DIMACS comment lines begin with `c` as the first non-whitespace char. -/
def isCommentLine (line : List Char) : Bool :=
  match dropWhitespace line with
  | 'c' :: _ => true
  | _ => false

/-- Split one non-comment line into whitespace-separated character tokens. -/
def splitWordsAux : List Char → List Char → List (List Char)
  | [], [] => []
  | [], current => [current.reverse]
  | c :: rest, current =>
      if isWhitespace c then
        if current.isEmpty then splitWordsAux rest []
        else current.reverse :: splitWordsAux rest []
      else
        splitWordsAux rest (c :: current)

def splitWords (line : List Char) : List (List Char) :=
  splitWordsAux line []

/-- Nonblank, noncomment lines, preserving their order and token spelling. -/
def collectTokenLines : List (List Char) → List (List (List Char))
  | [] => []
  | line :: rest =>
      if isCommentLine line then
        collectTokenLines rest
      else
        let words := splitWords line
        if words.isEmpty then collectTokenLines rest
        else words :: collectTokenLines rest

def dimacsTokenLines (raw : String) : List (List (List Char)) :=
  collectTokenLines (splitLines raw)

/-- Decimal digit decoder. -/
def digitValue : Char → Option Nat
  | '0' => some 0
  | '1' => some 1
  | '2' => some 2
  | '3' => some 3
  | '4' => some 4
  | '5' => some 5
  | '6' => some 6
  | '7' => some 7
  | '8' => some 8
  | '9' => some 9
  | _ => none

/-- Parse a nonempty unsigned decimal token, rejecting every nondigit. -/
def parseNatToken : List Char → Option Nat
  | [] => none
  | cs =>
      cs.foldl
        (fun acc c => do
          let n ← acc
          let d ← digitValue c
          pure (10 * n + d))
        (some 0)

structure SignedToken where
  negative : Bool
  magnitude : Nat
  deriving DecidableEq, Repr

/-- Parse a signed decimal literal token; the empty token is rejected. -/
def parseSignedToken : List Char → Option SignedToken
  | [] => none
  | '-' :: ds => (parseNatToken ds).map fun n =>
      { negative := true, magnitude := n }
  | '+' :: ds => (parseNatToken ds).map fun n =>
      { negative := false, magnitude := n }
  | cs => (parseNatToken cs).map fun n =>
      { negative := false, magnitude := n }

/-- A finite literal is indexed by the declared variable bound. -/
abbrev FiniteLit (n : Nat) := Fin n × Bool
abbrev FiniteClause (n : Nat) := List (FiniteLit n)
abbrev FiniteCNF (n : Nat) := List (FiniteClause n)

/-- Convert a nonzero one-based DIMACS literal into a bounded zero-based literal. -/
def decodeFiniteLiteral (n : Nat) (t : SignedToken) : Option (FiniteLit n) :=
  match t.magnitude with
  | 0 => none
  | k + 1 =>
      if h : k + 1 ≤ n then
        some (⟨⟨k, Nat.lt_of_succ_le h⟩, !t.negative⟩)
      else
        none

/--
Scan clause-body tokens. `current` and `acc` are reverse accumulators.
Every zero closes a clause, including an empty clause. A nonzero literal is
accepted only if its one-based variable index is at most `n`. An unfinished
clause at end-of-input is rejected.
-/
def scanClauses (n : Nat) :
    List (List Char) → FiniteClause n → FiniteCNF n → Option (FiniteCNF n)
  | [], current, acc =>
      if current.isEmpty then some acc.reverse else none
  | token :: rest, current, acc =>
      match parseSignedToken token with
      | none => none
      | some t =>
          if t.magnitude = 0 then
            if t.negative then none
            else scanClauses n rest [] (current.reverse :: acc)
          else
            match decodeFiniteLiteral n t with
            | none => none
            | some lit => scanClauses n rest (lit :: current) acc

structure CoreParseResult where
  variableCount : Nat
  declaredClauseCount : Nat
  clauses : FiniteCNF variableCount
  clauseCount_exact : clauses.length = declaredClauseCount

/--
The core DIMACS parser. The header must be the first meaningful line and must
contain exactly `p cnf n m`. Clause data may span any number of following
lines. It preserves clause order, literal order, duplicates, tautologies, and
empty clauses.
-/
def parseDimacsCore (raw : String) : Option CoreParseResult :=
  match dimacsTokenLines raw with
  | [] => none
  | header :: bodyLines =>
      match header with
      | [p, cnf, nToken, mToken] =>
          if p = ['p'] ∧ cnf = ['c', 'n', 'f'] then
            match parseNatToken nToken, parseNatToken mToken with
            | some n, some m =>
                match scanClauses n bodyLines.flatten [] [] with
                | some clauses =>
                    if hcount : clauses.length = m then
                      some {
                        variableCount := n
                        declaredClauseCount := m
                        clauses := clauses
                        clauseCount_exact := hcount
                      }
                    else none
                | none => none
            | _, _ => none
          else none
      | _ => none

/--
A successful parse is indexed by the exact original input String. The
certificate fields make the source binding and the core parse equation
available to every downstream theorem.
-/
structure ParsedDimacs (raw : String) where
  core : CoreParseResult
  sourceText : String
  source_exact : sourceText = raw
  parse_exact : parseDimacsCore raw = some core

def parseDimacs (raw : String) : Option (ParsedDimacs raw) :=
  match h : parseDimacsCore raw with
  | none => none
  | some core =>
      some {
        core := core
        sourceText := raw
        source_exact := rfl
        parse_exact := h
      }

theorem parseDimacs_source_exact (raw : String) (p : ParsedDimacs raw) :
    p.sourceText = raw := p.source_exact

theorem parseDimacs_core_exact (raw : String) (p : ParsedDimacs raw) :
    parseDimacsCore raw = some p.core := p.parse_exact

theorem parseDimacs_declared_count (raw : String) (p : ParsedDimacs raw) :
    p.core.clauses.length = p.core.declaredClauseCount :=
  p.core.clauseCount_exact

/-- Finite assignments have exactly the declared variable domain. -/
abbrev FiniteAssignment (n : Nat) := Fin n → Bool

/-- Extend a finite assignment only for compatibility with the general verifier. -/
def extendFiniteAssignment {n : Nat} (a : FiniteAssignment n) : Assignment :=
  fun i => if h : i < n then a ⟨i, h⟩ else false

theorem extendFiniteAssignment_onFin {n : Nat} (a : FiniteAssignment n)
    (i : Fin n) : extendFiniteAssignment a i.val = a i := by
  simp [extendFiniteAssignment]

/-- Convert bounded parser literals to the independent general-CNF AST. -/
def toGeneralLiteral {n : Nat} (l : FiniteLit n) : Lit :=
  (l.1.val, l.2)

theorem toGeneralLiteral_index_bound {n : Nat} (l : FiniteLit n) :
    (toGeneralLiteral l).1 < n := l.1.isLt

def toGeneralClause {n : Nat} (c : FiniteClause n) : Clause :=
  c.map toGeneralLiteral

def toGeneralCNF {n : Nat} (φ : FiniteCNF n) : CNF :=
  φ.map toGeneralClause

/-- Independent Boolean verifier over the exact successfully parsed input. -/
def verifyParsed {raw : String} (p : ParsedDimacs raw)
    (a : FiniteAssignment p.core.variableCount) : Bool :=
  verifyAssignment (toGeneralCNF p.core.clauses) (extendFiniteAssignment a)

/-- The parsed-input verifier is exactly the general-CNF verifier semantics. -/
theorem verifyParsed_iff {raw : String} (p : ParsedDimacs raw)
    (a : FiniteAssignment p.core.variableCount) :
    verifyParsed p a = true ↔
      FormulaSat (extendFiniteAssignment a) (toGeneralCNF p.core.clauses) := by
  exact verifyAssignment_iff _ _

/-- Every accepted parsed-input candidate satisfies every parsed source clause. -/
theorem acceptedParsedWitness_sound {raw : String} (p : ParsedDimacs raw)
    (a : FiniteAssignment p.core.variableCount)
    (h : verifyParsed p a = true) :
    FormulaSat (extendFiniteAssignment a) (toGeneralCNF p.core.clauses) :=
  (verifyParsed_iff p a).mp h

end AshlynnNSIS.DIMACS
