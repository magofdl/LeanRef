"""Interactive training over the same Lean engine as the HTTP API."""
import argparse
import json
import random
import re
from api import ROOT, evaluate


def title(value):
    return re.sub(r'([a-z])([A-Z])', r'\1 \2', value).lower()


def train(history=False, limit=None, seed=None):
    cases = json.loads((ROOT / 'cases.json').read_text())
    if history:
        cases = [case for case in cases if 'source' in case]
    rng = random.Random(seed)
    rng.shuffle(cases)
    cases = cases[:limit]
    results = evaluate([dict(rule=c['rule'], facts=c['facts']) for c in cases])
    score = 0
    for number, (case, result) in enumerate(zip(cases, results), 1):
        correct = result['decision']
        choices = case['alternatives'] + [correct]
        rng.shuffle(choices)
        print(f"\n{number}. {case['question']}")
        for i, option in enumerate(choices, 1):
            print(i, title(option))
        answer = input('Choose 1, 2 or 3: ').strip()
        while answer not in ('1', '2', '3'):
            answer = input('Enter 1, 2 or 3: ').strip()
        ok = choices[int(answer)-1] == correct
        score += ok
        print('Correct.' if ok else 'Incorrect.', title(correct), '—', result['scope'])
        print('See', ', '.join(result['sections']), case.get('source', ''))
    print(f'\nScore: {score}/{len(cases)}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--history', action='store_true')
    parser.add_argument('--limit', type=int, choices=range(1, 33))
    parser.add_argument('--seed', type=int)
    train(**vars(parser.parse_args()))
