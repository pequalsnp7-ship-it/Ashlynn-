import M311_SEB_NonProgress_Witness
import M311_Progress_Rank_Contract

/-!
# Direct obstruction: the current SEB relation has no strict natural rank

This is a kernel-checkable consequence of the exact controller relation and
its stationary witness. It does not claim that a future strengthened,
authoritative NSIS transition is impossible; it rules out proving strict
descent for the current SEBTransition relation as written.
-/

namespace M311
namespace Complexity
namespace Progress

open M311.Bitcoin.Entry11

/-- No natural-valued rank can strictly decrease on every current SEB step:
the admissible Channel-37 start state is an allowed self-loop. -/
theorem no_strict_nat_rank_for_current_seb :
    ¬ ∃ rank : Rank FrequencyState,
      StrictProgress rank SEBTransition := by
  rintro ⟨rank, hprogress⟩
  exact Nat.lt_irrefl (rank stationaryAdmissibleState)
    (hprogress stationary_state_is_seb_self_loop)

end Progress
end Complexity
end M311
