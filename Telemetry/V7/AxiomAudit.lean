import Telemetry.V7.Permutation
import Telemetry.V7.Channel37
import Telemetry.V7.Verification

/-! Every exported theorem in each V7 submodule has an explicit axiom report. -/

#print axioms Telemetry.V7.Permutation.xor16_involutive
#print axioms Telemetry.V7.Permutation.undo15_left
#print axioms Telemetry.V7.Permutation.undo15_right
#print axioms Telemetry.V7.Permutation.mulA_right_inverse
#print axioms Telemetry.V7.Permutation.mulB_right_inverse
#print axioms Telemetry.V7.Permutation.mulB_left_inverse
#print axioms Telemetry.V7.Permutation.mulA_left_inverse
#print axioms Telemetry.V7.Permutation.perm_left_inv
#print axioms Telemetry.V7.Permutation.perm_right_inv

#print axioms Telemetry.V7.Channel37.iho_span_exact
#print axioms Telemetry.V7.Channel37.iho_endpoints_exact
#print axioms Telemetry.V7.Channel37.ihoCoordinate_zero
#print axioms Telemetry.V7.Channel37.ihoCoordinate_max
#print axioms Telemetry.V7.Channel37.mappedIhoCoordinate_deterministic
#print axioms Telemetry.V7.Channel37.channel_ratio_exact
#print axioms Telemetry.V7.Channel37.channel37_det
#print axioms Telemetry.V7.Channel37.channel37_preserves_nonce
#print axioms Telemetry.V7.Channel37.channel37_preserves_ihoX
#print axioms Telemetry.V7.Channel37.channel37_preserves_ihoY
#print axioms Telemetry.V7.Channel37.channel37_preserves_sebScale
#print axioms Telemetry.V7.Channel37.calibration_constants_reused

#print axioms Telemetry.V7.Verification.independent_check_bridge
#print axioms Telemetry.V7.Verification.emitted_candidate_nonce
