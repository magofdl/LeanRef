import LeanRef.Shootout
import LeanRef.Match
import LeanRef.Restarts
namespace LeanRef
open Lean

-- @8.1 Coin toss winner chooses kick-off or direction.
def opening (winnerChoseKickoff : Bool) (secondHalf : Bool) : String :=
  if winnerChoseKickoff != secondHalf then "tossWinner" else "otherTeam"

-- @8.1 Conditions before the kick. Opponent distance measured from the ball.
def kickoff (positionsCorrect : Bool) (opponentCm : Nat) (centreStationary : Bool) (signal : Bool) : String :=
  if positionsCorrect ∧ opponentCm ≥ 915 ∧ centreStationary ∧ signal then "ready" else "correctBeforeKick"

-- @8.2 Recipient of a dropped ball at a stoppage.
def dropRecipient (insideArea : Bool) (possessionIdentifiable : Bool) : String :=
  if insideArea then "defendingKeeper" else if possessionIdentifiable then "expectedPossession" else "lastTouch"

-- @8.2 Check early contact and a ball leaving without touching any player.
def dropped (earlyTouch : Bool) (leftUntouched : Bool) : String :=
  if earlyTouch || leftUntouched then "dropAgain" else "normalPlay"

-- @9.1,9.2 Contact with a match official on the field, before any other stoppage.
def refereeContact (possessionChanged : Bool) (promisingAttack : Bool) (directGoal : Bool) : String :=
  if possessionChanged || promisingAttack || directGoal then "dropBall" else "playOn"

-- @9.1,9.2 Ordinary boundary crossing without official contact.
def liveBall (whollyAcross : Bool) (stopped : Bool) : String :=
  if whollyAcross || stopped then "outOfPlay" else "inPlay"

-- @9.2 Non-playing team member touches a departing live ball without unfair intent.
def departingBall (clearlyLeaving : Bool) (unfairIntent : Bool) : String :=
  if clearlyLeaving && !unfairIntent then "indirectFreeKickNoCard" else "assessInterference"

-- @10.1 Open play, no prior whistle, no direct restart or official contact.
def goal (whollyAcross : Bool) (betweenPostsBelowBar : Bool) (attackingOffence : Bool) (keeperThrow : Bool) : String :=
  if !whollyAcross || !betweenPostsBelowBar then "noGoal"
  else if attackingOffence then "disallowForOffence" else if keeperThrow then "goalKick" else "goal"

-- @10.2 Compare final scores before any tie-breaking procedure.
def result (homeGoals : Nat) (awayGoals : Nat) : String :=
  if homeGoals > awayGoals then "home" else if awayGoals > homeGoals then "away" else "draw"

-- @10.3 Alternating counted kicks, first team starts. Reject scores with no legal history.
def shootout (firstTaken : Nat) (secondTaken : Nat) (firstGoals : Nat) (secondGoals : Nat) : String :=
  if ¬ Shootout.Valid firstTaken secondTaken firstGoals secondGoals then "invalid"
  else if firstTaken ≤ 5 then
    if firstGoals > secondGoals + (5 - secondTaken) then "first"
    else if secondGoals > firstGoals + (5 - firstTaken) then "second" else "continue"
  else if firstTaken ≠ secondTaken ∨ firstGoals = secondGoals then "continue"
  else if firstGoals > secondGoals then "first" else "second"

theorem shootout_accepted_iff (a b x y : Nat) :
    shootout a b x y ≠ "invalid" ↔ Shootout.History a b x y := by
  rw [Shootout.reachable_iff]
  unfold shootout
  split <;> simp_all
  (repeat' split) <;> decide

-- @11.1,11.2,11.3,11.4 Position at the relevant teammate touch, measured in signed centimetres.
def offside (attacker : Int) (ball : Int) (secondLastOpponent : Int) (source : Source) (involvement : Involvement) : String :=
  match assess ⟨attacker, ball, secondLastOpponent, source, involvement⟩ with
  | .directRestart => "directRestart"
  | .onside => "onside"
  | .inactive => "inactive"
  | .opponentPlay => "opponentPlay"
  | .offence => "indirectFreeKick"

-- @11.2,11.4 Foul on a player previously in an offside position. Assess discipline independently.
def foulSequence (offsideOffenceFirst : Bool) : String :=
  if offsideOffenceFirst then "indirectFreeKickForOffside" else "penaliseFoul"

inductive Severity where
  | careless | reckless | excessive
  deriving FromJson, ToJson, DecidableEq

inductive Threat where
  | ordinary | promising | obvious
  deriving FromJson, ToJson, DecidableEq

inductive Conduct where
  | challenge | deliberateHand | otherHand | holding
  deriving FromJson, ToJson, DecidableEq

inductive Benefit where
  | stopped | advantage | scored
  deriving FromJson, ToJson, DecidableEq

inductive Card where
  | none | yellow | red
  deriving DecidableEq, Repr

def forceCard : Severity → Card
  | .careless => .none
  | .reckless => .yellow
  | .excessive => .red

def tacticalCard (threat : Threat) (conduct : Conduct) (area : Bool) (benefit : Benefit) : Card :=
  let mitigation := area && (conduct == .challenge || conduct == .otherHand)
  match threat, benefit with
  | .ordinary, _ | _, .scored | .promising, .advantage => .none
  | .obvious, .advantage => .yellow
  | .promising, .stopped => if mitigation then .none else .yellow
  | .obvious, .stopped => if mitigation then .yellow else .red

def strongest : Card → Card → Card
  | .red, _ | _, .red => .red
  | .yellow, _ | _, .yellow => .yellow
  | _, _ => .none

def Card.label (c : Card) (booked : Bool) : String :=
  match c with
  | .red => "red"
  | .yellow => if booked then "secondYellowRed" else "yellow"
  | .none => "noCard"

-- @12.1,12.4,12.5 On-field direct-free-kick offence against an opponent, ball in play.
def foul (ownArea : Bool) (benefit : Benefit) : String :=
  match benefit with
  | .scored => "goal"
  | .advantage => "playOn"
  | .stopped => if ownArea then "penalty" else "directFreeKick"

-- @12.4 Combine tactical and independent physical sanctions for one offence. Use careless for no force sanction.
def sanction (threat : Threat) (conduct : Conduct) (ownArea : Bool) (benefit : Benefit) (severity : Severity) (booked : Bool) : String :=
  (strongest (forceCard severity) (tacticalCard threat conduct ownArea benefit)).label booked

-- @12.1 Outfield hand contact. Immediate scoring refers to the same player.
def handball (deliberate : Bool) (unnaturallyBigger : Bool) (scoresDirectlyOrImmediately : Bool) : String :=
  if deliberate || unnaturallyBigger || scoresDirectlyOrImmediately then "offence" else "noOffence"

-- @12.1,12.2 Dangerous play against an opponent during live play.
def dangerousPlay (contact : Bool) (ownArea : Bool) : String :=
  if contact then foul ownArea .stopped else "indirectFreeKick"

-- @12.2 Keeper handling inside own area. Clearance exception applies to a teammate kick or throw.
def keeperHandling (retouchAfterRelease : Bool) (deliberateKickOrDirectThrow : Bool) (clearanceAttempt : Bool) : String :=
  if retouchAfterRelease || (deliberateKickOrDirectThrow && !clearanceAttempt) then "indirectFreeKick" else "allowed"

-- @12.3,17.1 Continuous goalkeeper hand control in own area from the referee's assessment.
def keeperClock (elapsedMs : Nat) : String :=
  if elapsedMs > 8000 then "corner" else "withinLimit"

-- @12.5 Misconduct when the ball was already out of play.
def deadBall (misconduct : Bool) : String :=
  if misconduct then "retainRestartAssessDiscipline" else "retainRestart"

inductive Kick where
  | kickoff | direct | indirect | drop | throwIn | goalKick | corner
  deriving FromJson, ToJson, DecidableEq

def Entry.label : Entry → String
  | .goal => "goal"
  | .goalKick => "goalKick"
  | .corner => "corner"

-- @8.1,8.2,13.1,15.1,16.1,17.1 Direct entry. For an indirect kick into the opponents’ goal, specify armRaised. Drop assumes one player touch.
def entry (kick : Kick) (ownGoal : Bool) (armRaised : Option Bool := none) : String :=
  match kick with
  | .throwIn => (directEntry .throwIn ownGoal).label
  | .goalKick => (directEntry .goalKick ownGoal).label
  | .corner => (directEntry .corner ownGoal).label
  | .indirect =>
    if ownGoal then "corner" else
      match armRaised with
      | none => "signalRequired"
      | some true => "goalKick"
      | some false => "retake"
  | .drop => if ownGoal then "corner" else "goalKick"
  | .direct | .kickoff => if ownGoal then "corner" else "goal"

-- @13.1 Indirect free kick enters the opponents' goal without a further touch.
def indirectSignal (armRaised : Bool) : String :=
  entry .indirect false (some armRaised)

theorem indirect_signal_agrees (signal : Bool) :
    indirectSignal signal = entry .indirect false (some signal) := rfl

theorem indirect_signal_outcomes (signal : Option Bool) :
    entry .indirect false signal = "retake" ↔ signal = some false := by
  cases signal with
  | none => decide
  | some b => cases b <;> decide

-- @13.2,13.3 Attacker proximity to a defensive wall when a free kick is taken.
def wall (defenders : Nat) (attackerCm : Nat) : String :=
  if defenders ≥ 3 ∧ attackerCm < 100 then "indirectFreeKick" else "noWallOffence"

-- @13.3 Opponent within the required distance at a free kick, no advantage.
def encroachment (quickKick : Bool) (deliberatelyPrevented : Bool) : String :=
  if deliberatelyPrevented then "cautionDelay" else if quickKick then "playOn" else "retake"

-- @8.1,13.3,14.2,15.2,16.2,17.2 Separate second touch before any other player, excluding immediate accidental penalty contact.
def secondTouch (handOffence : Bool) (ownArea : Bool) (keeper : Bool) : String :=
  if !handOffence || (ownArea && keeper) then "indirectFreeKick" else foul ownArea .stopped

theorem tied_score (n : Nat) : result n n = "draw" := by simp [result]
theorem no_own_goal (k : Kick) (signal : Option Bool) : entry k true signal = "corner" := by cases k <;> rfl
theorem red_survives_advantage (t : Threat) (c : Conduct) (a b : Bool) (v : Benefit) :
    sanction t c a v .excessive b = "red" := by
  unfold sanction
  cases tacticalCard t c a v <;> rfl
theorem goal_removes_tactical_only (t : Threat) (c : Conduct) (a : Bool) :
    tacticalCard t c a .scored = .none := by cases t <;> rfl
theorem eight_seconds (n : Nat) : keeperClock n = "corner" ↔ 8000 < n := by
  unfold keeperClock
  split <;> simp_all
theorem advantage_goal (a : Bool) : foul a .scored = "goal" := rfl

end LeanRef
