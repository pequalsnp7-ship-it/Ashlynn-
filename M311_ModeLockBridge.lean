import Mathlib
import M311_ExactHarmonicPhase
import M311_Unified_State_Commuting_Bridge

/-!
# M-311 mode-lock and exact trajectory bridge

The first theorem is a general induction principle: a trajectory with a
proved fixed rational increment agrees exactly with phaseIter. The concrete
Run-41/Run-43 unified transition currently carries its frequency/Plücker
controller unchanged while evolving the Boolean population. Therefore its
controller-frequency trajectory has increment zero. This is the transition
actually defined in M311_Unified_State_Commuting_Bridge; this module does not
silently replace it with a nonzero oscillator update.
-/

namespace M311
namespace ModeLockBridge

open M311.ExactHarmonicPhase
open M311.Unified

/-- A step is mode-locked when its phase increment is exactly delta. -/
def LockedIncrementAt (phi : ℕ → ℚ) (delta : ℚ) (k : ℕ) : Prop :=
  phi (k + 1) = phi k + delta

/-- A trajectory with a locked increment at every preceding step is exactly
the rational arithmetic progression; no intermediate-state enumeration
or floating-point arithmetic is used. -/
theorem trajectory_eq_phaseIter_of_locked
    (phi : ℕ → ℚ) (delta : ℚ) :
    ∀ n : ℕ,
      (∀ k : ℕ, k < n → LockedIncrementAt phi delta k) →
      phi n = phaseIter n (phi 0) delta := by
  intro n
  induction n with
  | zero =>
      intro _
      simp [phaseIter]
  | succ n ih =>
      intro hLock
      have hPrev : phi n = phaseIter n (phi 0) delta := by
        apply ih
        intro k hk
        exact hLock k (Nat.lt_succ_of_lt hk)
      have hStep : phi (n + 1) = phi n + delta :=
        hLock n (Nat.lt_succ_self n)
      rw [hStep, hPrev]
      simp [phaseIter]
      push_cast
      ring

/-- Controller-frequency phase along the concrete unified transition. -/
def unifiedFrequencyPhase {n m : ℕ}
    (s : M311.Unified.M311State (n := n) (m := m)) :
    ℕ → ℚ :=
  fun t => (M311.Unified.iterateM311 s t).frequencyPlucker.controller.frequency

/-- The concrete unified transition carries the frequency/Plücker component
unchanged at each step. -/
theorem iterateM311_frequency_preserved {n m : ℕ}
    (s : M311.Unified.M311State (n := n) (m := m)) :
    ∀ t,
      (M311.Unified.iterateM311 s t).frequencyPlucker =
        s.frequencyPlucker := by
  intro t
  induction t with
  | zero => rfl
  | succ t ih =>
      simp [M311.Unified.iterateM311, M311.Unified.stepM311, ih]

/-- Exact mode-lock invariant for the currently implemented unified
transition: its controller frequency has zero per-step increment. -/
theorem unified_frequency_zero_locked {n m : ℕ}
    (s : M311.Unified.M311State (n := n) (m := m)) :
    ∀ k, LockedIncrementAt (unifiedFrequencyPhase s) 0 k := by
  intro k
  simp [LockedIncrementAt, unifiedFrequencyPhase,
    iterateM311_frequency_preserved]

/-- Consequently the controller frequency is constant for every horizon.
This is an exact theorem about the implemented transition, not a claim that
the transition already advances by the calibrated nonzero IHO phase. -/
theorem unified_frequency_long_horizon_exact {n m : ℕ}
    (s : M311.Unified.M311State (n := n) (m := m)) (N : ℕ) :
    unifiedFrequencyPhase s N =
      phaseIter N (unifiedFrequencyPhase s 0) 0 := by
  exact trajectory_eq_phaseIter_of_locked
    (unifiedFrequencyPhase s) 0 N
    (fun k _ => unified_frequency_zero_locked s k)

/-- General long-horizon prediction theorem: once a concrete transition
proves the same locked increment at every step, its N-step phase is exact. -/
theorem mode_locked_long_horizon_prediction
    (phi : ℕ → ℚ) (delta : ℚ) (N : ℕ)
    (hLock : ∀ k, k < N → LockedIncrementAt phi delta k) :
    phi N = phi 0 + (N : ℚ) * delta := by
  rw [trajectory_eq_phaseIter_of_locked phi delta N hLock]
  exact phaseIter_exact N (phi 0) delta

end ModeLockBridge
end M311
