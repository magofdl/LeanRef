# LeanRef

[![Verify](https://github.com/magofdl/LeanRef/actions/workflows/verify.yml/badge.svg)](https://github.com/magofdl/LeanRef/actions/workflows/verify.yml)

**A referee training and decision engine written in Lean 4.** Change one
fact in a football incident, replay the decision and inspect the rule behind it.
The model targets the [2026/27 IFAB Laws of the Game](https://downloads.theifab.com/downloads/laws-of-the-game-202627-single-pages?l=en).

A throw-in enters the opponents’ net untouched. The restart is a **goal kick**.
Now let a teammate beyond the second-last opponent receive the throw directly
and score with their first touch. With no other offence, the **goal stands**.
LeanRef proves both the direct-entry restriction and the receiving player's
offside exemption for every position in the model.

## Run those two decisions

Install [Elan](https://github.com/leanprover/elan) and Python 3.10 or later.
The project pins Lean 4.22.0 and uses only the Python standard library.

```sh
lake build
lake exe leanref decide <<'JSON'
{"rule":"entry","facts":{"kick":"throwIn","ownGoal":false}}
{"rule":"scoringPlay","facts":{"attacker":501,"ball":300,"secondLastOpponent":500,"source":"throwIn"}}
JSON
```

Expected decisions are `goalKick` and `goal`. Change `throwIn` to `openPlay`
in the second request to see `disallowForOffence`. Change 501 to 500 to
put the scorer level with the second-last opponent.

## Changes in 1.1

Lean now proves that a shoot-out scoreboard is accepted exactly when an
alternating sequence of counted kicks can reach it. Indirect free kicks
into the opponents’ goal now distinguish a raised arm, an omitted signal
and missing evidence. See the [audit results](docs/verification.md) and
[API migration examples](docs/api.md#decision-changes-in-11).

## Explore

| Goal | Starting point |
| --- | --- |
| Practise 32 decisions with feedback | `python3 training.py` |
| Replay three historical incidents under current assumptions | `python3 training.py --history` |
| Draw a repeatable five-question quiz | `python3 training.py --limit 5 --seed 9` |
| Find an operation by Law | [Section index](docs/coverage.md) |
| Connect an AI client | [HTTP API and tool schemas](docs/api.md) |
| Check invariants across Laws | `python3 audit.py` |
| Inspect assumptions and unresolved questions | [Verification notes](docs/verification.md) |

The [32 exercises](cases.json) include the 1986 Argentina–England goal and
1990 Argentina–USSR goal-line incident discussed by [FIFA](https://inside.fifa.com/news/maradona-var-would-have-disallowed-my-goal-against-england-2901486),
and the 2025 Atlético–Real Madrid shoot-out described by [UEFA](https://www.uefa.com/news-media/news/0297-1d449595df1f-e4e8a42fabeb-1000--uefa-statement-on-var-decision-at-atletico-de-madrid-vs-re/).
These are counterfactual exercises. In particular, applying today's accidental
double-contact rule to a successful kick yields a retake. The original decision
was made under the rules in force that night.

## Scope

111 operations span all 17 Laws and the VAR protocol. Each of the 80 numbered
sections has a mapped check or training reference. Section 5.7 only indexes
loss categories. The index counts sections touched, not rules fully formalized.
The model is independent of IFAB and FIFA. It has not been certified for
live officiating or validated by a referee panel.

| Module | Responsibility |
| --- | --- |
| [Match](LeanRef/Match.lean) | Pitch, ball, teams, officials, equipment, time, signals |
| [Shootout](LeanRef/Shootout.lean) | Legal kick histories and reachability proof |
| [Play](LeanRef/Play.lean) | Live play, scoring, cards, free kicks and shoot-out arithmetic |
| [Offside](LeanRef/Offside.lean) | Position, involvement and restart exceptions |
| [Restarts](LeanRef/Restarts.lean) | Possession and direct entries |
| [Decisions](LeanRef/Decisions.lean) | Penalties, boundary restarts, treatment, VAR and edition changes |
| [VAR](LeanRef/VAR.lean) | Competition-specific corner correction |
| [Protocol](LeanRef/Protocol.lean) | Generated typed decoder for the line-oriented CLI |

## Verify or contribute

```sh
python3 tools/catalog.py
lake build
python3 check_cli.py
python3 audit.py
python3 check_api.py
```

Add a typed Lean definition with a section annotation, document the referee's
inputs and assumptions, and add a boundary example in [Tests.lean](Tests.lean).
Regenerate the decoder and catalog before committing. CI checks they agree
with the sources. Include a counterexample or a theorem for interactions
between Laws.

[MIT](LICENSE) covers this project. The Laws and official graphics belong to IFAB.
