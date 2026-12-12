"""Local LeanRef service. Decision logic lives in the compiled Lean executable."""
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parent
CATALOG = json.loads((ROOT / 'docs/catalog.json').read_text())
BINARY = ROOT / '.lake/build/bin/leanref'


def schema(name):
    operation = CATALOG[name]
    props = operation['properties']
    return dict(type='object', description=operation['description'], properties=props,
                required=list(props), additionalProperties=False)


def tool(name):
    return dict(type='function', name=name, description=CATALOG[name]['description'],
                parameters=schema(name), strict=True)


def validate(item):
    if not isinstance(item, dict) or set(item) != {'rule', 'facts'}:
        raise ValueError('Expected rule and facts')
    name, facts = item['rule'], item['facts']
    if not isinstance(name, str) or name not in CATALOG:
        raise ValueError('Unknown rule')
    props = CATALOG[name]['properties']
    required = set(props) - set(CATALOG[name].get('optional', []))
    if not isinstance(facts, dict) or not required <= set(facts) <= set(props):
        raise ValueError('Required fields: ' + ', '.join(sorted(required)))
    for key, spec in props.items():
        v = facts.get(key)
        if spec['type'] == ['boolean', 'null']:
            if v is not None and type(v) is not bool:
                raise ValueError('Expected boolean or null for ' + key)
            continue
        expected = {'boolean': bool, 'integer': int, 'string': str}[spec['type']]
        if type(v) is not expected or ('enum' in spec and v not in spec['enum']):
            raise ValueError('Invalid value for ' + key)
        if expected is int and not spec.get('minimum', -10**12) <= v <= 10**12:
            raise ValueError('Out of range: ' + key)


def evaluate(items):
    for item in items:
        validate(item)
    data = ''.join(json.dumps(item) + '\n' for item in items)
    output = subprocess.run([BINARY, 'decide'], input=data, capture_output=True,
                            check=True, text=True, timeout=30).stdout.splitlines()
    if len(output) != len(items):
        raise RuntimeError('Incomplete Lean output')
    results = []
    for line, item in zip(output, items):
        row = json.loads(line)
        if 'error' in row or row['rule'] != item['rule']:
            raise RuntimeError('Lean decoder disagrees with the catalog')
        meta = CATALOG[row['rule']]
        row.update(facts=item['facts'], sections=meta['sections'], scope=meta['description'],
                   edition=item['facts'].get('edition', 'season2026'))
        results.append(row)
    return results


def comparison():
    cases = [('dogsoAfterGoal', {}), ('expiredRestart', {'throwIn': True}),
             ('expiredRestart', {'throwIn': False}),
             ('editionReview', dict(category='corner', cornerOptIn=True)),
             ('editionReview', dict(category='wrongSecondYellow', cornerOptIn=False))]
    return evaluate([dict(rule=name, facts=dict(facts, edition=season))
                     for name, facts in cases for season in ('season2025', 'season2026')])


class Handler(BaseHTTPRequestHandler):
    def send_json(self, status, obj):
        body = json.dumps(obj, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == '/v1/rules':
            return self.send_json(200, CATALOG)
        if self.path == '/v1/tools':
            return self.send_json(200, [tool(name) for name in CATALOG])
        if self.path == '/v1/cases':
            return self.send_json(200, json.loads((ROOT / 'cases.json').read_text()))
        if self.path == '/v1/compare':
            return self.send_json(200, comparison())
        self.send_json(404, {'error': 'Unknown route'})

    def do_POST(self):
        if self.path not in ('/v1/decide', '/v1/batch'):
            return self.send_json(404, {'error': 'Unknown route'})
        try:
            size = int(self.headers.get('Content-Length', 0))
            if not 0 < size <= 131072:
                return self.send_json(413, {'error': 'Expected 1 to 131072 bytes'})
            obj = json.loads(self.rfile.read(size))
            batch = self.path == '/v1/batch'
            items = obj if batch else [obj]
            if not isinstance(items, list) or not 1 <= len(items) <= 100:
                raise ValueError('Expected 1 to 100 cases')
            results = evaluate(items)
            self.send_json(200, results if batch else results[0])
        except (ValueError, RecursionError) as exc:
            self.send_json(400, {'error': str(exc)})
        except (RuntimeError, OSError, subprocess.SubprocessError):
            self.send_json(503, {'error': 'Lean engine unavailable'})


if __name__ == '__main__':
    if not BINARY.is_file():
        raise SystemExit('Run lake build first')
    with ThreadingHTTPServer(('127.0.0.1', 8765), Handler) as server:
        print('LeanRef listening on http://127.0.0.1:8765/v1/rules', flush=True)
        server.serve_forever()
