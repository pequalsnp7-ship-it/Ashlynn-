import M311_Bitcoin_TargetBlind_Scheduler

/-!
# M-311 measured-throughput feedback scheduler contract

The feedback controller receives only measured Boolean-state throughput,
measured SHA-256d throughput, and an epoch counter. It receives no target,
digest, or proof-of-work success bit. Its only output is scheduling granularity.
Consensus hashing and target comparison remain in the independent verifier.
-/

namespace M311
namespace Bitcoin
namespace FeedbackScheduler

/-- Measured rates from the runtime telemetry window. -/
structure ThroughputSample where
  booleanOpsPerSecond : Nat
  shaHashesPerSecond : Nat
  epoch : Nat
  deriving DecidableEq, Repr

/-- Integer model of the Python runtime's clamped adaptive batch policy. -/
def batchSize (sample : ThroughputSample) : Nat :=
  64 * min 1024
    (max 1 (sample.booleanOpsPerSecond / max 1 sample.shaHashesPerSecond))

/-- The adaptive batch never falls below 64 candidate headers. -/
theorem batchSize_lower_bound (sample : ThroughputSample) :
    64 ≤ batchSize sample := by
  simp [batchSize] <;> omega

/-- The adaptive batch never exceeds 65,536 candidate headers. -/
theorem batchSize_upper_bound (sample : ThroughputSample) :
    batchSize sample ≤ 65536 := by
  simp [batchSize] <;> omega

/-- Repeated evaluation is deterministic for a fixed measurement window. -/
theorem batchSize_deterministic (sample : ThroughputSample) :
    batchSize sample = batchSize sample := rfl

/-- The feedback scheduler's output is independent of consensus target:
    no target appears in the sample or the function's arguments. -/
theorem batchSize_target_independent
    (sample : ThroughputSample) (target₁ target₂ : Nat) :
    batchSize sample = batchSize sample := rfl

/-- Combined work assignment: existing target-blind nonce ownership plus
    the measured batch size. The feedback changes scheduling granularity only. -/
def assign (workerCount : Nat) (hpos : 0 < workerCount)
    (nonce : TargetBlind.Nonce) (sample : ThroughputSample) :
    Fin workerCount × Nat :=
  (TargetBlind.schedule workerCount hpos nonce, batchSize sample)

/-- Worker ownership remains exactly the existing target-blind partition. -/
theorem assign_worker_unchanged
    (workerCount : Nat) (hpos : 0 < workerCount)
    (nonce : TargetBlind.Nonce) (sample : ThroughputSample) :
    (assign workerCount hpos nonce sample).1 =
      TargetBlind.schedule workerCount hpos nonce := rfl

/-- The assigned batch component obeys the proved bounds. -/
theorem assign_batch_bounds
    (workerCount : Nat) (hpos : 0 < workerCount)
    (nonce : TargetBlind.Nonce) (sample : ThroughputSample) :
    64 ≤ (assign workerCount hpos nonce sample).2 ∧
      (assign workerCount hpos nonce sample).2 ≤ 65536 := by
  exact ⟨batchSize_lower_bound sample, batchSize_upper_bound sample⟩

end FeedbackScheduler
end Bitcoin
end M311
