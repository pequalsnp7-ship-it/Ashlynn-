import Mathlib

namespace M311.TopoGate

/-- Exact rational alignment threshold `0.8935 = 1787 / 2000`. -/
def hTopo : ℚ := 1787 / 2000

/-- Verifier/alignment check on a rational telemetry or alignment ratio `r`. -/
def passesTopoGate (r : ℚ) : Prop :=
  hTopo ≤ r

instance (r : ℚ) : Decidable (passesTopoGate r) := by
  unfold passesTopoGate
  infer_instance

theorem hTopo_value : hTopo = (1787 : ℚ) / 2000 := by
  rfl

theorem hTopo_pos : (0 : ℚ) < hTopo := by
  unfold hTopo
  norm_num

theorem hTopo_lt_one : hTopo < 1 := by
  unfold hTopo
  norm_num

end M311.TopoGate
