import Lean.Data.Json

namespace LeanRef
open Lean

/-- How the ball reached the attacker after a teammate's touch.
A save is distinct from a deliberate play that resets offside. -/
inductive Source where
  | openPlay | throwIn | goalKick | cornerKick | deflection | save | deliberatePlay
  deriving Repr, DecidableEq, FromJson, ToJson

inductive Involvement where
  | none | playsBall | interferes | gainsAdvantage
  deriving Repr, DecidableEq, FromJson, ToJson

/-- Signed centimetres from halfway toward the opponents' goal at the
relevant teammate touch. Use the nearest eligible body part to that goal. -/
structure Incident where
  attacker : Int
  ball : Int
  secondLastOpponent : Int
  source : Source
  involvement : Involvement
  deriving Repr, FromJson, ToJson

inductive Reason where
  | directRestart | opponentPlay | onside | inactive | offence
  deriving Repr, DecidableEq, ToJson

def ahead (i : Incident) : Prop :=
  0 < i.attacker ∧ i.ball < i.attacker ∧ i.secondLastOpponent < i.attacker

instance (i : Incident) : Decidable (ahead i) := by unfold ahead; infer_instance

def exempt : Source → Bool
  | .throwIn | .goalKick | .cornerKick => true
  | _ => false

/-- Law 11. The order selects one explanation when several apply. -/
def assess (i : Incident) : Reason :=
  if exempt i.source then .directRestart
  else if i.source = .deliberatePlay then .opponentPlay
  else if ¬ ahead i then .onside
  else if i.involvement = .none then .inactive
  else .offence

def Reason.explain : Reason → String
  | .directRestart => "Law 11.3 — Direct receipt from an exempt restart."
  | .opponentPlay => "Law 11.2 — Deliberate opponent play other than a save."
  | .onside => "Law 11.1 — The attacker was not in an offside position."
  | .inactive => "Law 11.2 — Position alone is insufficient."
  | .offence => "Laws 11.2 and 11.4 — Indirect free kick where involvement occurred."

theorem offence_iff (i : Incident) :
    assess i = .offence ↔ exempt i.source = false ∧ i.source ≠ .deliberatePlay ∧
      ahead i ∧ i.involvement ≠ .none := by
  unfold assess
  by_cases h : exempt i.source = true <;> by_cases p : i.source = .deliberatePlay <;>
    by_cases a : ahead i <;> by_cases n : i.involvement = .none <;> simp_all

theorem direct_throw (i : Incident) :
    assess { i with source := .throwIn } = .directRestart := by
  simp [assess, exempt]

theorem level_is_legal (i : Incident) (h : i.attacker = i.secondLastOpponent) :
    assess i ≠ .offence := by
  intro offence
  have pos := ((offence_iff i).mp offence).2.2.1
  unfold ahead at pos
  omega

theorem save_preserves_position (i : Incident) :
    assess { i with source := .save } = assess { i with source := .openPlay } := by
  simp [assess, exempt, ahead]

end LeanRef
