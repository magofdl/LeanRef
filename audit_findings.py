"""Independent reachability, exception and overlap checks for the audit."""
from collections import Counter


def histories(rounds):
    """Play every legal score/miss path, merging identical scoreboards."""
    start = (0, 0, 0, 0)
    pending = [start]
    results = {}
    while pending:
        state = pending.pop()
        if state in results:
            continue
        a, b, x, y = state
        if a <= 5 and x > y + (5 - b):
            results[state] = 'first'
        elif a <= 5 and y > x + (5 - a):
            results[state] = 'second'
        elif a == b and a > 5 and x != y:
            results[state] = 'first' if x > y else 'second'
        else:
            results[state] = 'continue'
            if b < rounds:
                for goal in (0, 1):
                    pending.append((a + 1, b, x + goal, y) if a == b else
                                   (a, b + 1, x, y + goal))
    return results


def findings(rows):
    """Return counts and the first reproducer for each distinct failure class."""
    table = {(r['rule'], tuple(r['facts'].values())): r['decision'] for r in rows}
    states = histories(7)
    counts = Counter()
    failures = {}
    seen = set()
    # Group by all inputs except one. Differing outcomes within one group
    # witness that changing just the omitted field affects this operation.
    baseline = {}
    observed = set()
    influential = set()

    def check(name, row, expected):
        counts[name] += 1
        if row['decision'] != expected:
            item = failures.setdefault(name, dict(count=0, rule=row['rule'], facts=row['facts'],
                                                  expected=expected, actual=row['decision']))
            item['count'] += 1

    for row in rows:
        name = row['rule']
        args = tuple(row['facts'].values())
        for index, key in enumerate(row['facts']):
            field = (name, key)
            observed.add(field)
            if field not in influential:
                group = (field, args[:index] + args[index+1:])
                if baseline.setdefault(group, row['decision']) != row['decision']:
                    influential.add(field)
        if name == 'shootout':
            seen.add(args)
            check('reachable' if args in states else 'unreachable', row, states.get(args, 'invalid'))
        elif name == 'entry':
            kick, own, signal = args
            if own:
                check('directOwnGoal', row, 'corner')
            elif kick == 'indirect':
                expected = {None:'signalRequired', True:'goalKick', False:'retake'}[signal]
                check('signalException', row, expected)
                if signal is not None:
                    check('signalAgreement', row, table['indirectSignal', (signal,)])
            else:
                check('irrelevantSignal', row, table['entry', (kick, own, None)])
        elif name == 'editionReview':
            edition, category, opt = args
            if edition == 'season2026':
                check('currentEdition', row, table['review', (category, True, True, False, opt, True)])
        elif name == 'discipline' and args[0] in ('enterVideoRoom','enterReviewArea'):
            expected = table['videoArea', (args[0] == 'enterVideoRoom',)]
            if args[1] and expected == 'yellow':
                expected = 'secondYellowRed'
            check('videoAreaDiscipline', row, expected)
        elif name == 'dropGoal':
            players, own = args
            if players == 1:
                check('singleTouchDrop', row, table['entry', ('drop', own, None)])
        elif name == 'penalty' and args[0] == 'feint':
            check('feintRestart', row, 'indirectFreeKick')
            for prior in (True, False):
                key = ('penaltyDiscipline', (*args, prior))
                check('feintCard', dict(rule=key[0], facts=dict(fault=args[0], scored=args[1],
                      priorKeeperOffence=prior), decision=table[key]), 'cautionKicker')
    if len(seen) != 8**4 or not states.keys() <= seen:
        raise AssertionError('Incomplete shoot-out test domain')
    # Insensitivity can indicate an inadequate sample rather than a redundant field.
    missing = sorted(observed - influential)
    if missing:
        failures['noObservedInfluence'] = dict(count=len(missing), fields=missing)
    counts['fieldsWithInfluence'] = len(influential)
    return {'checks': dict(counts), 'failures': failures}
