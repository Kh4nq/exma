"""Synthetic identity checks for Inspector assembly; no parser execution."""
import copy
import importlib.util
import pathlib
import tempfile
import unittest

LAB = pathlib.Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('build_view', LAB/'build_view.py')
V = importlib.util.module_from_spec(spec)
spec.loader.exec_module(V)
FIXTURES = LAB/'tests/fixtures'
SCRATCH = LAB.parents[4]/'tmp'


class Views(unittest.TestCase):
    def fixture(self):
        captures = V.read(FIXTURES/'captures.synthetic.json')
        tokens = [{'source': [0, 0, i], 'text': e['text'], 'box': e['box']}
                  for i, e in enumerate(captures['cases'][0]['before']['geometry']['blocks'][0]['lines'][0]['elements'])]
        replay = {'source_commit': 'synthetic-only', 'cases': [{
            'id': 'synthetic-basic', 'variant': 'before', 'error': None,
            'result': {'layout': {'bands': [{'tokens': tokens}]}}}]}
        return captures, replay, V.read(FIXTURES/'images.synthetic.json')

    def test_source_identity_and_input_immutability(self):
        captures, replay, images = self.fixture()
        before = copy.deepcopy((captures, replay, images))
        with tempfile.TemporaryDirectory(dir=SCRATCH) as out:
            d = V.diagnostic(captures, replay, images, FIXTURES, pathlib.Path(out))
            self.assertEqual(d['documents'][0]['parser'], replay['cases'][0]['result'])
            self.assertEqual(len(d['documents']), 1)
        self.assertEqual((captures, replay, images), before)

    def test_wrong_source_text_rejected(self):
        captures, replay, images = self.fixture()
        replay['cases'][0]['result']['layout']['bands'][0]['tokens'][0]['text'] = 'Wrong source'
        with self.assertRaises(ValueError):
            V.diagnostic(captures, replay, images, FIXTURES, LAB)

    def test_duplicate_capture_rejected(self):
        captures, replay, images = self.fixture()
        replay['cases'] *= 2
        with self.assertRaises(ValueError):
            V.diagnostic(captures, replay, images, FIXTURES, LAB)

    def test_script_payload_cannot_close_script_tag(self):
        with tempfile.TemporaryDirectory(dir=SCRATCH) as out:
            p = pathlib.Path(out)/'data.js'
            V.script(p, 'TEST', {'text': '</script><script>'})
            self.assertNotIn('<', p.read_text(encoding='utf-8'))


if __name__ == '__main__':
    unittest.main(verbosity=2)
