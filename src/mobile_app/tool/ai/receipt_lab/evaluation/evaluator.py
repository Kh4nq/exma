"""Offline evidence-anchored, one-to-one evaluation. No parser/OCR execution.
Usage: python evaluator.py --labels frozen-labels.json --anchors identity-anchors.json
  --predictions <P01-compatible replay.json> --manifest <input manifest.csv> --output <NEW.json>
"""
import argparse,collections,csv,datetime,json,pathlib,re,unicodedata
from decimal import Decimal,InvalidOperation
FIELDS={'name':'name','quantity':'quantity','unit_price':'unit_price_vnd','line_total':'line_total_vnd'}
def text(s):return ' '.join(unicodedata.normalize('NFC',str(s)).casefold().split()) if s is not None else None
def folded(s):return ' '.join(re.sub('[^a-z0-9]',' ',''.join(c for c in unicodedata.normalize('NFD',text(s).replace('đ','d')) if not unicodedata.combining(c))).split()) if s is not None else None
def numeric(s):
    if s is None:return None
    try:
        d=Decimal(str(s));return d if d.is_finite() else None
    except InvalidOperation:return None
def same(a,b,k):return numeric(a)==numeric(b) and numeric(a) is not None if k in ['quantity','unit_price','line_total','total'] else text(a)==text(b)
def date_parts(s):
    if not s:return None
    s=str(s).strip();iso=re.fullmatch(r'(\d{4})-(\d{2})-(\d{2})',s)
    m=re.fullmatch(r'(\d{1,2})\s*[-./]\s*(\d{1,2})\s*[-./]\s*(\d{2}|\d{4})',s)
    en=re.fullmatch(r'(\d{1,2})\s+([A-Za-z]{3})\s+(\d{2}|\d{4})',s)
    if iso:y,mo,d=iso.groups()
    elif m:d,mo,y=m.groups()
    elif en:
        d,mo,y=en.groups();months={v:i for i,v in enumerate(['jan','feb','mar','apr','may','jun','jul','aug','sep','oct','nov','dec'],1)}
        if mo.lower() not in months:return None
        mo=str(months[mo.lower()])
    else:return None
    if not 1<=int(mo)<=12 or not 1<=int(d)<=31:return None
    if len(y)==4:
        try:datetime.date(int(y),int(mo),int(d))
        except ValueError:return None
    return {'year':int(y),'month':int(mo),'day':int(d),'year_digits':len(y)}
def inside(x,y,poly):
    if not poly:return True
    yes=False
    for (a,b),(c,d) in zip(poly,poly[1:]+poly[:1]):
        if (b>y)!=(d>y) and x<(c-a)*(y-b)/(d-b)+a:yes=not yes
    return yes
def token_key(t):return '/'.join(map(str,t['source']))
def pred_sources(result,poly):
    out=[]
    for i,item in enumerate(result['items']):
        row=result.get('rows',[])[i] if i<len(result.get('rows',[])) else None
        tokens=[]
        if row and result.get('layout'):
            for b in row['bands']:tokens+=result['layout']['bands'][b]['tokens']
        valid=[t for t in tokens if inside((t['box'][0]+t['box'][2])/2,(t['box'][1]+t['box'][3])/2,poly)]
        out.append({'pred_index':i,'tokens':set(token_key(t) for t in valid),
            'out_of_scope':bool(poly and tokens and not valid),'mixed_scope':bool(poly and valid and len(valid)<len(tokens)),
            'evidence_missing':not tokens})
    return out
def assignment(cost):
    """Rectangular Hungarian minimization; deterministic ascending column ties."""
    if not cost:return []
    n,m=len(cost),len(cost[0]);assert n<=m
    u=[0.]*(n+1);v=[0.]*(m+1);p=[0]*(m+1);way=[0]*(m+1)
    for i in range(1,n+1):
        p[0]=i;j0=0;mins=[float('inf')]*(m+1);used=[False]*(m+1)
        while True:
            used[j0]=True;i0=p[j0];delta=float('inf');j1=0
            for j in range(1,m+1):
                if used[j]:continue
                cur=cost[i0-1][j-1]-u[i0]-v[j]
                if cur<mins[j]:mins[j]=cur;way[j]=j0
                if mins[j]<delta:delta=mins[j];j1=j
            for j in range(m+1):
                if used[j]:u[p[j]]+=delta;v[j]-=delta
                else:mins[j]-=delta
            j0=j1
            if p[j0]==0:break
        while True:
            j1=way[j0];p[j0]=p[j1];j0=j1
            if j0==0:break
    return sorted((p[j]-1,j-1) for j in range(1,m+1) if p[j])
def match(anchor_items,sources,threshold=.5):
    gs=[set(token_key(t) for t in g['tokens']) for g in anchor_items];edges=[];cost=[]
    for gi,g in enumerate(gs):
        row=[]
        for p in sources:
            overlap=len(g&p['tokens']);score=2*overlap/(len(g)+len(p['tokens'])) if g or p['tokens'] else 0
            eligible=not p['out_of_scope'] and overlap>=min(2,len(g)) and bool(g) and score>=threshold
            edges.append({'gt_index':gi,'pred_index':p['pred_index'],'intersection':overlap,'gt_tokens':len(g),'pred_tokens':len(p['tokens']),'score':score,'eligible':eligible})
            row.append(-1000-score if eligible else 1000000)
        cost.append(row+[0]*len(gs))
    pairs=[(g,p) for g,p in assignment(cost) if p<len(sources) and cost[g][p]<0]
    return pairs,edges
def judge(f,pv,key,matched=True,partial=False):
    state=f['state'];record={'state':state,'reference':f['value'],'prediction':pv,'scorable':False,'correct':None}
    if state in ['unreadable','unassessed']:
        record['status']='unscorable_populated' if pv is not None else 'unscorable_blank';return record
    if partial:
        record.update(status='partial_name_reference',reference_exact=matched and same(f['value'],pv,'name'),folded_prefix=matched and bool(pv) and folded(pv).startswith(folded(f['value'])));return record
    record['scorable']=True
    record['correct']=matched and (pv is None if state=='absent' else same(f['value'],pv,key))
    record['status']='correct' if record['correct'] else 'missed_item' if not matched else 'unexpected_value' if state=='absent' else 'missing' if pv is None else 'wrong_value'
    if state=='visible' and key in ['unit_price','line_total','total'] and pv is not None:
        a,b=numeric(pv),numeric(f['value'])
        record['signed_error_vnd']=str(a-b) if a is not None and b is not None else None
    return record
def evaluate_case(gt,case,anchor,threshold=.5):
    r=case['result'];sources=pred_sources(r,anchor.get('scope_polygon'));pairs,edges=match(anchor['items'],sources,threshold)
    gp=dict(pairs);pg={p:g for g,p in pairs};records=[]
    for gi,g in enumerate(gt['items']):
        pi=gp.get(gi);p=r['items'][pi] if pi is not None else None
        fields={k:judge(g['fields'][k],p.get(pk) if p else None,k,p is not None,g['id'] in anchor.get('partial_name_refs',[]) and k=='name') for k,pk in FIELDS.items()}
        eligible=[e for e in edges if e['gt_index']==gi and e['eligible']]
        near=[e for e in edges if e['gt_index']==gi and e['intersection'] and abs(e['score']-threshold)<=.1]
        shared=any(sum(e['eligible'] and e['pred_index']==pi for e in edges)>1 for _ in [0]) if pi is not None else False
        records.append({'gt_index':gi,'gt_id':g['id'],'pred_index':pi,'fields':fields,
            'eligible_edges':eligible,'near_threshold_edges':near,'ambiguous':len(eligible)>1 or shared,
            'full_row_eligible':all(f['scorable'] for f in fields.values()),
            'full_row_exact':p is not None and all(f['scorable'] and f['correct'] for f in fields.values()),
            'observed_fields_exact':p is not None and any(f['scorable'] for f in fields.values()) and all(f['correct'] for f in fields.values() if f['scorable'])})
    fp=[s['pred_index'] for s in sources if not s['out_of_scope'] and s['pred_index'] not in pg]
    wrong=[];without=[];reviewed=[];correct_on_observed=[];unknown_only=[]
    for pi,p in enumerate(r['items']):
        if sources[pi]['out_of_scope']:continue
        if p['needs_review']:reviewed.append(pi)
        rr=records[pg[pi]] if pi in pg else None
        knownwrong=pi in fp or any(f['scorable'] and not f['correct'] for f in rr['fields'].values())
        if knownwrong:
            wrong.append(pi)
            if not p['needs_review']:without.append(pi)
        elif any(f['scorable'] for f in rr['fields'].values()):correct_on_observed.append(pi)
        else:unknown_only.append(pi)
    metadata={}
    for name,pk in [('merchant','merchant'),('purchase_date','purchase_date'),('total','printed_vnd')]:
        f=gt['fields'][name];pv=r[pk]
        if name=='purchase_date' and f['state']=='visible':
            a,b=date_parts(f['value']),date_parts(pv)
            partial=a and a['year_digits']==2
            rec={'state':f['state'],'reference':f['value'],'prediction':pv,'scorable':not partial,'correct':None,'status':'partial_date_reference' if partial else 'wrong_value'}
            eq=bool(a and b and a['day']==b['day'] and a['month']==b['month'] and (a['year']==b['year'] if not partial else a['year']==b['year']%100))
            if partial:rec['observed_components_correct']=eq
            else:rec.update(correct=eq,status='correct' if eq else 'missing' if pv is None else 'wrong_value')
            metadata[name]=rec
        else:metadata[name]=judge(f,pv,'name' if name=='merchant' else 'total')
    metadata['printed_total_equals_subtotal_only']=bool(gt['fields']['subtotal']['state']=='visible' and r['printed_vnd'] is not None and numeric(r['printed_vnd'])==numeric(gt['fields']['subtotal']['value']) and metadata['total'].get('correct') is False)
    return {'id':gt['id'],'variant':case['variant'],'tp':len(pairs),'fp':len(fp),'fn':len(gt['items'])-len(pairs),
        'predicted_items':len(r['items']),'in_scope_predictions':sum(not s['out_of_scope'] for s in sources),
        'ignored_out_of_scope':[s['pred_index'] for s in sources if s['out_of_scope']],
        'mixed_scope_predictions':[s['pred_index'] for s in sources if s['mixed_scope']],
        'missing_evidence_predictions':[s['pred_index'] for s in sources if s['evidence_missing']],
        'matches':records,'false_positive_indices':fp,'edges':edges,'metadata':metadata,
        'review':{'reviewed_indices':reviewed,'known_wrong_pred_indices':wrong,'wrong_without_review_indices':without,
            'correct_on_observed_indices':correct_on_observed,'unknown_only_indices':unknown_only,
            'receipt_flagged':r['status']!='readyForReview'},'parser_status':r['status']}
def ratio(n,d):return {'correct':n,'denominator':d,'rate':n/d if d else None}
def aggregate(cases):
    tp,fp,fn=(sum(c[k] for c in cases) for k in ['tp','fp','fn']);fields={};absences={};visible_records={}
    for key in FIELDS:
        fs=[m['fields'][key] for c in cases for m in c['matches']];vs=[f for f in fs if f['scorable'] and f['state']=='visible'];ab=[f for f in fs if f['state']=='absent']
        fields[key]={**ratio(sum(f['correct'] for f in vs),len(vs)),'missing':sum(f['status']=='missing' for f in vs),'wrong_value':sum(f['status']=='wrong_value' for f in vs),'missed_item':sum(f['status']=='missed_item' for f in vs),'excluded_unreadable_unassessed':sum(f['state'] in ['unreadable','unassessed'] for f in fs),'excluded_partial_name':sum(f['status']=='partial_name_reference' for f in fs)}
        absences[key]=ratio(sum(f['correct'] is True for f in ab),len(ab));visible_records[key]=vs
    rows=[m for c in cases for m in c['matches']];full=[m for m in rows if m['full_row_eligible']]
    meta={k:ratio(sum(c['metadata'][k]['correct'] is True for c in cases if c['metadata'][k]['scorable'] and c['metadata'][k]['state']=='visible'),sum(c['metadata'][k]['scorable'] and c['metadata'][k]['state']=='visible' for c in cases)) for k in ['merchant','purchase_date','total']}
    def count_review(key):return sum(len(c['review'][key]) for c in cases)
    n=sum(c['in_scope_predictions'] for c in cases);wrong=count_review('known_wrong_pred_indices');unflag=count_review('wrong_without_review_indices');reviewed=count_review('reviewed_indices')
    money=[]
    for key in ['unit_price','line_total']:
        money += [f for f in visible_records[key] if f['status']=='wrong_value']
    silent_fields=collections.Counter()
    for c in cases:
        for m in c['matches']:
            if m['pred_index'] in c['review']['wrong_without_review_indices']:
                for k,f in m['fields'].items():
                    if f['scorable'] and not f['correct']:silent_fields[k]+=1
    bad_receipts=[c for c in cases if c['fp'] or c['fn'] or any(f['scorable'] and not f['correct'] for m in c['matches'] for f in m['fields'].values()) or any(c['metadata'][k]['scorable'] and c['metadata'][k]['correct'] is False for k in ['merchant','purchase_date','total'])]
    namefs=[m['fields']['name'] for c in cases for m in c['matches'] if m['fields']['name']['state']=='visible' and m['fields']['name']['status']!='partial_name_reference']
    item_bad=[c for c in cases if c['fp'] or c['fn'] or any(f['scorable'] and not f['correct'] for m in c['matches'] for f in m['fields'].values())]
    return {'receipts':len(cases),'items':{'tp':tp,'fp':fp,'fn':fn,'precision':tp/(tp+fp) if tp+fp else None,'recall':tp/(tp+fn) if tp+fn else None,'f1':2*tp/(2*tp+fp+fn) if 2*tp+fp+fn else None},
        'field_accuracy_visible_end_to_end':fields,'absent_preservation_end_to_end':absences,
        'full_row_exact_fully_scorable':{**ratio(sum(m['full_row_exact'] for m in full),len(full)),'excluded_rows':len(rows)-len(full)},
        'available_fields_row_exact':ratio(sum(m['observed_fields_exact'] for m in rows),len(rows)),
        'metadata_accuracy_visible':meta,'name_folded_diagnostic':ratio(sum(f['prediction'] is not None and f['status']!='missed_item' and folded(f['prediction'])==folded(f['reference']) for f in namefs),len(namefs)),
        'money':{'wrong_populated_unit_price_or_line_total_fields':len(money),'absolute_error_vnd_sum':str(sum(abs(Decimal(f['signed_error_vnd'])) for f in money if f.get('signed_error_vnd') is not None)),'missing_money_fields':sum(f['status']=='missing' for k in ['unit_price','line_total'] for f in visible_records[k]),'missed_item_money_fields':sum(f['status']=='missed_item' for k in ['unit_price','line_total'] for f in visible_records[k])},
        'review':{'predictions':n,'flagged':reviewed,'review_rate':reviewed/n if n else None,'known_wrong_predictions':wrong,'known_wrong_without_review':unflag,'warning_recall_on_known_wrong_predictions':(wrong-unflag)/wrong if wrong else None,'warning_precision_on_reviewed_predictions':(wrong-unflag)/reviewed if reviewed else None,'wrong_without_review_field_counts':dict(silent_fields),'false_negatives_with_no_item_flag':fn,'wrong_receipts':len(bad_receipts),'wrong_receipts_flagged':sum(c['review']['receipt_flagged'] for c in bad_receipts)},
            'scope':{'ignored_outside_predictions':sum(len(c['ignored_out_of_scope']) for c in cases),'mixed_scope_predictions':sum(len(c['mixed_scope_predictions']) for c in cases)},
        'partial_reference_diagnostics':[{'id':c['id'],'gt_id':m['gt_id'],**m['fields']['name']} for c in cases for m in c['matches'] if m['fields']['name']['status']=='partial_name_reference'],
        'partial_date_diagnostics':[{'id':c['id'],**c['metadata']['purchase_date']} for c in cases if c['metadata']['purchase_date']['status']=='partial_date_reference']}
def run(labels,anchors,predictions,difficulties,threshold=.5):
    results=[];byid={r['id']:r for r in labels['receipts']}
    identities=[(c['id'],c['variant']) for c in predictions['cases']]
    if len(set(identities))!=len(identities):raise ValueError('Duplicate capture IDs/variants')
    if set(c['id'] for c in predictions['cases'] if c['variant']=='before')!=set(byid):raise ValueError('All labelled original receipts must be present; cannot drop whole receipts from denominator')
    for case in predictions['cases']:
        if case['error'] is not None:
            case={**case,'result':{'items':[],'rows':[],'layout':None,'merchant':None,'purchase_date':None,'printed_vnd':None,'status':'failedNoItems'}}
        if any(s['evidence_missing'] for s in pred_sources(case['result'],None)):
            raise ValueError('Per-item source evidence required for primary matching; provide a P03 debug adapter instead of scoring unknown identities as FP')
        rec=evaluate_case(byid[case['id']],case,anchors['records'][case['id']+'/'+case['variant']],threshold);rec['difficulty']=difficulties[case['id']];results.append(rec)
    originals=[c for c in results if c['variant']=='before'];corrected=[c for c in results if c['variant']=='after']
    return {'evaluator_version':'1.0.0','matching_threshold':threshold,'main_originals':aggregate(originals),'corrected_separate':aggregate(corrected),'by_difficulty':{k:aggregate([c for c in originals if c['difficulty']==k]) for k in ['easy','medium','hard']},'cases':results}
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--labels',type=pathlib.Path,required=True);p.add_argument('--anchors',type=pathlib.Path,required=True);p.add_argument('--predictions',type=pathlib.Path,required=True);p.add_argument('--manifest',type=pathlib.Path,required=True);p.add_argument('--output',type=pathlib.Path,required=True);p.add_argument('--threshold',type=float,default=.5);a=p.parse_args()
    assert not a.output.exists(),'Refusing overwrite'
    read=lambda x:json.loads(x.read_text(encoding='utf-8-sig'))
    with a.manifest.open(encoding='utf-8-sig',newline='') as f:difficulty={r['id']:r['difficulty'] for r in csv.DictReader(f)}
    output=run(read(a.labels),read(a.anchors),read(a.predictions),difficulty,a.threshold)
    a.output.write_text(json.dumps(output,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(json.dumps(output['main_originals'],ensure_ascii=False,indent=2))
