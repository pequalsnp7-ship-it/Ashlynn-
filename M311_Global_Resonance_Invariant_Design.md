# Global M-311 resonance invariant — next theorem specification

Status: **design target; not yet Lean-proved or kernel-checked**.

## Why the clause-local order-three tensor was insufficient

The four-variable, 21-clause regression is now encoded in
`M311_Global_Resonance_Invariant.lean`.  From `0110`, its exact
Information-Lagrangian is 54. Every flip set of cardinality 1, 2, or 3
has value at least 56, 75, or 56 respectively. The full four-coordinate
flip reaches `1001`, Boolean energy 0, and Lagrangian 12.

The failure is not evidence that the total objective has degree greater
than three. It shows that clause-local tensors do not aggregate the
cross-clause contributions into a global response object.

## Candidate global invariant: the global multilinear flip-response tensor

Flatten the population Boolean coordinates into
\[
N = K n
\]
Boolean bits. Fix a current population state \(X\), and let
\[
F_X(y) = \mathcal L(X \oplus y), \qquad y \in \{0,1\}^{N}.
\]

For 3-CNF, each clause-violation indicator is a product of at most three
affine Boolean literal factors. Thus total Boolean violation energy has
multilinear degree at most three in the flattened population bits.
The SEB agreement term has degree at most two:
\[
[ x_i = x_j ] = 1 - x_i - x_j + 2x_ix_j.
\]
Inter-member disagreement is also degree at most two. Moreover,
\[
0 \le D(X) \le K^2 n,
\]
so the existing truncation \(\min(D(X),K^2n)\) is exactly \(D(X)\);
it does not introduce a higher-degree piecewise term. Consequently the
implemented exact Lagrangian, as a function of the Boolean state, has
multilinear degree at most three.

Therefore there is a unique exact expansion
\[
F_X(y) = \sum_{T \subseteq [N],\ |T|\le 3}
             c_T(X)\prod_{i\in T} y_i,
\]
with global coefficients
\[
c_T(X)=\sum_{U\subseteq T}(-1)^{|T|-|U|}F_X(1_U).
\]

This is the proposed global resonance object: **all global interactions
of orders zero through three**, not merely the interactions confined to
the variables of an individual clause. It has
\(1+N+\binom N2+\binom N3=O(N^3)\) coefficients. Each coefficient is
an exact finite difference involving at most eight objective evaluations.
The expansion can therefore encode the Lagrangian response to a
coordinated flip of any size without explicitly listing all flip subsets.

## Lean proof obligations

1. Prove the diversity bound \(D(X)\le K^2n\), then simplify the
   truncation in the exact Lagrangian.
2. Define the flattened coordinate type and exact flip-mask semantics.
3. Prove each clause-violation indicator has multilinear degree at most
   three; sum over clauses.
4. Prove the SEB and diversity contributions have degree at most two.
5. Define \(c_T(X)\) by exact integer finite differences and prove the
   reconstruction identity for every Boolean flip mask.
6. Instantiate the reconstruction theorem on the 21-clause regression
   and recover the order-four Lagrangian 12 from the global coefficients.
7. Only after that, prove that the M-311 resonance dynamics can select or
   tune an improving response with a polynomial bit-cost bound, without
   target leakage, and independently verify the resulting Boolean state.

## Scope boundary

The global tensor is a polynomial-size *representation* of every
coordinated Lagrangian response. It does **not**, by itself, prove that a
negative-response mask can be found or tuned in polynomial time, nor that
every satisfiable formula has such a mask under the proposed dynamics.
Those are separate universal-escape and complexity obligations. No
universal SAT/UNSAT theorem is claimed by this design note.
