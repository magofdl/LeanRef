namespace LeanRef

inductive Team where
  | home | away
  deriving Repr, DecidableEq

def Team.other : Team → Team
  | .home => .away
  | .away => .home

inductive Restart where
  | throwIn | corner | goalKick
  deriving Repr, DecidableEq

/-- Whole ball over a line, no goal, no prior stoppage or other offence.
For a goal line, identify the team defending that end. -/
inductive ExitLine where
  | touch
  | goal (defending : Team)

def restart (line : ExitLine) (last : Team) : Restart × Team :=
  match line with
  | .touch => (.throwIn, last.other)
  | .goal defending =>
    if last = defending then (.corner, defending.other) else (.goalKick, defending)

theorem possession_changes (line : ExitLine) (last : Team) :
    (restart line last).2 ≠ last := by
  cases line with
  | touch => cases last <;> decide
  | goal defending => cases defending <;> cases last <;> decide

inductive Entry where
  | goal | goalKick | corner
  deriving Repr, DecidableEq

/-- A valid restart goes straight into goal without a second touch. -/
def directEntry (kind : Restart) (ownGoal : Bool) : Entry :=
  if ownGoal then .corner else
  match kind with
  | .throwIn => .goalKick
  | .corner | .goalKick => .goal

theorem no_direct_throw_goal (own : Bool) : directEntry .throwIn own ≠ .goal := by
  cases own <;> decide

theorem own_entry (r : Restart) : directEntry r true = .corner := rfl

end LeanRef
