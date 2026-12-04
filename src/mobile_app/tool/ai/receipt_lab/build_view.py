"""Build a local, offline Inspector in a NEW directory. No OCR/parser execution.

Diagnostic inputs: saved captures, P01-compatible replay, and an image map JSON
{ "receipt-id/before": "path relative to image-map JSON", ... }.
Annotation inputs: schema-compatible annotations; image paths resolve from the
input file directory, or --image-base. Annotation identities remain unchanged.
"""
import argparse
import hashlib
import json
import os
import pathlib
import shutil
import subprocess

HERE = pathlib.Path(__file__).resolve().parent


def read(path):
    return json.loads(path.read_text(encoding='utf-8-sig'))


def script(path, variable, value):
    # Payload is generated only in the user's local output directory.
    text = json.dumps(value, ensure_ascii=False).replace('<', '\\u003c')
    path.write_text(f'window.{variable} = {text};\n', encoding='utf-8')


def image_url(image, output):
    return pathlib.Path(os.path.relpath(image, output)).as_posix()


def diagnostic(captures, replay, images, image_base, output):
    raw_cases = {c['id']: c for c in captures['cases']}
    documents = []
    seen = set()
    for case in replay['cases']:
        ident, variant = case['id'], case['variant']
        key = ident + '/' + variant
        if key in seen:
            raise ValueError('Duplicate capture: ' + key)
        seen.add(key)
        if case['error'] is not None:
            raise ValueError('Inspector requires a successful replay: ' + key)
        raw = raw_cases[ident][variant]
        geometry = raw['geometry']
        result = case['result']
        for band in (result['layout'] or {}).get('bands', []):
            for token in band['tokens']:
                block, line, element = token['source']
                node = geometry['blocks'][block]
                if line >= 0:
                    node = node['lines'][line]
                if element >= 0:
                    node = node['elements'][element]
                if token['text'] != node['text'].strip():
                    raise ValueError('Source identity/text mismatch: ' + key)
        image = (image_base / images[key]).resolve()
        digest = hashlib.sha256(image.read_bytes()).hexdigest()
        documents.append({
            'id': key, 'receipt_id': ident, 'variant': variant,
            'image': image_url(image, output),
            'image_check': {'sha256': digest, 'exif_orientation': 'not checked; use upright capture frame'},
            'metadata': {}, 'ocr': raw, 'parser': result,
            'trace': case.get('trace', []),
            'historical_correction_decision': raw_cases[ident].get('decision'),
        })
    if not documents:
        raise ValueError('No captures')
    return {'run': output.name, 'source_commit': replay['source_commit'],
            'documents': documents, 'limitations': [
                'Saved OCR only; no Android latency or accuracy claim from replay.',
                'Token IDs retain the original block/line/element indices.',
                'Band unions are display geometry; trace contains only recorded events.',
                'Browser checks decoded image dimensions; image orientation must match capture coordinates.',
                'Hashes identify supplied files; they do not establish dataset authority.',
            ]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mode', choices=['diagnostic', 'annotation', 'evaluation'])
    parser.add_argument('--output', type=pathlib.Path, required=True)
    parser.add_argument('--captures', type=pathlib.Path)
    parser.add_argument('--replay', type=pathlib.Path)
    parser.add_argument('--images', type=pathlib.Path)
    parser.add_argument('--annotations', type=pathlib.Path)
    parser.add_argument('--image-base', type=pathlib.Path)
    parser.add_argument('--evaluation', type=pathlib.Path)
    parser.add_argument('--anchors', type=pathlib.Path)
    args = parser.parse_args()
    output = args.output.resolve()
    if output.exists():
        raise FileExistsError('Use a NEW output directory')
    assets = HERE / ('annotation' if args.mode == 'annotation' else 'diagnostic')
    if args.mode == 'annotation':
        if not args.annotations:
            parser.error('--annotations required')
        subprocess.run(['node', str(HERE/'annotation/validate.cjs'), str(args.annotations)], check=True)
        seed = read(args.annotations)
        base = (args.image_base or args.annotations.resolve().parent).resolve()
        mapping = {}
        for receipt in seed['receipts']:
            image = (base/receipt['image']).resolve()
            if hashlib.sha256(image.read_bytes()).hexdigest() != receipt['image_sha256']:
                raise ValueError('Image hash mismatch: ' + receipt['id'])
            mapping[receipt['id']] = image_url(image, output)
        shutil.copytree(assets, output)
        script(output/'schema.js', 'ANNOTATION_SCHEMA', read(HERE/'annotation/schema.json'))
        script(output/'data.js', 'ANNOTATION_SEED', seed)
        with (output/'data.js').open('a', encoding='utf-8') as stream:
            stream.write('window.ANNOTATION_IMAGES = ' + json.dumps(mapping).replace('<', '\\u003c') + ';\n')
        shutil.copyfile(args.annotations, output/'annotations.seed.json')
    else:
        if not all([args.captures, args.replay, args.images]):
            parser.error('--captures, --replay and --images required')
        payload = diagnostic(read(args.captures), read(args.replay), read(args.images),
                             args.images.resolve().parent, output)
        if args.mode == 'evaluation':
            if not all([args.annotations, args.evaluation, args.anchors]):
                parser.error('--annotations, --evaluation and --anchors required')
            from evaluation.view import attach
            attach(payload, read(args.annotations), read(args.evaluation), read(args.anchors))
        shutil.copytree(assets, output)
        if args.mode == 'evaluation':
            shutil.copyfile(HERE/'evaluation/index.html', output/'index.html')
            shutil.copyfile(HERE/'evaluation/evaluation.js', output/'evaluation.js')
        script(output/'data.js', 'INSPECTOR_DATA', payload)
    print('Built local Inspector:', output)


if __name__ == '__main__':
    main()
