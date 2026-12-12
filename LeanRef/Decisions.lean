import LeanRef.Play
import LeanRef.VAR
namespace LeanRef
open Lean

inductive PenaltyFault where
  | clean | accidentalDouble | attacker | defender | both | backwards | feint
  | wrongKicker | keeperAndKicker | keeperEffective | keeperIneffective
  deriving FromJson, ToJson, DecidableEq

-- @14.1 Pre-kick positioning. Classify impact of any violations separately.
def penaltySetup (markAndFrameReady : Bool) (keeperPosition : Bool) (othersCorrect : Bool) (distanceCm : Nat) : String :=
  if markAndFrameReady ∧ keeperPosition ∧ othersCorrect ∧ distanceCm ≥ 915 then "ready" else "correctBeforeKick"

-- @14.2,14.3 In-match kick. Only penalised encroachment counts. Effective keeper fault means save or clear impact.
def penalty (fault : PenaltyFault) (scored : Bool) : String :=
  match fault with
  | .clean | .keeperIneffective => if scored then "goal" else "normalOutcome"
  | .accidentalDouble | .attacker => if scored then "retake" else "indirectFreeKick"
  | .defender | .keeperEffective => if scored then "goal" else "retake"
  | .both => "retake"
  | .backwards | .feint | .wrongKicker | .keeperAndKicker => "indirectFreeKick"

-- @14.2 Individual kick-specific discipline. Prior keeper offence refers to this match.
def penaltyDiscipline (fault : PenaltyFault) (scored : Bool) (priorKeeperOffence : Bool) : String :=
  match fault with
  | .wrongKicker | .feint | .keeperAndKicker => "cautionKicker"
  | .keeperEffective =>
    if scored then "none" else if priorKeeperOffence then "cautionKeeper" else "warnKeeper"
  | _ => "none"

-- @10.3,14.2 Immediate accidental double contact by the kicker in a shoot-out.
def shootoutDouble (scored : Bool) : String :=
  if scored then "retake" else "miss"

-- @15.1,15.2 Delivery includes facing the pitch and correct position of both feet and hands.
def throwDelivery (correctForm : Bool) (groundBeforeEntry : Bool) : String :=
  if !correctForm then "opponentThrow" else if groundBeforeEntry then "retake" else "inPlay"

-- @15.2 Opponent unfairly distracts or impedes the thrower.
def impedeThrow (taken : Bool) : String :=
  if taken then "cautionIndirectFreeKick" else "caution"

-- @16.1,16.2 Opponent present without time to leave is excused unless interfering before the ball is live.
def goalKickProcedure (stationaryInGoalArea : Bool) (opponentViolation : Bool) (clearlyMoved : Bool) : String :=
  if !stationaryInGoalArea || opponentViolation then "retake" else if clearlyMoved then "inPlay" else "notInPlay"

-- @17.1,17.2 Normal corner without a quick restart exception. No need to leave the arc.
def cornerProcedure (stationaryInArc : Bool) (flagMoved : Bool) (opponentCm : Nat) (clearlyMoved : Bool) : String :=
  if !stationaryInArc || flagMoved || opponentCm < 915 then "retake" else if clearlyMoved then "inPlay" else "notInPlay"

-- @15.2,16.2,17.1 Clock starts at the referee's signal for unfair delay. Ball still out of play.
def countdown (throwIn : Bool) (signal : Bool) (elapsedMs : Nat) : String :=
  if signal ∧ elapsedMs ≥ 5000 then (if throwIn then "opponentThrow" else "corner") else "retainRestart"

-- @15.2,16.2 A turnover alone is insufficient for a delay caution.
def afterTurnover (continuedExcessiveDelay : Bool) : String :=
  if continuedExcessiveDelay then "caution" else "noCard"

-- @15.1,16.1,17.1 Whole ball across a line without a goal or previous offence. Winner is opposite last touch.
def boundary (touchline : Bool) (lastByDefender : Bool) : String :=
  let line := if touchline then ExitLine.touch else .goal .home
  match (restart line (if lastByDefender then .home else .away)).1 with
  | .throwIn => "throwIn"
  | .goalKick => "goalKick"
  | .corner => "corner"

inductive Category where
  | goal | penalty | directRed | exceptionalRed | wrongSecondYellow | missedSecondYellow
  | identity | corner | other
  deriving FromJson, ToJson, DecidableEq

-- @5.4,6.5,VAR Review eligibility. Exceptional red covers violence, spitting, biting and extremely abusive actions.
def review (category : Category) (enabled : Bool) (clearOrSerious : Bool) (resumed : Bool) (cornerOptIn : Bool) (immediate : Bool) : String :=
  if !enabled || !clearOrSerious then "noReview" else
  match category with
  | .identity => "identityOnly"
  | .exceptionalRed => if resumed then "disciplineOnly" else "review"
  | .corner => if canCorrectCorner ⟨cornerOptIn, clearOrSerious, immediate, resumed⟩ then "review" else "noReview"
  | .other | .missedSecondYellow => "noReview"
  | _ => if resumed then "noReview" else "review"

-- @5.4,VAR Recommended route after eligibility is established. Referee has final discretion.
def reviewMode (subjective : Bool) : String :=
  if subjective then "onFieldRecommended" else "videoInformation"

-- @5.4,VAR Subsequent sanction after the initial decision is reversed.
def laterCard (solelyTactical : Bool) : String :=
  if solelyTactical then "cancel" else "retain"

theorem defender_cannot_erase_goal : penalty .defender true = "goal" := rfl
theorem both_retake (s : Bool) : penalty .both s = "retake" := rfl
theorem double_contact_retake : shootoutDouble true = penalty .accidentalDouble true := rfl
theorem no_countdown_without_signal (t : Bool) (n : Nat) :
    countdown t false n = "retainRestart" := by simp [countdown]
theorem review_never_changes_restart (k : Category) (v e o i : Bool) :
    review k v e true o i ≠ "review" := by
  cases k <;> simp [review, canCorrectCorner] <;> split <;> decide
theorem missed_second_excluded (v e r o i : Bool) :
    review .missedSecondYellow v e r o i = "noReview" := by simp [review]

end LeanRef

namespace LeanRef
open Lean

inductive Edition where
  | season2025 | season2026
  deriving FromJson, ToJson, DecidableEq

-- @12.4 Same incident under two editions. No separate physical misconduct.
def dogsoAfterGoal (edition : Edition) : String :=
  match edition with
  | .season2025 => "yellow"
  | .season2026 => sanction .obvious .holding false .scored .careless false

-- @15.2,16.2 Expired, signalled countdown. Only the restart is compared.
def expiredRestart (edition : Edition) (throwIn : Bool) : String :=
  match edition with
  | .season2025 => "retainRestart"
  | .season2026 => countdown throwIn true 5000

-- @VAR Review availability before a restart, assuming a clear error and no delay.
def editionReview (edition : Edition) (category : Category) (cornerOptIn : Bool) : String :=
  match edition, category with
  | .season2025, .wrongSecondYellow | .season2025, .corner => "noReview"
  | _, _ => review category true true false cornerOptIn true

-- @3.2,7.1,7.2,10.2 Standard senior top-division competition, excluding special modification approvals.
def competition (substitutes : Nat) (intervalMinutes : Nat) (extraHalfMinutes : Nat) (extraHalvesEqual : Bool) : String :=
  if substitutes > 5 then "substitutionLimitExceeded"
  else if intervalMinutes > 15 then "intervalTooLong"
  else if extraHalfMinutes > 15 ∨ !extraHalvesEqual then "invalidExtraTime" else "withinCheckedLimits"

-- @5.4,VAR Referee review process. Only a recommended eligible review should be presented here.
def reviewProcess (refereeInitiated : Bool) (signalGiven : Bool) (decisionAnnounced : Bool) : String :=
  if !refereeInitiated then "awaitReferee"
  else if !signalGiven then "signalRequired"
  else if !decisionAnnounced then "awaitDecision" else "complete"

-- @11.2,11.4,10.1 A teammate passes to the scorer who plays the ball into goal. All other goal conditions satisfied.
def scoringPlay (attacker : Int) (ball : Int) (secondLastOpponent : Int) (source : Source) : String :=
  let i : Incident := ⟨attacker, ball, secondLastOpponent, source, .playsBall⟩
  goal true true (assess i == .offence) false

theorem throw_received_then_scored (a b d : Int) :
    scoringPlay a b d .throwIn = "goal" := by
  simp [scoringPlay, assess, exempt, goal]

theorem scoring_contradiction_impossible (a b d : Int) (s : Source)
    (h : assess ⟨a,b,d,s,.playsBall⟩ = .offence) :
    scoringPlay a b d s ≠ "goal" := by
  simp [scoringPlay, h, goal]

theorem countdown_exemption (t : Bool) :
    (countdown t true 5000 = "corner" ∧ exempt .cornerKick = true) ∨
    (countdown t true 5000 = "opponentThrow" ∧ exempt .throwIn = true) := by
  cases t <;> decide

theorem sanction_no_downgrade (t : Threat) (k : Conduct) (a : Bool) (v : Benefit) :
    strongest (forceCard .reckless) (tacticalCard t k a v) ≠ .none := by
  cases tacticalCard t k a v <;> decide

theorem no_simultaneous_shootout_winners (a b x y : Nat)
    (hx : x > y + (5 - b)) : ¬ y > x + (5 - a) := by omega

end LeanRef

namespace LeanRef
open Lean

inductive Treatment where
  | ordinary | goalkeeper | keeperCollision | teammateCollision | severe | quickCardedFoul | penaltyTaker
  deriving FromJson, ToJson, DecidableEq

-- @5.3 Injury caused a stoppage or delayed a restart. Bleeding is handled independently.
def treatment (reason : Treatment) : String :=
  if reason == .ordinary then "leaveForOneMinute" else "exception"

-- @5.3 Return after mandatory treatment absence. Clock runs from restart. Entry is at a boundary.
def treatmentReturn (elapsedMs : Nat) (ballLive : Bool) (touchline : Bool) (permission : Bool) : String :=
  if elapsedMs < 60000 ∨ !permission then "wait"
  else if ballLive && !touchline then "useTouchline" else "enter"

-- @5.3 Additional conditions for a player who left with bleeding.
def bleedingReturn (bleedingStopped : Bool) (kitClean : Bool) (refereeSignal : Bool) : String :=
  if bleedingStopped && kitClean && refereeSignal then "cleared" else "wait"

-- @3.3 Ordinary substitution after the outgoing player has consented, with time limits satisfied.
def substituteEnters (stoppage : Bool) (playerGone : Bool) (permission : Bool) (halfway : Bool) : String :=
  if stoppage && playerGone && permission && halfway then "complete" else "wait"

-- @3.1 Deliberate departure leaves fewer than seven. Does the referee have discretion to continue?
def belowMinimum (ballLive : Bool) (deliberateDeparture : Bool) : String :=
  if ballLive && deliberateDeparture then "advantagePossible" else "cannotPlay"

-- @3.2 Standard five-substitute match. Multiple replacements at one stoppage consume one window.
def windowUse (atInterval : Bool) (alreadyUsedThisStoppage : Bool) : String :=
  if atInterval || alreadyUsedThisStoppage then "noNewWindow" else "useWindow"

-- @4.2 Shin guards and basic player equipment before kick-off.
def kit (sleevedShirt : Bool) (shorts : Bool) (socks : Bool) (guardsCovered : Bool) (footwear : Bool) : String :=
  if sleevedShirt && shorts && socks && guardsCovered && footwear then "complete" else "correctKit"

-- @4.6 After a player leaves to correct equipment.
def equipmentReturn (checked : Bool) (permission : Bool) : String :=
  if checked && permission then "enter" else "wait"

-- @5.3 Simultaneous offences are compared in order. Positive values favour the first offence.
def priority (discipline : Int) (restartSeverity : Int) (physical : Int) (tactical : Int) : String :=
  let difference := if discipline ≠ 0 then discipline else if restartSeverity ≠ 0 then restartSeverity
    else if physical ≠ 0 then physical else tactical
  if difference > 0 then "first" else if difference < 0 then "second" else "refereeJudgement"

-- @8.2 Dropped ball enters a goal. Zero touches means the ball went out untouched.
def dropGoal (distinctPlayers : Nat) (ownGoal : Bool) : String :=
  if distinctPlayers = 0 then "dropAgain" else if distinctPlayers = 1 then entry .drop ownGoal else "goal"

-- @10.1 Early whistle signalling a goal before the whole ball crossed the line.
def prematureSignal (wholeBallAcross : Bool) : String :=
  if wholeBallAcross then "assessGoal" else "dropBall"

-- @10.3 Eligibility for the next kick within a shoot-out cycle.
def nextKicker (eligible : Bool) (alreadyKicked : Bool) (cycleComplete : Bool) : String :=
  if !eligible then "ineligible" else if alreadyKicked && !cycleComplete then "chooseAnother" else "eligible"

-- @10.3 A shoot-out caution does not combine with a caution during the match.
def shootoutCaution (previousShootoutCaution : Bool) : String :=
  Card.yellow.label previousShootoutCaution

-- @10.3 A successful or failed shoot-out kick after an offence by the kicker, excluding accidental double contact.
def shootoutFault (kickerOffended : Bool) (keeperOffended : Bool) (scored : Bool) : String :=
  if kickerOffended then "missAndCaution"
  else if scored then "goal" else if keeperOffended then "retakeIfEffective" else "miss"

inductive Misconduct where
  | dissent | simulation | persistent | delay | unauthorisedEntry | removeShirt | trick | reckless
  | violent | seriousFoul | spitOrBite | abusive | enterVideoRoom | enterReviewArea
  deriving FromJson, ToJson, DecidableEq

-- @12.4 One established offence by a player. A second separate offence is assessed separately.
def discipline (kind : Misconduct) (booked : Bool) : String :=
  match kind with
  | .violent | .seriousFoul | .spitOrBite | .abusive | .enterVideoRoom => "red"
  | _ => Card.yellow.label booked

-- @12.2,12.4 Deliberate trick to circumvent the restriction on passing to the keeper.
def keeperTrick (keeperInitiated : Bool) : String :=
  if keeperInitiated then "cautionKeeperIndirectFreeKick" else "cautionInitiatorIndirectFreeKick"

-- @12.5 Verbal offence on the field when play is stopped solely for the offence.
def verbal (abusive : Bool) : String :=
  if abusive then "redIndirectFreeKick" else "dissentCautionIndirectFreeKick"

-- @12.4 Unidentified offender from the technical area.
def unidentifiedOfficial (identified : Bool) : String :=
  if identified then "sanctionOffender" else "sanctionSeniorCoachPresent"

-- @13.2 Position of a free kick for an offence inside the goal area.
def goalAreaKick (attackingIndirect : Bool) : String :=
  if attackingIndirect then "nearestParallelGoalAreaLine" else "anywhereInDefendingGoalArea"

-- @14.2 Classify intrusion by a teammate before the penalty. A later effect must meet the Law 14 criteria.
def penaltyEncroachment (clearImpact : Bool) (qualifyingFollowUp : Bool) : String :=
  if clearImpact || qualifyingFollowUp then "penalise" else "ignore"

-- @14.2 Penalty kicker's feint. During the run-up is permitted.
def penaltyFeint (runUpComplete : Bool) : String :=
  if runUpComplete then "cautionIndirectFreeKick" else "permitted"

-- @15.1 Facing the field, feet on the line or outside, using both hands from behind and over the head.
def throwForm (facing : Bool) (feet : Bool) (handsAndMotion : Bool) (correctPoint : Bool) : String :=
  if facing && feet && handsAndMotion && correctPoint then "valid" else "opponentThrow"

-- @5.4,VAR Replay speed guidance for the on-field review.
def replay (intensity : Bool) : String :=
  if intensity then "normalSpeed" else "slowMotionForFacts"

-- @5.4,VAR Timing of a review while the ball is still in play.
def reviewStop (neutralSituation : Bool) : String :=
  if neutralSituation then "stopAndSignal" else "awaitNeutralSituation"

-- @5.4,VAR VAR or replay operator unavailable. AVAR exceptions are outside this check.
def videoFailure (qualifiedReplacement : Bool) : String :=
  if qualifiedReplacement then "replaceVideoOfficial" else "continueWithoutVAR"

theorem return_requires_permission (n : Nat) (live side : Bool) :
    treatmentReturn n live side false = "wait" := by simp [treatmentReturn]
theorem two_cautions (m : Misconduct) (h : discipline m false = "yellow") :
    discipline m true = "secondYellowRed" := by cases m <;> simp_all [discipline, Card.label]
theorem direct_drop_never_scores (own : Bool) : dropGoal 1 own ≠ "goal" := by
  cases own <;> decide
theorem restart_window_once (interval : Bool) : windowUse interval true = "noNewWindow" := by
  simp [windowUse]
theorem entering_video_room (b : Bool) : discipline .enterVideoRoom b = videoArea true := rfl

end LeanRef
