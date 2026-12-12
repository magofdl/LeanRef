"""Five referee exercises. Lean evaluates every answer."""
import json
import subprocess

cases = [
    ("The attacker is beyond the second-last opponent and the ball, in the "
     "opponents' half. They receive a throw-in directly from a teammate "
     "and score with their first touch.", 501, "throwIn", "playsBall"),
    ("The same attacker receives a normal pass instead and touches the ball.",
     501, "openPlay", "playsBall"),
    ("An attacker is level with the second-last opponent, ahead of the ball. "
     "They play a teammate's pass.", 500, "openPlay", "playsBall"),
    ("An attacker is beyond both the ball and second-last opponent in the "
     "opponents' half at the shot. They play the rebound from a save.",
     501, "save", "gainsAdvantage"),
    ("At the same position, the attacker stays still and has no influence "
     "on play or any opponent.", 501, "openPlay", "none"),
]


def train():
    score = 0
    for number, (prompt, attacker, source, involvement) in enumerate(cases, 1):
        incident = dict(attacker=attacker, ball=300, secondLastOpponent=500,
                        source=source, involvement=involvement)
        verdict = json.loads(subprocess.check_output(
            [".lake/build/bin/leanref", "offside"], text=True, input=json.dumps(incident)))
        print(f"\n{number}. {prompt}")
        answer = input("Offside offence? [y/n] ").strip().lower()
        while answer not in ("y", "n"):
            answer = input("Enter y or n: ").strip().lower()
        correct = (answer == "y") == verdict["offsideOffence"]
        score += correct
        print("Correct." if correct else "Incorrect.", verdict["explanation"])
    print(f"\nScore: {score}/{len(cases)}")


if __name__ == "__main__":
    train()
