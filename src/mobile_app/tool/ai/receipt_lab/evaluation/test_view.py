import copy
import unittest
from view import attach


class EvaluationView(unittest.TestCase):
    def fixture(self):
        payload = {'documents': [{'id': 'test/before', 'receipt_id': 'test', 'variant': 'before'}], 'limitations': []}
        labels = {'receipts': [{'id': 'test', 'items': []}]}
        evaluation = {'cases': [{'id': 'test', 'variant': 'before'}], 'main_originals': {'receipts': 1}}
        anchors = {'records': {'test/before': {'items': []}}}
        return payload, labels, evaluation, anchors

    def test_join_retains_supplied_sidecars_and_separate_summary(self):
        p, g, e, a = self.fixture()
        before = copy.deepcopy((g, e, a))
        attach(p, g, e, a)
        self.assertEqual(p['documents'][0]['ground_truth'], g['receipts'][0])
        self.assertEqual(p['documents'][0]['evaluation'], e['cases'][0])
        self.assertNotIn('cases', p['evaluation_summary'])
        self.assertEqual((g, e, a), before)

    def test_missing_capture_rejected(self):
        p, g, e, a = self.fixture()
        e['cases'] = []
        with self.assertRaises(ValueError):
            attach(p, g, e, a)

    def test_duplicate_evaluation_capture_rejected(self):
        p, g, e, a = self.fixture()
        e['cases'] *= 2
        with self.assertRaises(ValueError):
            attach(p, g, e, a)


if __name__ == '__main__':
    unittest.main(verbosity=2)
