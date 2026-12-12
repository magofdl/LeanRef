"""Enumerate finite domains and boundary samples, then check cross-rule invariants."""
import argparse
import itertools
from audit_findings import findings
import json
from api import CATALOG, ROOT, evaluate, comparison


def values(key, spec):
    if 'enum' in spec:
        return spec['enum']
    if spec['type'] == ['boolean', 'null']:
        return [None, False, True]
    if spec['type'] == 'boolean':
        return [False, True]
    bounds = {'givingInstructions': [1], 'occupants': [2], 'capacity': [2],
              'elapsedMs': [5000, 8000, 10000, 60000], 'players': [7, 11],
              'distanceCm': [915], 'attackerCm': [100], 'defenders': [3],
              'attacker': [0, 500], 'ball': [0, 500], 'secondLastOpponent': [0, 500],
              'lengthCm': [9000, 10000, 11000, 12000], 'widthCm': [4500, 6400, 7500, 9000],
              'grams': [410, 450], 'circumferenceMm': [680, 700], 'milliAtm': [600, 1100],
              'firstMinutes': [45], 'secondMinutes': [45], 'intervalMinutes': [15],
              'opponentCm': [915], 'substitutes': [5], 'extraHalfMinutes': [15]}
    if key in ('firstTaken', 'secondTaken', 'firstGoals', 'secondGoals'):
        return list(range(8))
    fixed = {'widthMm':7320, 'heightMm':2440, 'lineMm':120, 'postMm':120,
             'goalAreaCm':550, 'penaltyAreaCm':1650, 'spotCm':1100, 'cornerRadiusCm':100,
             'flagHeightCm':150, 'touchlineCm':100, 'goalLineCm':200, 'netDepthCm':200,
             'netCm':100, 'distinctPlayers':2}
    if key in fixed:
        point = fixed[key]
        return [point-1, point, point+1]
    domain = {0, 1} if spec.get('minimum') == 0 else {-1, 0, 1}
    for point in bounds.get(key, []):
        domain.update([point - 1, point, point + 1])
    return sorted(n for n in domain if n >= spec.get('minimum', -10**12))


def enumerate_cases():
    for rule, meta in CATALOG.items():
        props = meta['properties']
        for args in itertools.product(*(values(k, v) for k, v in props.items())):
            yield dict(rule=rule, facts=dict(zip(props, args)))


def check(rows):
    table = {(r['rule'], tuple(r['facts'].values())): r['decision'] for r in rows}
    def require(condition, message, witness):
        if not condition:
            raise AssertionError(f'{message}: {witness}')
    require(len(rows) == len(table), 'Duplicate input', len(rows))
    outcomes = {rule: set() for rule in CATALOG}
    for (rule, args), verdict in table.items():
        outcomes[rule].add(verdict)
        witness = rule, args, verdict
        require(bool(verdict), 'Empty outcome', witness)
        if rule == 'scoringPlay':
            other = table['offside', args + ('playsBall',)]
            require((verdict == 'goal') == (other != 'indirectFreeKick'), 'Goal/offside conflict', witness)
        if rule == 'boundary':
            require(verdict in ('throwIn','goalKick','corner') and
                    table['offside', (501, 0, 0, 'cornerKick' if verdict == 'corner' else verdict,
                                      'playsBall')] == 'directRestart', 'Restart exemption conflict', witness)
        if rule == 'review':
            category, enabled, clear, resumed, opt, immediate = args
            if resumed:
                require(verdict != 'review', 'Reopened restart', witness)
            if category == 'corner':
                require((verdict == 'review') == (enabled and clear and opt and immediate and not resumed),
                        'Corner protocol mismatch', witness)
        if rule == 'sanction':
            threat, conduct, area, benefit, severity, booked = args
            ranks = {'noCard': 0, 'yellow': 1, 'secondYellowRed': 2, 'red': 3}
            if severity != 'excessive':
                higher = 'reckless' if severity == 'careless' else 'excessive'
                require(ranks[verdict] <= ranks[table[rule, args[:4] + (higher, booked)]],
                        'More force reduced sanction', witness)
            if threat == 'promising':
                require(ranks[verdict] <= ranks[table[rule, ('obvious',) + args[1:]]],
                        'Greater threat reduced sanction', witness)
        if rule == 'penalty':
            fault, scored = args
            if fault in ('defender', 'keeperEffective', 'keeperIneffective') and scored:
                require(verdict == 'goal', 'Defensive fault cancelled goal', witness)
            if fault == 'accidentalDouble':
                require((verdict == 'retake') == (table['shootoutDouble', (scored,)] == 'retake'),
                        'Double contact mismatch', witness)
        if rule == 'shootout':
            a,b,x,y = args
            if a == b and x <= a and y <= b:
                mirror = table[rule, (b,a,y,x)]
                require({'first':'second','second':'first','continue':'continue','invalid':'invalid'}.get(verdict) == mirror,
                        'Asymmetric shoot-out', witness)
    for name, observed in outcomes.items():
        require(len(observed) > 1, 'Missing outcome diversity', name)
    return len(table)


def audit(report_path=None):
    cases = list(enumerate_cases())
    rows = evaluate(cases)
    report = findings(rows)
    report.update(combinations=len(rows), operations=len(CATALOG))
    report['editionComparisons'] = comparison()
    report['unchangedEditions'] = [row['rule'] for row, other in
        zip(report['editionComparisons'][::2], report['editionComparisons'][1::2])
        if row['decision'] == other['decision']]
    if report_path:
        report_path.write_text(json.dumps(report, indent=2, sort_keys=True) + '\n')
    if report['failures']:
        raise AssertionError(json.dumps(report['failures'], indent=2))
    print('Independent checks:', report['checks'])
    n = check(rows)
    for name, facts, wrong, expected in [
            ('shootout', (6, 5, 6, 0), 'continue', 'unreachable'),
            ('entry', ('indirect', False, False), 'goalKick', 'signalException')]:
        index = next(i for i,r in enumerate(rows) if r['rule'] == name and tuple(r['facts'].values()) == facts)
        mutated = rows.copy()
        mutated[index] = dict(rows[index], decision=wrong)
        if expected not in findings(mutated)['failures']:
            raise AssertionError('Missed regression: ' + name)
    # A regression in the scoring rule must be detectable by the auditor.
    victim = next(r for r in rows if r['rule'] == 'scoringPlay' and r['decision'] == 'goal')
    victim['decision'] = 'disallowForOffence'
    try:
        check(rows)
    except AssertionError as exc:
        if 'Goal/offside conflict' not in str(exc):
            raise
    else:
        raise AssertionError('Injected contradiction went undetected')
    curated = json.loads((ROOT / 'cases.json').read_text())
    for case, result in zip(curated, evaluate([dict(rule=c['rule'], facts=c['facts']) for c in curated])):
        if result['decision'] != case['expected']:
            raise AssertionError((case, result))
    if [r['decision'] for r in report['editionComparisons']] != [
            'yellow','noCard','retainRestart','opponentThrow','retainRestart','corner',
            'noReview','review','noReview','review']:
        raise AssertionError('Unexpected edition changes')
    print(f'{n} combinations across {len(CATALOG)} rules, {len(curated)} exercises, '
          '5 edition comparisons. Three injected defects detected.')


if __name__ == '__main__':
    from pathlib import Path
    parser = argparse.ArgumentParser()
    parser.add_argument('--report', type=Path, help='Write the independent checks as JSON')
    audit(parser.parse_args().report)
