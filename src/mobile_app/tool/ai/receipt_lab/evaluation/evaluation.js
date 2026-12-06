'use strict';
const traceRender=render;
const pct=v=>v===null?'N/A':(v*100).toFixed(2)+'%';
function selectGT(i){
 const a=current.identity_anchors.items[i],m=current.evaluation.matches[i];
 activeEvent=null;selected=new Set(a.tokens.map(t=>sourceKey(t.source)));selectedBands.clear();
 $('selection').textContent=JSON.stringify({ground_truth:current.ground_truth.items[i],matching:m,identity_anchor_note:'evaluation-only source IDs; not new human box annotation',anchors:a},null,2);renderSvg();
}
function metricsSummary(){
 $('matchingThreshold').textContent=String(data.evaluation_summary.matching_threshold);
 const m=data.evaluation_summary.main_originals,d=m.items;$('globalMetrics').replaceChildren();
 for(const text of [`TP ${d.tp} / FP ${d.fp} / FN ${d.fn}`,`Precision ${pct(d.precision)}`,`Recall ${pct(d.recall)}`,`F1 ${pct(d.f1)}`,`Full-row ${m.full_row_exact_fully_scorable.correct}/${m.full_row_exact_fully_scorable.denominator}`,`Review ${pct(m.review.review_rate)}`]){const s=document.createElement('span');s.textContent=text;$('globalMetrics').append(s);}
 table('difficultyMetrics',['Độ khó','TP / FP / FN','Precision','Recall','F1'],Object.entries(data.evaluation_summary.by_difficulty).map(([k,v])=>[k,`${v.items.tp} / ${v.items.fp} / ${v.items.fn}`,pct(v.items.precision),pct(v.items.recall),pct(v.items.f1)]));
 $('globalDetail').textContent=JSON.stringify({main_originals:m,corrected_separate:data.evaluation_summary.corrected_separate,matching_threshold:data.evaluation_summary.matching_threshold},null,2);
}
render=function(){
 traceRender();const d=current,e=d.evaluation,g=d.ground_truth;
 $('run').textContent=`${data.run} · source ${data.source_commit}`;
 $('trace').textContent='P02A saved actual decision events. Evaluation/scoring creates no parser trace. Select GT row or event to highlight source evidence.';
 $('caseMetrics').textContent=`${e.id}/${e.variant} · ${e.difficulty} · TP ${e.tp}, FP ${e.fp}, FN ${e.fn} · GT ${g.items.length} / predicted ${d.parser.items.length}`;
 $('evalLimits').textContent='GT visible/absent/unreadable giữ nguyên. ∅ = null, không phải0. Partial references and unreadable fields follow the supplied sidecars. Chọn dòng GT để xem matching và identity anchors. FP gồm cả split fragments không ghép được theo gate.';
 const rows=e.matches.map(m=>[m.gt_index,m.pred_index===null?'FN':`P${m.pred_index}`,...['name','quantity','unit_price','line_total'].map(k=>{
  const f=m.fields[k];return `GT [${f.state}]: ${fmt(f.reference)}\nPred: ${fmt(f.prediction)}\n${f.status}`;
 }),m.full_row_exact?'exact':m.full_row_eligible?'not exact':'partial/unreadable reference']);
 table('comparison',['GT #','Match','Tên','SL','Đơn giá','Thành tiền','Full row'],rows,selectGT);
 [...$('comparison').tBodies[0].rows].forEach((tr,i)=>{for(const [j,k]of ['name','quantity','unit_price','line_total'].entries()){const f=e.matches[i].fields[k];tr.cells[j+2].className=f.correct===true?'correct':f.scorable?'wrong':'unknown';}});
 [...$('items').tBodies[0].rows].forEach((tr,i)=>{if(e.false_positive_indices.includes(i)){tr.classList.add('fp-row');tr.cells[0].textContent=i+' · FP';}if(e.ignored_out_of_scope.includes(i))tr.cells[0].textContent=i+' · ignored outside scope';});
 $('matchingAudit').textContent=JSON.stringify({matching_review:d.matching_review,ignored_outside_scope:e.ignored_out_of_scope,mixed_scope:e.mixed_scope_predictions,scope:d.identity_anchors.scope_note,scope_polygon:d.identity_anchors.scope_polygon},null,2);
 $('financeEval').textContent=JSON.stringify({metadata_scores:e.metadata,approved_fields:g.fields,approved_tax_components:g.tax_components,note:'Only printed/payable total is an HD05 output metric. Do not relabel subtotal/discount/tax as payable; other finance fields have no exported prediction DTO.'},null,2);
};
metricsSummary();render();window.evaluationReady=true;
