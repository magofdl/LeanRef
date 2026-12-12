import LeanRef
open Lean LeanRef

def answer (i : Incident) : Json :=
  let reason := assess i
  Json.mkObj [("incident", toJson i), ("reason", toJson reason),
    ("offsideOffence", toJson (reason == .offence)), ("explanation", toJson reason.explain)]

def main (args : List String) : IO UInt32 := do
  match args with
  | ["generate"] =>
    for source in [Source.openPlay, .throwIn, .goalKick, .cornerKick, .deflection, .save, .deliberatePlay] do
      for involvement in [Involvement.none, .playsBall, .interferes, .gainsAdvantage] do
        for attacker in [-100, 0, 500, 501] do
          IO.println (answer ⟨attacker, 300, 500, source, involvement⟩).compress
    return 0
  | ["offside"] =>
    let input ← (← IO.getStdin).getLine
    match Json.parse input >>= (fromJson? (α := Incident)) with
    | .ok incident => IO.println (answer incident).compress; return 0
    | .error msg => IO.eprintln s!"Invalid incident: {msg}"; return 1
  | _ =>
    IO.eprintln "Usage: leanref offside < incident.json | leanref generate"
    return 2
