# M-311 quadratic midpoint transition: formal theorem specification

Status: **mathematical proof specification; not yet Lean-kernel checked**.

This is a derived quadratic/Hamiltonian transition proposal. It is not represented as a recovered copy of the original Information-Lagrangian, SEB, or Newton Rotor equations. It pins down exact statements for a Lean implementation.

## 0. Types and definitions

Let n,m be natural numbers, B a real m-by-n matrix, and rho a positive real. Define

\[ K=B^TB+\rho I_n,\quad Q=\begin{pmatrix}K&0\\0&I_n\end{pmatrix},\quad J_K=\begin{pmatrix}0&I_n\\-K&0\end{pmatrix}. \]

For a real scalar mu, let A=mu J_K. For a real step size h, let tau=h/2, M=I_(2n)-tau A, and N=I_(2n)+tau A. When M is invertible, define R=M^(-1)N. Define E_Q(z)=1/2 z^TQz.

All matrices and vectors use exact real arithmetic; no floating-point approximation is part of these statements.

## 1. Gram-plus-ridge operator is symmetric positive definite

Theorem 'gram_ridge_pos_def'. If rho>0, then K is symmetric and positive definite.

Proof:
\[ K^T=(B^TB)^T+\rho I=B^TB+\rho I=K. \]
For every nonzero x in R^n,
\[ x^TKx=x^TB^TBx+\rho x^Tx=\|Bx\|_2^2+\rho\|x\|_2^2>0. \]
The final inequality follows from x nonzero and rho positive.

## 2. Coupled generator is Q-skew-adjoint

Theorem 'coupled_generator_q_skew'. If K^T=K, then A^TQ+QA=0.

Proof, by block multiplication:
\[ QJ_K=\begin{pmatrix}0&K\\-K&0\end{pmatrix},\quad J_K^TQ=\begin{pmatrix}0&-K\\K&0\end{pmatrix}. \]
Their sum is zero. Multiplication by scalar mu preserves the identity. This is the precise weighted Hamiltonian/skew-adjoint condition.

## 3. Midpoint left factor is invertible

Theorem 'midpoint_left_factor_invertible'. Suppose Q=Q^T is positive definite and A^TQ+QA=0. For every real tau, I-tau A is invertible.

Proof: Assume (I-tau A)x=0. Then x=tau Ax. Thus
\[ x^TQx=\tau x^TQAx. \]
Since A^TQ+QA=0 and Q=Q^T, QA is skew-symmetric. Over the reals, x^TQAx=0. Hence x^TQx=0. Positive definiteness implies x=0. Therefore the square linear map I-tau A is injective and hence bijective in finite dimension, so it is invertible. No restriction on the magnitude or sign of h is needed.

## 4. Implicit midpoint preserves Q-energy

Theorem 'midpoint_preserves_q_energy'. Under the hypotheses of Theorem 3, let R=(I-tau A)^(-1)(I+tau A). Then
\[ R^TQR=Q,\quad E_Q(Rz)=E_Q(z)\quad\text{for every }z. \]

Proof: Expand both sides and use the skew-adjoint identity:
\[ (I+\tau A)^TQ(I+\tau A)-(I-\tau A)^TQ(I-\tau A)=2\tau(A^TQ+QA)=0. \]
Write M=I-tau A, N=I+tau A, so N^TQN=M^TQM. Since R=M^(-1)N, multiplication on the left by (M^(-1))^T and on the right by M^(-1) gives R^TQR=Q. Multiplying by z^T and z, then dividing by two, gives energy preservation.

## Dependency graph

- Theorem 1 establishes K symmetric positive definite.
- Consequently Q=diag(K,I) is symmetric positive definite.
- Theorem 2 establishes the generator identity.
- Theorem 3 uses only positive definiteness of Q and the generator identity.
- Theorem 4 uses Theorems 2–3 and exact matrix algebra.

## Scope boundaries

These four results establish algebraic well-posedness and energy preservation for the proposed linear midpoint transition. They do not establish:
- that this transition is the historical/original M-311 population update;
- that it preserves or increases decoded Boolean diversity;
- strict Boolean violation-rank decrease or bounded-block progress;
- SAT/UNSAT decision, reachability, termination, or polynomial running time;
- any SHA-256d property or Bitcoin mining advantage.

A Lean implementation must prove the displayed statements in the pinned Lean 4.19.0/Mathlib environment without sorry, axiom, native_decide, or unproved theorem assumptions. This file is the exact proof target, not a claim that such a kernel run has already occurred.