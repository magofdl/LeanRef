import LeanRef
open LeanRef

private def attack : Incident := ⟨501, 300, 500, .openPlay, .playsBall⟩

example : assess attack = .offence := by decide
example : assess { attack with attacker := 500 } = .onside := by decide
example : assess { attack with ball := 501 } = .onside := by decide
example : assess ⟨0, -100, -20, .openPlay, .interferes⟩ = .onside := by decide
example : assess { attack with involvement := .none } = .inactive := by decide
example : assess { attack with source := .goalKick } = .directRestart := by decide
example : assess { attack with source := .cornerKick } = .directRestart := by decide
example : assess { attack with source := .throwIn } = .directRestart := by decide
example : assess { attack with source := .save, involvement := .gainsAdvantage } = .offence := by decide
example : assess { attack with source := .deflection } = .offence := by decide
example : assess { attack with source := .deliberatePlay } = .opponentPlay := by decide

example : restart (.goal .home) .home = (.corner, .away) := by decide
example : restart (.goal .home) .away = (.goalKick, .home) := by decide
example : restart .touch .away = (.throwIn, .home) := by decide
example : directEntry .goalKick false = .goal := by decide
example : directEntry .throwIn false = .goalKick := by decide

example : canCorrectCorner ⟨true, true, true, false⟩ = true := by decide
example : canCorrectCorner ⟨false, true, true, false⟩ = false := by decide
example : canCorrectCorner ⟨true, false, true, false⟩ = false := by decide
example : canCorrectCorner ⟨true, true, false, false⟩ = false := by decide
example : canCorrectCorner ⟨true, true, true, true⟩ = false := by decide

-- Boundary decisions under the 2026/27 edition.
example : pitch 9000 9000 false = "invalidShape" := by decide
example : pitch 10000 6400 true = "valid" := by decide
example : ball 700 450 1100 true true = "valid" := by decide
example : lineup 6 true = "insufficientPlayers" := by decide
example : lineup 7 true = "eligible" := by decide
example : substitutionExit 10000 false false = "normalProcedure" := by decide
example : delayedEntry 60000 true true = "enter" := by decide
example : equipment false true true false = "remove" := by decide
example : treatmentReturn 60000 true false true = "useTouchline" := by decide
example : official .assistVideo = "AVAR" := by decide
example : periods 45 45 16 false = "invalid" := by decide
example : dropGoal 0 false = "dropAgain" := by decide
example : refereeContact false false true = "dropBall" := by decide
example : shootout 3 3 3 0 = "first" := by decide
example : shootout 6 5 6 5 = "continue" := by decide
example : scoringPlay 501 300 500 .save = "disallowForOffence" := by decide
example : sanction .obvious .holding true .stopped .careless false = "red" := by decide
example : sanction .obvious .challenge true .stopped .careless false = "yellow" := by decide
example : sanction .obvious .challenge true .scored .reckless true = "secondYellowRed" := by decide
example : keeperClock 8000 = "withinLimit" := by decide
example : keeperClock 8001 = "corner" := by decide
example : wall 3 100 = "noWallOffence" := by decide
example : wall 3 99 = "indirectFreeKick" := by decide
example : penalty .keeperAndKicker true = "indirectFreeKick" := by decide
example : penalty .accidentalDouble false = "indirectFreeKick" := by decide
example : shootoutDouble false = "miss" := by decide
example : throwDelivery true true = "retake" := by decide
example : countdown false true 4999 = "retainRestart" := by decide
example : countdown false true 5000 = "corner" := by decide
example : cornerProcedure true false 915 true = "inPlay" := by decide
example : review .identity true true true false false = "identityOnly" := by decide
example : review .exceptionalRed true true true false false = "disciplineOnly" := by decide
example : editionReview .season2025 .corner true = "noReview" := by decide
example : editionReview .season2026 .corner true = "review" := by decide
example : refereeSignal .indirect = "raiseArmAboveHead" := by decide
example : assistantSignal .nearOffside = "raiseThenDown" := by decide
example : additionalSignal false = "pointTowardsHalfway" := by decide
example : lossReference .other false = "outsideListedScope" := by decide

-- An uncatchable margin ends the shoot-out immediately.
example : shootout 6 5 6 0 = "invalid" := by decide
example : shootout 3 3 3 0 = "first" := by decide
example : shootout 4 3 4 0 = "invalid" := by decide
example : shootout 4 3 0 3 = "invalid" := by decide
example : shootout 6 5 4 5 = "invalid" := by decide
example : shootout 6 6 6 6 = "continue" := by decide
example : shootout 1001 1000 800 799 = "continue" := by decide
example : shootout 1001 1001 799 800 = "second" := by decide
example : shootout 1001 1001 799 801 = "invalid" := by decide
example : entry .indirect false = "signalRequired" := by decide
example : entry .indirect false (some true) = "goalKick" := by decide
example : entry .indirect false (some false) = "retake" := by decide
example : entry .indirect true (some false) = "corner" := by decide
