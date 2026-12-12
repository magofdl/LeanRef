# What the checks establish

The reference is the [2026/27 edition](https://downloads.theifab.com/downloads/laws-of-the-game-202627-single-pages?l=en).
Use this fixed edition if the live section links have rolled forward.

## Proofs and checks

- Lean checks 41 named theorems and 72 examples. The proofs apply to the
  definitions in this repository. They cannot establish equivalence to
  natural language or the reliability of match observations.
- [The auditor](../audit.py) exhausts the Boolean and enumeration choices
  and samples integer inputs around selected thresholds. Its 16,988 rows
  include artificial combinations. Every operation must have at least two
  observed outcomes. Sampling cannot establish completeness over integers.
- Independent checks compare scoring with offside, boundary restarts with
  exemptions, disciplinary severity with threat and force, and kick outcomes
  with shoot-out rules. They also check shoot-out symmetry and VAR limits.
  Three negative controls inject an offside conflict, an impossible
  shoot-out and an incorrect restart in separate in-memory copies. Each must
  fail its intended check. None appears in the published findings.
- [HTTP tests](../check_api.py) launch a temporary loopback server and call
  the compiled Lean binary. [CLI tests](../check_cli.py) also exercise the
  original offside format. The exercise answer key is checked independently
  against Lean before release.

## Replaying the two regressions

Run `python3 audit.py --report docs/audit.json` to reproduce the
[independent checks](audit.json). CI compares the output to the committed
report. A mismatch identifies a class, its count and the first input that
reproduces it. Counts across classes may overlap. The audit also checks all
260 operation fields for at least one pair of sampled inputs where varying
only that field changes the answer. A missing witness could indicate either
a redundant parameter or weak sampling.

**Law 10.3.** [Shootout.lean](../LeanRef/Shootout.lean) defines legal
histories by adding one counted kick at a time. A team cannot kick after
the result is decided. Lean proves both directions between that definition
and an arithmetic predicate. The theorem `shootout_accepted_iff` relates
the actual decision function to history existence for all natural counts.
The predicate does not enumerate earlier kicks at runtime.

An independent Python traversal starts at 0–0 and explores both outcomes
of every permitted attempt through seven rounds. Among the 4,096 tuples
with all four counts from 0 through 7, 188 are reachable and 3,908 are
unreachable. Replaying commit `13e97b3` identified 184 false acceptances:
72 continuations and 56 wins for each side. All 184 now return `invalid`.
The automated comparison checks the verdict for every tuple against the
traversal, including sudden death. See [Law 10](https://www.theifab.com/laws/latest/determining-the-outcome-of-a-match/).

**Law 13.1.** Previously the general restart calculation could not represent
the missing signal exception. The signal-specific tool and general entry
operation now share one implementation. The independent check exercises
both signal values and missing evidence, and checks that unrelated restarts
are unaffected. See [Law 13](https://www.theifab.com/laws/latest/free-kicks/).

These are implementation findings. The checks do not establish that IFAB's
text is free of conflicting interpretations.

## Five comparisons across editions

The historical profile is deliberately limited to these five changes.
See IFAB's [change document](https://downloads.theifab.com/downloads/changes-to-the-laws-of-the-game-202627?l=en),
[previous Law 12](https://www.theifab.com/laws/2025-26/fouls-and-misconduct/) and
[previous VAR protocol](https://www.theifab.com/laws/2025-26/video-assistant-referee-var-protocol/).

| Identical facts | 2025/26 | 2026/27 |
| --- | --- | --- |
| Advantage leads to a goal after denial of an obvious opportunity, no other misconduct | Caution | No tactical card |
| Throw-in still untaken after signalled five seconds | No automatic transfer | Opponents throw |
| Goal kick still untaken after signalled five seconds | No automatic transfer | Corner |
| Clearly wrong corner award, immediate correction, competition opted in | No review | Eligible |
| Clearly wrong second caution shown, before play resumes | No review on that basis | Eligible |

The older restart profile compares possession only. It does not apply a
five-second countdown retroactively or resolve historic delay sanctions.

## Assumptions and limits

- Each operation accepts a defined scenario. The caller establishes the
  facts, selects applicable rules and supplies prior state. There is no
  live video analysis, autonomous event ordering or persistent match clock.
- A card for tactical denial and a card for force are combined by severity
  for a single offence. Distinct offences require separate assessments.
  In the tactical calculation, `challenge` means a genuine attempt to play
  or challenge for the ball. Use `careless` to represent no separate
  disciplinary sanction for force. Keeper handball exceptions must be
  resolved before imposing a tactical sanction.
- The penalty table assumes the referee has identified the controlling
  fault and any material encroachment. Use the separate shoot-out functions
  for kicks from the penalty mark after the match. The shoot-out check establishes that at least one legal scoring
  history exists. It cannot verify an unreported order of goals and misses.
- VAR eligibility is distinct from overturning an outcome. The check takes
  a clear error or serious missed incident as an input. For a second yellow
  the error must be an incorrect dismissal already given. The code does
  not assess camera angles, automatic checks or every failure contingency.
- Training signals are textual cues. The loss index is a reference aid.
  Special competition dispensations, local adaptations, all disciplinary
  procedures and every combination of exceptions have not been formalized.
  There is no independent referee sign-off or claim of official status.

## Reproducing a disagreement

Save the smallest JSON request that demonstrates the issue. Record the
edition, section, disputed fact, expected outcome and observed outcome.
Add a failing Lean example or cross-rule test before changing the decision.
Keep contradictory interpretations visible until an authoritative source
settles them.
