# LeanRef integration guide

After `lake build`, run `python3 api.py` from the project root. The service
listens on 127.0.0.1 port 8765. It is a local development service with no
network authentication layer. Keep it on loopback.

## Decide one incident

```sh
curl -sS http://127.0.0.1:8765/v1/decide \
  -H 'Content-Type: application/json' \
  -d '{"rule":"sanction","facts":{"threat":"obvious","conduct":"challenge","ownArea":true,"benefit":"stopped","severity":"careless","booked":false}}'
```

The decision is `yellow`. The defender denied an obvious opportunity but
challenged for the ball, a penalty was awarded, and no prior caution or
independent red-card conduct applies. Change `conduct` to `holding` for a
red card. Use `foul` with the same area and advantage facts to determine
the restart separately.

Every successful response includes the rule name, supplied facts, decision,
section references, scope and edition. The scope is a description of the
operation. It is not a proof certificate for an incident.

| Method and route | Result |
| --- | --- |
| GET /v1/rules | [Catalog](catalog.json) with input types, enums and section numbers |
| GET /v1/tools | Function definitions for structured AI clients |
| GET /v1/cases | Questions, alternatives, expected decisions and available historical sources |
| GET /v1/compare | Five pairs of results for 2025/26 and 2026/27 |
| POST /v1/decide | One object with exactly `rule` and `facts` |
| POST /v1/batch | Array of 1–100 independent requests, returned in order |

The service checks the entire batch before running Lean. Errors include
400 for invalid facts or JSON, 404 for unknown paths, 413 for invalid
body sizes and 503 when the compiled engine cannot be run. Maximum body
size is 131072 bytes. Use integer measurements up to 10¹² in magnitude.
Fields named Cm, Mm and Ms use centimetres, millimetres and milliseconds.
Natural numbers must be nonnegative. All listed fields are required.

## Connect an AI tool caller

Choose only relevant functions from the catalog. Request missing judgments
from the referee before invoking a tool. Never infer a negative answer from
a missing field. The following adapter runs locally without an API key.

```python
import json
from api import evaluate, tool

tools = [tool(name) for name in ("offside", "scoringPlay", "entry")]

def handle_call(name, arguments):
    if name not in {item["name"] for item in tools}:
        raise ValueError("Unavailable decision")
    return evaluate([{"rule": name, "facts": json.loads(arguments)}])[0]

print(handle_call("entry", '{"kick":"throwIn","ownGoal":false}'))
```

The client supplies the model and handles conversation. No data is sent
to an AI provider by LeanRef. Tool definitions do not authorize an agent
to resolve disputed facts.

## Offside conventions

Coordinates are signed centimetres from halfway toward the opponents’ goal,
taken at the relevant teammate touch. Use eligible body parts and apply
any absent-player adjustments first. Use the first point of contact except
for a goalkeeper throw, which uses the last. The positions of the ball and
second-last opponent must be measured at the same time.

The source describes the relevant path to the attacker. Use restart names
only for direct receipt. A deliberate opponent play excludes a save.
`involvement` is the referee's determination. The simplified input does
not encode a series of disputed touches or simultaneous fouls. Use
`foulSequence` only after the referee resolves the order.

The original commands remain available. `lake exe leanref offside < incident.json`
returns a reason and explanation. `lake exe leanref generate` emits 112
synthetic offside combinations. `lake exe leanref decide` reads one JSON
request per line and writes one decision or error per line. It accepts
a mixed stream of operations and continues after invalid lines.

## Decision changes in 1.1

For a direct entry from an indirect free kick into the opponents' goal,
`entry` now considers the referee's signal. The optional Boolean `armRaised`
may be omitted or null in HTTP and CLI requests. Strict tool callers should
supply null for unknown information. A `signalRequired` response asks for
the missing fact. It is not a restart award. Other kicks ignore the field.
An own-goal entry still awards a corner. The older `indirectSignal` tool
delegates to the same decision.

```json
{"rule":"entry","facts":{"kick":"indirect","ownGoal":false,"armRaised":false}}
```

This returns `retake`. With a raised arm it returns `goalKick`.

For `shootout`, count only completed kicks, including forfeited kicks
recorded as misses. Do not count a kick that must be retaken. The first
team in the request kicks first. A well-formed but unreachable scoreboard
returns HTTP 200 with decision `invalid`. Invalid JSON or field types still
produce HTTP 400. The following example used to return `continue`.

```json
{"rule":"shootout","facts":{"firstTaken":6,"secondTaken":5,"firstGoals":6,"secondGoals":0}}
```
