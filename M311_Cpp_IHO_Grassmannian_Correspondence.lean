import M311_Resonant_Plucker_IHO_Population
import M311_Lossless_Assignment_Grassmannian

/-!
# C++ / Lean correspondence boundary for the M-311 IHO–Grassmannian component

This module proves exact controller calibration and geometric invariants shared
with the C++ reference implementation. It does not claim that the C++ binary is
formally verified, nor that the present eight-bit projection solves arbitrary
SAT instances.
-/

namespace M311
namespace Encoding

open M311.Bitcoin.Entry11
open M311.Geometry
open M311.Complexity.SAT
open M311.Unified

/-- The C++ verifier tick is exactly the rational M-311 reference 1787/2000. -/
theorem cpp_verifier_signature_exact :
    (8935 : ℚ) / 10000 = (1787 : ℚ) / 2000 := by
  norm_num

/-- The C++ integer release threshold is exactly the SEB rational threshold. -/
theorem cpp_release_boundary_exact :
    (5887500 : ℚ) / 10000 = releaseThreshold := by
  norm_num [releaseThreshold, channelCrossing, hysteresis]

/-- The C++ integer controller's mode decision agrees with the rational SEB
specification, including equality at the release boundary. -/
theorem cpp_integer_mode_matches_SEB
    (mode : FrequencyMode) (tick : ℤ) :
    integerModeUpdate mode tick =
      nextMode mode ((tick : ℚ) / 10000) :=
  integerModeUpdate_matches_rational mode tick

/-- The integer SEB transition increments the cycle exactly once. -/
theorem cpp_cycle_increment_exact (s : FrequencyIHOCode) :
    (integerSEBStep s).cycle = s.cycle + 1 := rfl

/-- The eight-bit reference projection is decomposable and satisfies Klein. -/
theorem cpp_boolean_projection_klein (a : Assignment 8) :
    PluckerCodeKlein (assignmentPlucker a) :=
  boolean_projection_satisfies_klein a

/-- The C++ scalable codec's per-coordinate frame matches the Lean encoder
and decodes every finite Boolean assignment without loss. -/
theorem cpp_lossless_assignment_roundtrip {n : ℕ}
    (a : Fin n → Bool) :
    M311.Geometry.AssignmentCodec.decodeAssignment
      (M311.Geometry.AssignmentCodec.encodeAssignment a) = a :=
  M311.Geometry.AssignmentCodec.decodeAssignment_encodeAssignment a

/-- Every per-coordinate integer frame emitted by the scalable C++ codec
satisfies the exact Klein relation. -/
theorem cpp_lossless_frame_klein (b : Bool) :
    M311.Geometry.AssignmentCodec.KleinEquation
      (M311.Geometry.AssignmentCodec.encodeBit b) :=
  M311.Geometry.AssignmentCodec.encodeBit_klein b

/-- The six signed integer coordinates are exactly the C++ frame layout. -/
theorem cpp_lossless_frame_coordinates (b : Bool) :
    (M311.Geometry.AssignmentCodec.encodeBit b).p12 = 1 ∧
    (M311.Geometry.AssignmentCodec.encodeBit b).p13 =
      M311.Geometry.AssignmentCodec.bitInt b ∧
    (M311.Geometry.AssignmentCodec.encodeBit b).p14 = 0 ∧
    (M311.Geometry.AssignmentCodec.encodeBit b).p23 = -1 ∧
    (M311.Geometry.AssignmentCodec.encodeBit b).p24 =
      -M311.Geometry.AssignmentCodec.bitInt b ∧
    (M311.Geometry.AssignmentCodec.encodeBit b).p34 =
      -M311.Geometry.AssignmentCodec.bitInt b :=
  M311.Geometry.AssignmentCodec.encodeBit_coordinates b

end Encoding
end M311
