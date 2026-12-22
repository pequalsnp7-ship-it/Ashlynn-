import M311_Cpp_IHO_Grassmannian_Correspondence

/-!
# Input-scalable M-311 geometry/controller bridge

A state carries one exact six-slot Pluecker frame per Boolean coordinate.
A supplied resonance direction updates the Boolean state and its geometric
frames, while the integer SEB/IHO controller advances one tick. This module
proves representation preservation and controller admissibility. It does not
prove how a universal resonance direction is derived or that it solves SAT.
-/

namespace M311
namespace Unified

open M311.Encoding
open M311.Geometry
open M311.Geometry.AssignmentCodec

/-- Coordinatewise XOR of a Boolean state with a direction vector. -/
def xorAssignment {n : ℕ} (a d : Fin n → Bool) : Fin n → Bool :=
  fun i => if d i then !(a i) else a i

/-- A scalable state with an exact, lossless per-bit Grassmannian encoding. -/
structure ScalableGeometricState (n : ℕ) where
  assignment : Fin n → Bool
  controller : FrequencyIHOCode
  verifierSignatureTick : ℕ
  verifierSignature_exact : verifierSignatureTick = 8935
  frames : AssignmentFrames n
  frames_exact : frames = encodeAssignment assignment
  controller_admissible : FrequencyIHOCodeAdmissible controller

/-- Apply a supplied resonance direction, rebuild the per-bit Pluecker
frames, and advance the integer IHO/SEB controller by one cycle. -/
def scalableResonanceStep {n : ℕ}
    (s : ScalableGeometricState n) (direction : Fin n → Bool) :
    ScalableGeometricState n where
  assignment := xorAssignment s.assignment direction
  controller := integerSEBStep s.controller
  verifierSignatureTick := s.verifierSignatureTick
  verifierSignature_exact := s.verifierSignature_exact
  frames := encodeAssignment (xorAssignment s.assignment direction)
  frames_exact := rfl
  controller_admissible := by
    simpa [integerSEBStep, FrequencyIHOCodeAdmissible] using
      s.controller_admissible

/-- Every valid scalable state decodes exactly to its original Boolean
assignment. -/
theorem scalableState_decode_exact {n : ℕ}
    (s : ScalableGeometricState n) :
    decodeAssignment s.frames = s.assignment := by
  rw [s.frames_exact]
  exact decodeAssignment_encodeAssignment s.assignment

/-- Every coordinate frame in a valid scalable state remains on the Klein
quadric. -/
theorem scalableState_all_frames_klein {n : ℕ}
    (s : ScalableGeometricState n) (i : Fin n) :
    KleinEquation (s.frames i) := by
  rw [s.frames_exact]
  exact encodeBit_klein (s.assignment i)

/-- A resonance-direction transition preserves exact Boolean decoding. -/
theorem scalableStep_decode_exact {n : ℕ}
    (s : ScalableGeometricState n) (direction : Fin n → Bool) :
    decodeAssignment (scalableResonanceStep s direction).frames =
      (scalableResonanceStep s direction).assignment := by
  exact scalableState_decode_exact (scalableResonanceStep s direction)

/-- A resonance-direction transition preserves the Klein relation in every
per-coordinate frame. -/
theorem scalableStep_all_frames_klein {n : ℕ}
    (s : ScalableGeometricState n) (direction : Fin n → Bool)
    (i : Fin n) :
    KleinEquation ((scalableResonanceStep s direction).frames i) := by
  exact scalableState_all_frames_klein (scalableResonanceStep s direction) i

/-- The IHO/SEB controller advances strictly on each coupled direction step. -/
theorem scalableStep_cycle_progress {n : ℕ}
    (s : ScalableGeometricState n) (direction : Fin n → Bool) :
    s.controller.cycle <
      (scalableResonanceStep s direction).controller.cycle := by
  exact integerSEBStep_strict_cycle s.controller

/-- The exact 0.8935 architecture-verifier signature is carried unchanged
through every scalable coupled transition, independently of the IHO band. -/
theorem scalableStep_verifier_signature_exact {n : ℕ}
    (s : ScalableGeometricState n) (direction : Fin n → Bool) :
    (scalableResonanceStep s direction).verifierSignatureTick = 8935 := by
  exact (scalableResonanceStep s direction).verifierSignature_exact

/-- The lossless representation stores exactly six integer slots per Boolean
coordinate, so its structural storage count is linear in input width. -/
def scalableFrameSlotCount (n : ℕ) : ℕ := 6 * n

theorem scalableFrameSlotCount_linear (n : ℕ) :
    scalableFrameSlotCount n = 6 * n := rfl

end Unified
end M311
