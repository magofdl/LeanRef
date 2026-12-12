# LeanRef

**Would the same run be offside from a pass and legal from a throw-in?**
LeanRef lets you change one fact, compare the decisions and inspect the proof
behind them. It is an independent Lean 4 project for referee education.

The first release models selected decisions from the **2026/27 IFAB Laws of
the Game**. It has no affiliation with IFAB or FIFA.

## Try a decision

Install [Elan](https://github.com/leanprover/elan) and run these commands
from the repository root. Lake uses the pinned Lean 4.22.0 toolchain.

```sh
lake build
lake exe leanref offside < incident.json
python3 training.py
```

The sample attacker is one centimetre beyond the second-last opponent.
The ball arrives directly from a teammate's throw-in.

```json
{"attacker":501,"ball":300,"secondLastOpponent":500,"source":"throwIn","involvement":"playsBall"}
```

The result is `directRestart` with `offsideOffence: false`. Change
`throwIn` to `openPlay` and the result becomes `offence`. Then change
`attacker` to 500 and the result becomes `onside`. A negative offside
decision leaves all other possible offences open.

## What the referee supplies

Use signed centimetres from halfway, positive toward the opponents' goal.
Measure eligible body parts at the relevant teammate touch. Supply the
second-last opponent after applying any special positioning rules.

- **source** accepts `openPlay`, `throwIn`, `cornerKick`, `goalKick`,
  `deflection`, `save` or `deliberatePlay`. Restart values require direct
  receipt. A deliberate play here excludes a save.
- **involvement** accepts `none`, `playsBall`, `interferes` or
  `gainsAdvantage`. The referee determines whether the legal criteria
  for involvement are met.

Submit one JSON object on a single line. The CLI echoes the incident and
returns a reason, a Boolean verdict and an English explanation. Invalid
JSON, missing fields and unknown enum values produce exit code 1.
The caller must ensure the facts form a coherent sequence. The model
assumes no earlier offence or intervening event that changes the decision.

## Coverage and evidence

| Lean module | Decision | Official reference |
| --- | --- | --- |
| [Offside](LeanRef/Offside.lean) | Position, involvement, direct receipt, saves and opponent play | [Law 11](https://www.theifab.com/laws/latest/offside/) |
| [Restarts](LeanRef/Restarts.lean) | Last touch after a non-scoring exit, direct goal entries from three restarts | [Law 15](https://www.theifab.com/laws/latest/the-throw-in/), [16](https://www.theifab.com/laws/latest/the-goal-kick/), [17](https://www.theifab.com/laws/latest/the-corner-kick/) |
| [VAR](LeanRef/VAR.lean) | Competition option for immediately correcting a clearly wrong corner award | [Protocol §2(e)](https://www.theifab.com/laws/latest/video-assistant-referee-var-protocol/) |

The CLI and training exercise focus on offside. Import `LeanRef` in Lean
to call `restart`, `directEntry` and `canCorrectCorner` as shown in
[Tests.lean](Tests.lean).

```sh
lake build                         # check the proofs and 21 examples
python3 check_cli.py               # test the executable and error handling
lake exe leanref generate          # 112 JSON lines for integration tests
```

The generator takes a Cartesian product of inputs. Some combinations are
artificial. Use the five curated exercises in `training.py` for practice.

The theorem `offence_iff` characterizes every offside verdict in this model.
Lean checks the logical consequences of the definitions. Human review is
still needed to establish fidelity to the Laws and the facts of a match.

## Roadmap

1. Add referee-reviewed cases for overlapping offences and disputed touches.
2. Extend the decision model to fouls, sanctions, penalties and VAR review.
3. Track coverage of all 17 Laws by clause and compare editions.
4. Add sourced historical incidents and a versioned service API.

Contributions should include a rule reference, the assumptions, a boundary
case and a proof or counterexample. Run both verification commands above.

[MIT license](LICENSE) for this project. The official Laws remain with IFAB.
