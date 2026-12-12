namespace LeanRef

/-- 2026/27 VAR protocol, section 2(e). Assumes VAR is in use.
This gates a correction before the kick, without deciding who touched last. -/
structure CornerCheck where
  competitionOptIn : Bool
  clearlyWrongAward : Bool
  immediateWithoutDelay : Bool
  alreadyTaken : Bool
  deriving Repr

def canCorrectCorner (c : CornerCheck) : Bool :=
  c.competitionOptIn && c.clearlyWrongAward && c.immediateWithoutDelay && !c.alreadyTaken

theorem cannot_reopen_corner (c : CornerCheck) (h : c.alreadyTaken = true) :
    canCorrectCorner c = false := by simp [canCorrectCorner, h]

theorem opt_in_required (c : CornerCheck) (h : canCorrectCorner c = true) :
    c.competitionOptIn = true := by
  simp [canCorrectCorner] at h
  exact h.1.1.1

end LeanRef
