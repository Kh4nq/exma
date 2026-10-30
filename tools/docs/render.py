"""Repo-wide Markdown -> styled PDF. Content structure belongs to each document."""
from __future__ import annotations

import argparse
from html import escape
import os
from pathlib import Path
import re
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
os.environ.setdefault('PLAYWRIGHT_BROWSERS_PATH', str(ROOT / '.cache/docs-browser'))

import pypandoc
from playwright.sync_api import sync_playwright
from pypdf import PdfReader, PdfWriter
from pypdf.generic import ArrayObject, NameObject
import yaml


def metadata(source: Path) -> dict:
    text = source.read_text(encoding='utf-8-sig')
    match = re.match(r'\A---\s*\n(.*?)\n(?:---|\.\.\.)\s*(?:\n|$)', text, re.S)
    data = yaml.safe_load(match[1]) if match else {}
    if data is not None and not isinstance(data, dict):
        raise ValueError('YAML front matter must be a mapping.')
    return data or {}


def config_for(source: Path, args) -> dict:
    config_path = args.config.resolve()
    config = yaml.safe_load(config_path.read_text(encoding='utf-8')) or {}
    if not isinstance(config, dict):
        raise ValueError('Style configuration must be a mapping.')
    if config.get('logo'):
        config['logo'] = (config_path.parent / config['logo']).resolve().as_uri()
    meta = metadata(source)
    # Only presentation fields are read; text in documents is never executed.
    for key in ('title', 'project', 'cover-project', 'course', 'department', 'faculty', 'institution'):
        if key in meta:
            config[key] = meta[key]
    presentation = meta.get('render', {})
    if not isinstance(presentation, dict):
        raise ValueError('The render field in YAML must be a mapping.')
    allowed = {'cover', 'toc', 'toc-depth', 'paper', 'landscape', 'section-page-breaks', 'footer'}
    config.update({k: v for k, v in presentation.items() if k in allowed})
    config['title'] = args.title or config.get('title') or source.stem.replace('_', ' ')
    if args.no_cover:
        config['cover'] = False
    if args.no_toc:
        config['toc'] = False
    if args.landscape:
        config['landscape'] = True
    if config.get('paper') not in ('A4', 'Letter'):
        raise ValueError('paper must be A4 or Letter.')
    if not 1 <= int(config.get('toc-depth', 3)) <= 6:
        raise ValueError('toc-depth must be between 1 and 6.')
    return config


def document(content: str, source: Path, config: dict, classes='') -> str:
    css = (HERE / 'theme.css').read_text(encoding='utf-8')
    # Fit the cover to the same printable height in either orientation.
    height = (8.5 if config['paper'] == 'Letter' else 8.2677) if config['landscape'] else (11 if config['paper'] == 'Letter' else 11.6929)
    css += f'\n.cover {{ height: {height - 1.5:.4f}in; }}'
    return f'''<!doctype html><html lang="vi"><head><meta charset="utf-8">
<base href="{escape(source.parent.as_uri() + '/', quote=True)}">
<title>{escape(str(config['title']))}</title><style>{css}</style></head>
<body class="{classes}">{content}</body></html>'''


def chrome_pdf(page, html: str, path: Path, config: dict, header_footer=False):
    path.with_suffix('.html').write_text(html, encoding='utf-8')
    page.goto(path.with_suffix('.html').as_uri(), wait_until='networkidle')
    page.emulate_media(media='print')
    page.evaluate('document.fonts.ready')
    broken = page.locator('img').evaluate_all('(xs) => xs.filter(x => !x.complete || !x.naturalWidth).map(x => x.getAttribute("src"))')
    if broken:
        raise ValueError('Missing/unreadable image(s): ' + ', '.join(broken))
    overflow = page.evaluate('''() => [...document.querySelectorAll('table, pre, img')]
      .filter(e => e.getBoundingClientRect().right > document.body.getBoundingClientRect().right + 2)
      .map(e => e.tagName)''')
    if overflow:
        raise ValueError('Content exceeds page width: ' + ', '.join(overflow))
    header = f'''<div style="-webkit-print-color-adjust:exact; print-color-adjust:exact; color:#111; font: bold 9pt 'Times New Roman',serif; width:100%; margin:0 .65in; display:flex; border-bottom:1px solid #0070c0;">
<span style="background:#0070c0; color:white; padding:2px 6px; flex:1;">{escape(str(config['course']))}</span>
<span style="padding:2px 6px; flex:1; text-align:right;">{escape(str(config['title']))}</span></div>'''
    footer = f'''<div style="-webkit-print-color-adjust:exact; print-color-adjust:exact; color:#111; font:9pt 'Times New Roman',serif; width:100%; margin:0 .65in; display:flex; border-top:1px solid #0070c0;">
<span style="flex:1; padding:2px 6px;">{escape(str(config['footer']))}</span>
<span class="pageNumber" style="background:#0070c0;color:white;min-width:38px;text-align:center;padding:2px 6px;"></span></div>'''
    page.pdf(path=str(path), format=config['paper'], landscape=config['landscape'],
             print_background=True, display_header_footer=header_footer,
             header_template=header if header_footer else '',
             footer_template=footer if header_footer else '',
             margin={'top': '.85in', 'bottom': '.65in', 'left': '.65in', 'right': '.65in'},
             outline=True, tagged=True)


def outline_rows(reader: PdfReader):
    rows = []
    def walk(items, level=1):
        for item in items:
            if isinstance(item, list):
                walk(item, level + 1)
            else:
                page = reader.get_destination_page_number(item)
                if page is not None:
                    rows.append((level, item.title, page))
    walk(reader.outline)
    return rows


def render(source: Path, target: Path, args, browser):
    config = config_for(source, args)
    # Pandoc supports pipe/simple/multiline tables, heading IDs, footnotes and math.
    body = pypandoc.convert_file(str(source), 'html5', format='markdown',
                                extra_args=['--wrap=none', '--mathml'])
    classes = 'section-breaks' if config['section-page-breaks'] else ''
    with tempfile.TemporaryDirectory(prefix='render-', dir=ROOT / 'tmp') as temp:
        temp = Path(temp)
        page = browser.new_page(java_script_enabled=False,
                                viewport={'width': 816 if not config['landscape'] else 1056, 'height': 1056})
        page.set_default_timeout(20000)
        try:
            body_html = document(body, source, config, classes)
            # Make existing section numbers prominent without adding/renumbering headings.
            page.set_content(body_html)
            page.locator('h1').evaluate_all('''hs => hs.forEach(h => {
              const m = h.textContent.match(/^(\\d+)[.)]?\\s+/);
              if (m) { const n = document.createElement('span'); n.className='section-number';
                n.textContent=m[1]+' '; const rest=document.createElement('span');
                rest.textContent=h.textContent.slice(m[0].length); h.replaceChildren(n, rest); }
            })''')
            body_html = page.content()
            body_path = temp / 'body.pdf'
            chrome_pdf(page, body_html, body_path, config, True)
            body_reader = PdfReader(body_path)
            rows = [r for r in outline_rows(body_reader) if r[0] <= int(config['toc-depth'])]
            parts = []
            if config['cover']:
                logo = f'<img class="cover-logo" src="{escape(config["logo"], quote=True)}">' if config.get('logo') else ''
                content = f'''<div class="cover"><div class="cover-project">{escape(str(config.get('cover-project', config['project'])))}</div>
<div class="cover-title">{escape(str(config['title']))}</div><div class="cover-institution">{logo}
{escape(str(config['department']))}<br>{escape(str(config['faculty']))}<br>{escape(str(config['institution']))}</div></div>'''
                cover_path = temp / 'cover.pdf'
                chrome_pdf(page, document(content, source, config), cover_path, config)
                parts.append(cover_path)
            toc_path = None
            if config['toc'] and rows:
                content = '<div class="toc-title">MỤC LỤC</div>'
                for i, (level, title, number) in enumerate(rows):
                    content += f'''<a class="toc-row level-{level}" style="padding-left:{(level-1)*14}pt" href="https://toc.invalid/{i}">
<span class="label">{escape(title)}</span><span class="dots"></span><span>{number+1}</span></a>'''
                toc_path = temp / 'toc.pdf'
                chrome_pdf(page, document(content, source, config), toc_path, config)
                parts.append(toc_path)
            writer = PdfWriter()
            for part in parts:
                writer.append(str(part), import_outline=False)
            offset = len(writer.pages)
            writer.append(str(body_path))
            # Replace TOC web-link placeholders with real local PDF destinations.
            for pdf_page in writer.pages[:offset]:
                for ref in pdf_page.get('/Annots', []):
                    annotation = ref.get_object()
                    action = annotation.get('/A', {})
                    uri = str(action.get('/URI', ''))
                    if uri.startswith('https://toc.invalid/'):
                        index = int(uri.rsplit('/', 1)[-1])
                        annotation.pop('/A', None)
                        annotation[NameObject('/Dest')] = ArrayObject([
                            writer.pages[offset + rows[index][2]].indirect_reference, NameObject('/Fit')])
            writer.add_metadata({'/Title': str(config['title']), '/Author': str(config['project'])})
            # Logical labels match the footer; cover/TOC are separate from body page 1.
            if offset:
                writer.set_page_label(0, offset - 1, style='/r')
            writer.set_page_label(offset, len(writer.pages) - 1, style='/D')
            target.parent.mkdir(parents=True, exist_ok=True)
            staging = target.with_suffix('.pdf.tmp')
            try:
                writer.write(str(staging))
                staging.replace(target)
            finally:
                staging.unlink(missing_ok=True)
            print(f'OK {source} -> {target} ({len(writer.pages)} pages)')
        finally:
            page.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', nargs='?', type=Path, help='Any Markdown file; structure is unrestricted')
    parser.add_argument('--all', type=Path, metavar='DIRECTORY', help='Recursively render Markdown files')
    parser.add_argument('--output-dir', type=Path, default=ROOT / 'build/docs')
    parser.add_argument('--config', type=Path, default=HERE / 'style.yaml')
    parser.add_argument('--title')
    parser.add_argument('--no-cover', action='store_true')
    parser.add_argument('--no-toc', action='store_true')
    parser.add_argument('--landscape', action='store_true')
    args = parser.parse_args()
    if bool(args.source) == bool(args.all):
        parser.error('Provide either a Markdown file or --all DIRECTORY.')
    if args.all:
        base = args.all.resolve()
        if not base.is_dir():
            parser.error(f'Not a directory: {base}')
        sources = sorted(base.rglob('*.md'))
        sources = [p for p in sources if not any(x in {'.git', '.cache', 'node_modules', '.venv-docs', 'build', 'tmp'} for x in p.relative_to(base).parts)]
    else:
        sources = [args.source.resolve()]
        base = ROOT if sources[0].is_relative_to(ROOT) else sources[0].parent
    if not sources:
        parser.error('No Markdown files found.')
    if any(not p.is_file() or p.suffix.lower() != '.md' for p in sources):
        parser.error('Source must be an existing .md file.')
    (ROOT / 'tmp').mkdir(exist_ok=True)
    failed = []
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(timeout=30000)
        try:
            for source in sources:
                target = args.output_dir.resolve() / source.relative_to(base).with_suffix('.pdf')
                try:
                    render(source, target, args, browser)
                except Exception as error:
                    failed.append(source)
                    print(f'FAILED {source}: {error}', file=sys.stderr)
        finally:
            browser.close()
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
