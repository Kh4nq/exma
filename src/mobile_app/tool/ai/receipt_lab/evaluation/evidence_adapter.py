"""Serialize candidate source evidence for the frozen evaluator, without labels/anchors.

Each candidate case adds item_source_ids: one list of original [block,line,element]
triples per output item. Supply the immutable saved captures separately. Values,
item order and source identities are preserved; no matching or inference occurs.
"""
import argparse
import copy
import json
import math
import pathlib


def token(geometry, source):
    if (not isinstance(source, list) or len(source) != 3 or
            any(type(i) is not int for i in source)):
        raise ValueError('Source ID must be three integer indices')
    b, l, e = source
    if b < 0 or l < -1 or e < -1 or (l == -1 and e != -1):
        raise ValueError('Invalid source ID')
    try:
        node = geometry['blocks'][b]
        if l >= 0:
            node = node['lines'][l]
        if e >= 0:
            node = node['elements'][e]
    except (IndexError, KeyError) as exc:
        raise ValueError('Unknown source ID') from exc
    box = node.get('box')
    valid = lambda bounds: (isinstance(bounds, list) and len(bounds) == 4 and
                            all(type(x) in (int, float) and math.isfinite(x) for x in bounds) and
                            bounds[2] > bounds[0] and bounds[3] > bounds[1])
    if not valid(box):
        corners = node.get('corners', [])
        if (len(corners) != 4 or any(not isinstance(p, list) or len(p) != 2 or
                any(type(x) not in (int, float) or not math.isfinite(x) for x in p) for p in corners)):
            raise ValueError('Source region has no usable bounds')
        box = [min(p[0] for p in corners), min(p[1] for p in corners),
               max(p[0] for p in corners), max(p[1] for p in corners)]
    if not valid(box) or not node['text'].strip():
        raise ValueError('Source region is empty or has invalid bounds')
    return {'source': source[:], 'text': node['text'].strip(), 'box': box[:],
            'y': (box[1] + box[3])/2}


def adapt_case(case, geometry):
    result = copy.deepcopy(case)
    if case['error'] is not None:
        return result  # Frozen evaluator handles exceptions as empty predictions.
    evidence = result.pop('item_source_ids')
    if len(evidence) != len(result['result']['items']):
        raise ValueError('One evidence list required per output item')
    bands = []
    for ids in evidence:
        if not ids:
            raise ValueError('Cannot invent identity for an item without evidence')
        tokens = [token(geometry, source) for source in ids]
        if len({tuple(t['source']) for t in tokens}) != len(tokens):
            raise ValueError('Duplicate source ID within an item')
        bands.append({'tokens': tokens, 'text': ' '.join(t['text'] for t in tokens),
                      'y': sum(t['y'] for t in tokens)/len(tokens),
                      'height': max(t['box'][3]-t['box'][1] for t in tokens), 'ambiguous': False})
    result['result']['layout'] = {'bands': bands, 'width': geometry['width'], 'glyph_height': None}
    result['result']['rows'] = [{'bands': [i], 'observed_total_vnd': None,
                               'calculated_total_vnd': None, 'issues': ['evidence adapter serialization only']}
                              for i in range(len(bands))]
    result['evidence_adapter'] = 'source-ids/1.0.0; bands are serialization, not reconstructed layout'
    return result


def adapt(predictions, captures):
    raw = {c['id']: c for c in captures['cases']}
    if len(raw) != len(captures['cases']):
        raise ValueError('Duplicate captured receipt IDs')
    result = copy.deepcopy(predictions)
    result['cases'] = [adapt_case(c, raw[c['id']][c['variant']]['geometry']) for c in predictions['cases']]
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ['predictions', 'captures', 'output']:
        parser.add_argument('--'+name, type=pathlib.Path, required=True)
    args = parser.parse_args()
    if args.output.exists():
        raise FileExistsError('Use a new output file')
    read = lambda p: json.loads(p.read_text(encoding='utf-8-sig'))
    output = adapt(read(args.predictions), read(args.captures))
    with args.output.open('x', encoding='utf-8') as stream:
        stream.write(json.dumps(output, ensure_ascii=False, indent=2)+'\n')
