"""Exercise the compiled executable with the standard library alone."""
import json
import subprocess
from pathlib import Path

binary = ".lake/build/bin/leanref"


def evaluate(data):
    result = subprocess.run([binary, "offside"], input=json.dumps(data),
                            capture_output=True, text=True, check=True)
    return json.loads(result.stdout)


incident = json.loads(Path("incident.json").read_text())
assert evaluate(incident)["reason"] == "directRestart"
incident["source"] = "openPlay"
assert evaluate(incident)["offsideOffence"] is True
incident["attacker"] -= 1
assert evaluate(incident)["reason"] == "onside"
for bad in ["{}", "invalid", json.dumps(dict(incident, source="unknown"))]:
    result = subprocess.run([binary, "offside"], input=bad, text=True, capture_output=True)
    assert result.returncode == 1 and "Invalid incident" in result.stderr

rows = subprocess.check_output([binary, "generate"], text=True).splitlines()
assert len(set(rows)) == 112
assert sum(json.loads(row)["offsideOffence"] for row in rows) == 9
print("CLI checks passed, including 112 generated combinations.")
