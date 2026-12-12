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
