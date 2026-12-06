"""Join evaluation-only sidecars to Inspector documents. Never used by a parser."""


def attach(payload, labels, evaluation, anchors):
    cases = {(c['id'], c['variant']): c for c in evaluation['cases']}
    expected = {(d['receipt_id'], d['variant']) for d in payload['documents']}
    if set(cases) != expected or len(cases) != len(evaluation['cases']):
        raise ValueError('Evaluation and Inspector capture identities must match exactly')
    ground_truth = {r['id']: r for r in labels['receipts']}
    for doc in payload['documents']:
        doc['ground_truth'] = ground_truth[doc['receipt_id']]
        doc['evaluation'] = cases[doc['receipt_id'], doc['variant']]
        doc['identity_anchors'] = anchors['records'][doc['id']]
        doc['matching_review'] = []
    payload['evaluation_summary'] = {k: v for k, v in evaluation.items() if k != 'cases'}
    payload['limitations'].extend([
        'Labels and source anchors are evaluation-only sidecars, never parser input.',
        'Originals and corrected captures have separate denominators.',
        'Partial references, unreadable fields and missing GT items follow the frozen protocol.',
        'This reusable view omits run-specific adjudication and causal notes; consult the local audit.',
    ])
