import LeanRef.Offside
namespace LeanRef
open Lean

-- @1.3,1.4 Pitch dimensions in centimetres for standard adult football.
def pitch (lengthCm : Nat) (widthCm : Nat) (international : Bool) : String :=
  if lengthCm ≤ widthCm then "invalidShape"
  else if international then
    if 10000 ≤ lengthCm ∧ lengthCm ≤ 11000 ∧ 6400 ≤ widthCm ∧ widthCm ≤ 7500 then "valid" else "outsideRange"
  else if 9000 ≤ lengthCm ∧ lengthCm ≤ 12000 ∧ 4500 ≤ widthCm ∧ widthCm ≤ 9000 then "valid" else "outsideRange"

-- @1.2,1.10 Check the goal opening and uniform line width in millimetres.
def goalFrame (widthMm : Nat) (heightMm : Nat) (lineMm : Nat) (postMm : Nat) (secured : Bool) : String :=
  if widthMm = 7320 ∧ heightMm = 2440 ∧ 0 < lineMm ∧ lineMm ≤ 120 ∧ postMm = lineMm ∧ secured then "valid" else "correctBeforePlay"

-- @1.5,1.6,1.7,1.8 Standard field measurements from the inside of the posts and the goal line.
def markings (goalAreaCm : Nat) (penaltyAreaCm : Nat) (spotCm : Nat) (cornerRadiusCm : Nat) (flagHeightCm : Nat) : String :=
  if goalAreaCm = 550 ∧ penaltyAreaCm = 1650 ∧ spotCm = 1100 ∧ cornerRadiusCm = 100 ∧ flagHeightCm ≥ 150 then "valid" else "correctBeforePlay"

-- @1.11 Goal-line technology must pass the pre-match test.
def goalTechnology (testPassed : Bool) : String :=
  if testPassed then "available" else "doNotUseAndReport"

-- @2.1 Physical checks at kick-off. Pressure in thousandths of an atmosphere at sea level.
def ball (circumferenceMm : Nat) (grams : Nat) (milliAtm : Nat) (spherical : Bool) (materialSuitable : Bool) : String :=
  if spherical ∧ materialSuitable ∧ 680 ≤ circumferenceMm ∧ circumferenceMm ≤ 700 ∧
     410 ≤ grams ∧ grams ≤ 450 ∧ 600 ≤ milliAtm ∧ milliAtm ≤ 1100 then "valid" else "replace"

-- @2.2 Includes a penalty moving forward before contact with player or frame.
def defectiveBall (atRestartOrEarlyPenalty : Bool) : String :=
  if atRestartOrEarlyPenalty then "retake" else "dropBall"

-- @2.3 Spare balls must meet Law 2 and remain under referee control.
def spareBall (meetsLawTwo : Bool) (refereeControl : Bool) : String :=
  if meetsLawTwo && refereeControl then "allowed" else "notAllowed"

-- @3.1 Count eligible players per team before a start or restart, including temporary absences.
def lineup (players : Nat) (hasGoalkeeper : Bool) : String :=
  if players < 7 then "insufficientPlayers" else if players > 11 then "tooManyPlayers"
  else if !hasGoalkeeper then "goalkeeperRequired" else "eligible"

-- @3.2 Ordinary substitution at a stoppage. Remaining allowances come from competition rules.
def substitution (remaining : Nat) (windows : Nat) (interval : Bool) : String :=
  if remaining = 0 then "limitReached" else if interval || windows > 0 then "allowed" else "noWindow"

-- @3.3,3.5 Time from the last substitution indication. Exemptions include injury and safety. Assumes the player agrees to leave.
def substitutionExit (elapsedMs : Nat) (exemptDelay : Bool) (excessiveDelay : Bool) : String :=
  if elapsedMs ≤ 10000 ∨ exemptDelay then "normalProcedure"
  else if excessiveDelay then "delayEntryAndCaution" else "delayEntry"

-- @3.3 Entry of a delayed substitute at a stoppage, measured from the restart.
def delayedEntry (elapsedMs : Nat) (stoppage : Bool) (permission : Bool) : String :=
  if elapsedMs ≥ 60000 ∧ stoppage ∧ permission then "enter" else "wait"

-- @3.4,3.5 Unauthorised goalkeeper exchange during play outside an exempt interval.
def keeperSwap (permission : Bool) (exemptInterval : Bool) : String :=
  if permission || exemptInterval then "noCaution" else "playOnCautionBothAtStoppage"

-- @3.6 Named starting player sent off after submission of the team list.
def replaceSentOff (matchStarted : Bool) : String :=
  if matchStarted then "noReplacement" else "namedSubstituteWithoutUsingQuota"

-- @3.7 Extra person interfering during play, excluding goal and ball-leaving exceptions.
def intrusion (outsideAgent : Bool) (insideOwnArea : Bool) : String :=
  if outsideAgent then "dropBall" else if insideOwnArea then "penalty" else "directFreeKick"

-- @3.8 Unauthorised return when play is stopped solely for that entry.
def reentry (interfered : Bool) (insideOwnArea : Bool) : String :=
  if !interfered then "cautionIndirectFreeKick"
  else if insideOwnArea then "cautionPenalty" else "cautionDirectFreeKick"

-- @3.9 Interference by an extra team member discovered after a goal.
def extraAtGoal (scoringTeam : Bool) (restarted : Bool) : String :=
  if restarted then "goalStandsReport" else if scoringTeam then "disallowDirectFreeKick" else "goal"

-- @3.10 Check the designated captain and identifying armband for one team.
def captain (designatedOnField : Bool) (armband : Bool) : String :=
  if designatedOnField && armband then "compliant" else "correct"

-- @4.1,4.2,4.6 Equipment inspection. Taping jewellery does not resolve the problem.
def equipment (dangerous : Bool) (jewellery : Bool) (completeKit : Bool) (refusesOrRepeats : Bool) : String :=
  if dangerous || jewellery then
    if refusesOrRepeats then "removeAndCaution" else "remove"
  else if completeKit then "compliant" else "correctKit"

-- @4.3 Team colours and matching goalkeeper shirts. Assume no other colour conflict.
def colours (teamsDistinct : Bool) (keepersMatch : Bool) (alternativeAvailable : Bool) : String :=
  if !teamsDistinct || (keepersMatch && alternativeAvailable) then "change" else "permitted"

-- @4.4 Player electronic communication, excluding permitted tracking equipment.
def electronics (permittedTracking : Bool) : String :=
  if permittedTracking then "allowed" else "remove"

-- @4.5 Prohibited personal, political or religious messages on equipment.
def slogan (prohibited : Bool) : String :=
  if prohibited then "reportForDisciplinaryAction" else "noAction"

-- @5.2 Ordinary restart decision before the referee leaves at the end of a period.
def reviseRestart (playResumed : Bool) (realisesError : Bool) : String :=
  if playResumed || !realisesError then "retain" else "mayCorrect"

-- @5.3 Assess advantage in the first few seconds following an offence.
def advantage (benefitMaterialised : Bool) (restrictedOffence : Bool) (clearScoringChance : Bool) : String :=
  if restrictedOffence && !clearScoringChance then "stop"
  else if benefitMaterialised then "continue" else "returnToOffence"

-- @5.3 Immediate injury response. Return procedures are assessed separately.
def injury (serious : Bool) : String :=
  if serious then "stopAndArrangeTreatment" else "continueUntilStoppage"

-- @5.4,6.5 Only a referee can initiate a formal review and decide the outcome.
def reviewAuthority (isReferee : Bool) : String :=
  if isReferee then "decide" else "adviseOnly"

inductive Duty where
  | offside | substitutionBoard | goalLine | replaceAssistant | footage | assistVideo
  deriving FromJson, ToJson, DecidableEq

-- @6.1,6.2,6.3,6.4,6.5 Typical assignments when the full officiating crew is appointed.
def official (duty : Duty) : String :=
  match duty with
  | .offside => "assistant"
  | .substitutionBoard => "fourthOfficial"
  | .goalLine => "additionalAssistant"
  | .replaceAssistant => "reserveAssistant"
  | .footage => "VAR"
  | .assistVideo => "AVAR"

-- @7.1,7.2 Standard match or pre-agreed reduction permitted by competition rules.
def periods (firstMinutes : Nat) (secondMinutes : Nat) (intervalMinutes : Nat) (reductionApproved : Bool) : String :=
  if firstMinutes = 0 ∨ firstMinutes ≠ secondMinutes ∨ firstMinutes > 45 ∨ intervalMinutes > 15 then "invalid"
  else if firstMinutes = 45 ∨ reductionApproved then "valid" else "approvalRequired"

-- @7.3,7.4 At nominal expiry, respect announced minimum and any extra time lost.
def endPeriod (minimumServed : Bool) (additionalDelayOutstanding : Bool) (penaltyPending : Bool) : String :=
  if penaltyPending then "completePenalty"
  else if !minimumServed || additionalDelayOutstanding then "continue" else "mayEnd"

-- @7.5 Abandonment subject to competition rules or organiser decision.
def abandonment (overrideApplies : Bool) : String :=
  if overrideApplies then "referToOrganiser" else "replay"

theorem pitch_longer (l w : Nat) (i : Bool) (h : pitch l w i = "valid") : w < l := by
  apply Nat.lt_of_not_ge
  intro hn
  simp [pitch, hn] at h

theorem minimum_seven (n : Nat) (k : Bool) (h : n < 7) : lineup n k = "insufficientPlayers" := by
  simp [lineup, h]

theorem delayed_minute (n : Nat) (s p : Bool) (h : n < 60000) : delayedEntry n s p = "wait" := by
  simp [delayedEntry, Nat.not_le.mpr h]

theorem no_revision_after_restart (e : Bool) : reviseRestart true e = "retain" := rfl

end LeanRef

namespace LeanRef

-- @1.1 Standard natural or fully artificial pitch. Includes applicable quality approvals.
def surface (artificial : Bool) (green : Bool) (approved : Bool) : String :=
  if artificial && !(green && approved) then "notPermitted" else "permitted"

-- @1.9 Technical area during play.
def technicalArea (occupants : Nat) (capacity : Nat) (givingInstructions : Nat) : String :=
  if occupants > capacity ∨ givingInstructions > 1 then "correct" else "withinLimits"

-- @1.12 Upright advertising clearances measured in centimetres.
def advertising (touchlineCm : Nat) (goalLineCm : Nat) (netDepthCm : Nat) (netCm : Nat) : String :=
  if touchlineCm ≥ 100 ∧ goalLineCm ≥ netDepthCm ∧ netCm ≥ 100 then "clear" else "relocate"

-- @1.13 Representative emblem on a corner flag or its post during play.
def flagEmblem (onFabric : Bool) : String :=
  if onFabric then "permitted" else "remove"

-- @1.14,12.4 Unauthorised player or team official entering the video room or review area.
def videoArea (videoRoom : Bool) : String :=
  if videoRoom then "red" else "yellow"

-- @5.5 Mandatory referee equipment before play.
def refereeKit (whistle : Bool) (watch : Bool) (bothCards : Bool) (recordingMeans : Bool) : String :=
  if whistle && watch && bothCards && recordingMeans then "ready" else "incomplete"

-- @11.1,11.2 Select the timestamp for an offside snapshot.
def contactTime (keeperThrow : Bool) : String :=
  if keeperThrow then "lastContact" else "firstContact"

-- @11.2 Defending player off the field without permission. End the presumption at either reset.
def absentDefender (stoppage : Bool) (defencePlayedTowardsHalfwayOutsideArea : Bool) : String :=
  if stoppage || defencePlayedTowardsHalfwayOutsideArea then "reset" else "countOnBoundary"

-- @5.1,5.2,5.4 Final authority on questions of fact even after a video recommendation.
def decisionMaker (reviewed : Bool) : String :=
  if reviewed then "refereeAfterReview" else "referee"

end LeanRef

namespace LeanRef
open Lean

inductive RefSignal where
  | throwIn | penalty | indirect | direct | advantage | corner | goalKick | card | check | review | countdown
  deriving FromJson, ToJson, DecidableEq

-- @5.6 Training cue for an established decision. This does not classify video.
def refereeSignal (decision : RefSignal) : String :=
  match decision with
  | .throwIn | .direct => "pointInDirectionOfPlay"
  | .penalty => "pointToMark"
  | .indirect => "raiseArmAboveHead"
  | .advantage => "extendOneOrBothArms"
  | .corner => "pointToCorner"
  | .goalKick => "pointToGoalArea"
  | .card => "holdCardOverhead"
  | .check => "fingerToEarOtherArmExtended"
  | .review => "traceScreen"
  | .countdown => "raisedHandCountDown"

inductive Loss where
  | participantInjury | propertyDamage | other
  deriving FromJson, ToJson, DecidableEq

-- @5.7 Index the stated loss categories only. Never determines legal liability.
def lossReference (kind : Loss) (relatedToMatchDecision : Bool) : String :=
  match kind with
  | .participantInjury => "injuryCategory"
  | .propertyDamage => "propertyCategory"
  | .other => if relatedToMatchDecision then "matchDecisionCategory" else "outsideListedScope"

inductive FlagSignal where
  | substitution | throwIn | corner | freeKick | goalKick | nearOffside | middleOffside | farOffside
  deriving FromJson, ToJson, DecidableEq

-- @6.6 Assistant flag sequence, using the assistant's perspective for offside.
def assistantSignal (decision : FlagSignal) : String :=
  match decision with
  | .substitution => "horizontalAboveHead"
  | .throwIn => "diagonalInAwardedDirection"
  | .corner => "downTowardsCorner"
  | .freeKick => "raiseThenIndicateDirection"
  | .goalKick => "horizontalTowardsGoalArea"
  | .nearOffside => "raiseThenDown"
  | .middleOffside => "raiseThenHorizontal"
  | .farOffside => "raiseThenUpwardDiagonal"

-- @6.7 Additional assistant after a goal. Input states whether the crossing was unmistakable.
def additionalSignal (crossingObvious : Bool) : String :=
  if crossingObvious then "signalUnnecessary" else "pointTowardsHalfway"

end LeanRef
