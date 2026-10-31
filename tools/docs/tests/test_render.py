"""End-to-end checks for structure independence and PDF navigation."""
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from pypdf import PdfReader

ROOT = Path(__file__).resolve().parents[3]
RENDER = ROOT / 'tools/docs/render.py'


class RenderIntegrationTests(unittest.TestCase):
    def invoke(self, *args):
        return subprocess.run([sys.executable, str(RENDER), *map(str, args)],
                              cwd=ROOT, capture_output=True, encoding='utf-8',
                              errors='replace', timeout=120)

    def test_batch_different_structures_and_real_toc_destinations(self):
        with tempfile.TemporaryDirectory(dir=ROOT / 'tmp') as temp:
            temp = Path(temp)
            source = temp / 'source'
            source.mkdir()
            (source / 'proposal.md').write_text('''---
title: Kiểm tra bố cục
---
# 1 Phạm vi {#scope}

Nguyễn Phước Khang. Nội dung minh họa.

# 2 Đánh giá

Quay về [phạm vi](#scope).
''', encoding='utf-8')
            (source / 'logs').mkdir()
            # An unrelated document: starts at h2, no numeric section labels,
            # contains a table spanning multiple pages and a long code block.
            table = '\n'.join(f'| ROW-{i:03} | Dữ liệu kiểm tra tiếng Việt |' for i in range(100))
            code = '\n'.join(f'print("CODE-{i:03}")' for i in range(120))
            (source / 'logs' / 'proposal.md').write_text(
                '---\nrender:\n  cover: false\n  section-page-breaks: false\n---\n'
                '## Nhật ký độc lập\n\n| Mã | Nội dung |\n| --- | --- |\n'
                + table + '\n\n### Mã nguồn\n\n```python\n' + code + '\n```\n', encoding='utf-8')
            out = temp / 'out'
            result = self.invoke('--all', source, '--output-dir', out)
            self.assertEqual(result.returncode, 0, result.stderr)
            first = PdfReader(out / 'proposal.pdf')
            text = '\n'.join(p.extract_text() for p in first.pages)
            self.assertIn('Nguyễn Phước Khang', text)
            self.assertIn('MỤC LỤC', text)
            self.assertEqual(first.page_labels[2], '1')
            toc_links = [ref.get_object() for ref in first.pages[1].get('/Annots', [])]
            destinations = [a['/Dest'][0].idnum for a in toc_links if '/Dest' in a]
            self.assertIn(first.pages[2].indirect_reference.idnum, destinations)
            self.assertIn(first.pages[3].indirect_reference.idnum, destinations)
            second = PdfReader(out / 'logs/proposal.pdf')
            text = '\n'.join(p.extract_text() for p in second.pages)
            for token in ['Nhật ký độc lập', 'ROW-000', 'ROW-099', 'CODE-000', 'CODE-119']:
                self.assertIn(token, text)
            self.assertNotIn('Đánh giá', text)
            self.assertGreater(len(second.pages), 3)
            self.assertTrue(any('/Dest' in ref.get_object() for p in first.pages[2:]
                                for ref in p.get('/Annots', [])))

    def test_missing_image_preserves_existing_pdf_and_reports_failure(self):
        with tempfile.TemporaryDirectory(dir=ROOT / 'tmp') as temp:
            temp = Path(temp)
            source = temp / 'missing.md'
            source.write_text('# Hình\n\n![minh chứng](missing.png)\n', encoding='utf-8')
            out = temp / 'out'
            # A single source inside the repo retains its repo-relative path.
            target = out / source.relative_to(ROOT).with_suffix('.pdf')
            target.parent.mkdir(parents=True)
            target.write_bytes(b'previous output')
            result = self.invoke(source, '--output-dir', out)
            self.assertEqual(result.returncode, 1)
            self.assertIn('missing.png', result.stderr)
            self.assertEqual(target.read_bytes(), b'previous output')


if __name__ == '__main__':
    unittest.main()
