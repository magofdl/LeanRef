"""End-to-end tests against a temporary local server and the real executable."""
import json
import threading
import unittest
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from api import Handler, ThreadingHTTPServer, CATALOG

CASE = {'rule': 'keeperClock', 'facts': {'elapsedMs': 8001}}


class ServiceTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.server = ThreadingHTTPServer(('127.0.0.1', 0), Handler)
        cls.url = 'http://127.0.0.1:%d/v1/' % cls.server.server_port
        cls.thread = threading.Thread(target=cls.server.serve_forever)
        cls.thread.start()

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.thread.join()
        cls.server.server_close()

    def request(self, path, data=None):
        body = None if data is None else json.dumps(data).encode()
        with urlopen(Request(self.url + path, data=body, headers={'Content-Type':'application/json'}),
                     timeout=10) as response:
            return json.load(response)

    def test_decide(self):
        item = self.request('decide', CASE)
        self.assertEqual(item['decision'], 'corner')
        self.assertIn('12.3', item['sections'])

    def test_batch(self):
        rows = self.request('batch', [CASE, dict(CASE, facts={'elapsedMs':8000})])
        self.assertEqual([row['decision'] for row in rows], ['corner','withinLimit'])

    def test_signal_and_missing_information(self):
        facts = dict(kick='indirect', ownGoal=False)
        for extra, expected in [({}, 'signalRequired'), ({'armRaised':None}, 'signalRequired'),
                                ({'armRaised':True}, 'goalKick'), ({'armRaised':False}, 'retake')]:
            result = self.request('decide', dict(rule='entry', facts={**facts, **extra}))
            self.assertEqual(result['decision'], expected)
        for extra in [{'armRaised':0}, {'misspelled':True}]:
            with self.assertRaises(HTTPError) as e:
                self.request('decide', dict(rule='entry', facts={**facts, **extra}))
            self.assertEqual(e.exception.code, 400)

    def test_impossible_history(self):
        facts = dict(firstTaken=6, secondTaken=5, firstGoals=6, secondGoals=0)
        self.assertEqual(self.request('decide', dict(rule='shootout', facts=facts))['decision'], 'invalid')

    def test_discovery(self):
        self.assertEqual(self.request('rules'), CATALOG)
        self.assertEqual({r['name'] for r in self.request('tools')}, set(CATALOG))
        self.assertEqual(len(self.request('compare')), 10)
        self.assertGreaterEqual(len(self.request('cases')), 32)

    def test_bad_request(self):
        for data in [[], {}, dict(CASE, rule='unknown'), dict(CASE, facts={}),
                     dict(CASE, facts={'elapsedMs': True}), dict(CASE, facts={'elapsedMs': -1}),
                     dict(CASE, facts={'elapsedMs':1, 'extra':False}),
                     {'rule':'official','facts':{'duty':'striker'}}]:
            with self.assertRaises(HTTPError) as e:
                self.request('decide', data)
            self.assertEqual(e.exception.code, 400)

    def test_batch_rejected_as_unit(self):
        with self.assertRaises(HTTPError) as e:
            self.request('batch', [CASE, {}])
        self.assertEqual(e.exception.code, 400)


if __name__ == '__main__':
    unittest.main()
