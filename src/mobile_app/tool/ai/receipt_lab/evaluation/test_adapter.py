import copy
import unittest
import evidence_adapter as A
import evaluator as E
from test_evaluator import fixture


class Adapter(unittest.TestCase):
    def fixture(self):
        g, c, a = fixture()
        ts = c['result']['layout']['bands'][0]['tokens']
        geometry = {'width': 100, 'height': 100, 'blocks': [{'lines': [{'elements': [
            {'text': t['text'], 'box': t['box']} for t in ts]}]}]}
        c['item_source_ids'] = [[t['source'] for t in ts]]
        return g, c, a, geometry

    def test_preserves_evaluation_values_and_source_identity(self):
        g, c, a, geometry = self.fixture()
        original = copy.deepcopy(c)
        adapted = A.adapt_case(c, geometry)
        self.assertEqual(E.evaluate_case(g, c, a), E.evaluate_case(g, adapted, a))
        self.assertEqual(adapted['result']['items'], c['result']['items'])
        self.assertEqual(c, original)

    def test_values_do_not_change_source_selection(self):
        _, c, _, geometry = self.fixture()
        before = A.adapt_case(c, geometry)['result']['layout']
        c['result']['items'][0].update(name='Wrong', quantity='99', line_total_vnd=123)
        self.assertEqual(A.adapt_case(c, geometry)['result']['layout'], before)

    def test_rejects_unknown_negative_and_duplicate_ids(self):
        _, c, _, geometry = self.fixture()
        for ids in [[[9, 0, 0]], [[-1, 0, 0]], [[0, -1, 0]], [[0, 0, 0], [0, 0, 0]], [[0, 0]]]:
            c['item_source_ids'] = [ids]
            with self.assertRaises(ValueError):
                A.adapt_case(c, geometry)

    def test_requires_evidence_for_every_item(self):
        _, c, _, geometry = self.fixture()
        for evidence in [[], [[]]]:
            c['item_source_ids'] = evidence
            with self.assertRaises(ValueError):
                A.adapt_case(c, geometry)

    def test_corner_fallback_retains_source_id(self):
        _, c, _, geometry = self.fixture()
        node = geometry['blocks'][0]['lines'][0]['elements'][0]
        del node['box']
        node['corners'] = [[0, 0], [8, 0], [8, 8], [0, 8]]
        t = A.adapt_case(c, geometry)['result']['layout']['bands'][0]['tokens'][0]
        self.assertEqual((t['source'], t['box']), ([0, 0, 0], [0, 0, 8, 8]))

    def test_exception_passthrough(self):
        _, c, _, geometry = self.fixture()
        c['error'] = 'synthetic exception'
        self.assertEqual(A.adapt_case(c, geometry), c)


if __name__ == '__main__':
    unittest.main(verbosity=2)
