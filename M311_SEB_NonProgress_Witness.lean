import M311_Bitcoin_Entry11_Frequency_IHO_SEB
import M311_Progress_Rank_Contract

/-!
# SEB non-progress witness

This file proves a limitation of the current SEB transition contract.
It does not refute a stronger, source-backed NSIS transition system. It
shows that the present contract admits an admissible stationary self-loop,
so monotone cycle order and admissibility alone cannot establish termination,
SAT reachability, or a polynomial runtime bound.
-/

namespace M311
namespace Bitcoin
namespace Entry11

/-- An admissible low-mode state at the specified Channel 37 start. -/
def stationaryAdmissibleState : FrequencyState :=
  { frequency := channelStart
    mode := .low
    multiplier := multiplierLow
    cycle := 0
    ihoIndex := ihoLower }

/-- The calibration point itself satisfies the declared entry constraints. -/
theorem stationary_state_admissible :
    EntryAdmissible stationaryAdmissibleState := by
  norm_num [EntryAdmissible, FrequencyAdmissible, IHOAdmissible,
    stationaryAdmissibleState, channelStart, multiplierLow,
    modeMultiplier, ihoLower, ihoUpper]

/-- The current SEB relation permits this state to transition to itself. -/
theorem stationary_state_is_seb_self_loop :
    SEBTransition stationaryAdmissibleState stationaryAdmissibleState := by
  norm_num [SEBTransition, FrequencyAdmissible, IHOAdmissible,
    stationaryAdmissibleState, channelStart, channelCrossing,
    multiplierLow, modeMultiplier, ihoLower, ihoUpper, nextMode]

/-- Therefore the current relation does not require strict cycle progress. -/
theorem current_seb_does_not_force_strict_progress :
    ∃ s : FrequencyState,
      EntryAdmissible s ∧ SEBTransition s s ∧ ¬ s.cycle < s.cycle := by
  refine ⟨stationaryAdmissibleState, stationary_state_admissible,
    stationary_state_is_seb_self_loop, ?_⟩
  exact Nat.lt_irrefl _

/--
A fixed point is compatible with every premise in the present SEB contract.
Any termination or SAT-reachability theorem must therefore use additional
transition rules or a separately proved progress invariant.
-/
theorem current_seb_contract_has_no_progress_guarantee :
    ∃ s : FrequencyState, EntryAdmissible s ∧
      SEBTransition s s ∧ s.cycle = 0 := by
  refine ⟨stationaryAdmissibleState, stationary_state_admissible,
    stationary_state_is_seb_self_loop, ?_⟩
  rfl


/--
No natural-valued rank can strictly decrease on every transition admitted
by the current SEB relation. The stationary witness is enough to refute
that global contract, independently of the chosen rank.
-/
theorem no_global_strict_progress_rank_for_current_seb :
    ¬ ∃ rank : M311.Complexity.Progress.Rank FrequencyState,
      M311.Complexity.Progress.StrictProgress rank SEBTransition := by
  rintro ⟨rank, hprogress⟩
  have hloop : SEBTransition stationaryAdmissibleState stationaryAdmissibleState :=
    stationary_state_is_seb_self_loop
  have hdecrease := hprogress hloop
  exact Nat.lt_irrefl _ hdecrease

end Entry11
end Bitcoin
end M311
