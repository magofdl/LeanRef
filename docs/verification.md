# What the checks establish

The reference is the [2026/27 edition](https://downloads.theifab.com/downloads/laws-of-the-game-202627-single-pages?l=en).
Use this fixed edition if the live section links have rolled forward.

## Proofs and checks

- Lean checks 35 named theorems and 59 examples. The proofs apply to the
  definitions in this repository. They cannot establish equivalence to
  natural language or the reliability of match observations.
- [The auditor](../audit.py) exhausts the Boolean and enumeration choices
  and samples integer inputs around selected thresholds. Its 16,920 rows
  include artificial combinations. Every operation must have at least two
  observed outcomes. Sampling cannot establish completeness over integers.
- Independent checks compare scoring with offside, boundary restarts with
  exemptions, disciplinary severity with threat and force, and kick outcomes
  with shoot-out rules. They also check shoot-out symmetry and VAR limits.
  A negative control corrupts a goal in memory. The audit must detect that
  conflict and discard the modified table.
- [HTTP tests](../check_api.py) launch a temporary loopback server and call
  the compiled Lean binary. [CLI tests](../check_cli.py) also exercise the
  original offside format. The exercise answer key is checked independently
  against Lean before release.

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
  for kicks from the penalty mark after the match. Count-based shoot-out
  results assume a reachable history with no previously declared winner.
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
