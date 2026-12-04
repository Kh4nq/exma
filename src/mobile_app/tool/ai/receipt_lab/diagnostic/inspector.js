// Read-only adaptation of the previous ocr_annotation_v2 SVG workbench.
// No AnnotationState, label generation, storage or network requests.
'use strict';
const $=id=>document.getElementById(id), data=window.INSPECTOR_DATA;
const colors=['#246a91','#8155a8','#167a59','#b45219','#827313','#505779','#177b86','#a33441','#697378'];
const NS='http://www.w3.org/2000/svg';
let current, selected=new Set(), selectedBands=new Set();
const fmt=v=>v===null||v===undefined?'∅':String(v);
const json=v=>JSON.stringify(v,null,2);
const sourceKey=s=>s.join('/');
function regions(d,level){
 const out=[];
 d.ocr.geometry.blocks.forEach((b,bi)=>{
  if(level==='blocks')out.push({...b,key:sourceKey([bi,-1,-1]),source:[bi,-1,-1]});
  (b.lines||[]).forEach((l,li)=>{
   if(level==='lines')out.push({...l,key:sourceKey([bi,li,-1]),source:[bi,li,-1]});
   if(level==='elements')(l.elements||[]).forEach((e,ei)=>out.push({...e,key:sourceKey([bi,li,ei]),source:[bi,li,ei]}));
  });
 });
 return out;
}
function table(id,head,rows,onClick){
 const table=$(id);table.replaceChildren();
 const thead=table.createTHead(),header=thead.insertRow();
 head.forEach(x=>{const th=document.createElement('th');th.textContent=x;header.append(th);});
 const body=table.createTBody();
 rows.forEach((row,i)=>{const tr=body.insertRow();row.forEach(v=>tr.insertCell().textContent=fmt(v));
  if(onClick){tr.dataset.select=String(i);tr.onclick=()=>{table.querySelectorAll('tr.active').forEach(x=>x.classList.remove('active'));tr.classList.add('active');onClick(i);};}
 });
}
function selectBands(indices,detail){
 selectedBands=new Set(indices);selected=new Set(indices.flatMap(i=>(current.parser.layout?.bands[i]?.tokens||[]).map(t=>sourceKey(t.source))));
 $('selection').textContent=json(detail);renderSvg();
}
function rect(box,key,color,title,click){
 const r=document.createElementNS(NS,'rect'),[l,t,right,b]=box;
 for(const [k,v] of Object.entries({x:l,y:t,width:right-l,height:b-t}))r.setAttribute(k,v);
 r.style.fill=r.style.stroke=color;r.dataset.id=key;
 if(selected.has(key))r.classList.add('selected');
 const tip=document.createElementNS(NS,'title');tip.textContent=title;r.append(tip);
 if(click)r.onclick=click;
 $('photo').append(r);return r;
}
function renderSvg(){
 const d=current, svg=$('photo'),g=d.ocr.geometry,mode=$('overlay').value;
 svg.replaceChildren();svg.setAttribute('viewBox',`0 0 ${g.width} ${g.height}`);svg.style.width=$('zoom').value+'%';$('zoomValue').textContent=$('zoom').value+'%';
 const image=document.createElementNS(NS,'image');
 image.setAttribute('href',d.image);image.setAttribute('width',g.width);image.setAttribute('height',g.height);image.setAttribute('preserveAspectRatio','none');svg.append(image);
 $('imageStatus').textContent='Đang kiểm tra ảnh…';
 // SVG uses the exact capture coordinate frame; decoded browser dimensions must match.
 const bitmap=new Image();const expected=current.id;
 bitmap.onload=()=>{if(current.id!==expected)return;const ok=bitmap.naturalWidth===g.width&&bitmap.naturalHeight===g.height;
  $('checks').dataset.ok=String(ok);$('imageStatus').textContent=ok?`Ảnh đã nạp · ${bitmap.naturalWidth}×${bitmap.naturalHeight} · geometry trùng kích thước`:'LỖI: kích thước ảnh và geometry không khớp';};
 bitmap.onerror=()=>{if(current.id===expected){$('checks').dataset.ok='false';$('imageStatus').textContent='LỖI: không mở được ảnh';}};bitmap.src=d.image;
 const bands=d.parser.layout?.bands||[];
 if(mode==='bands')bands.forEach((b,i)=>{
  b.tokens.forEach(t=>rect(t.box,sourceKey(t.source),colors[i%colors.length],`Band ${i}: ${t.text}`,()=>selectBands([i],{band:i,...b})));
  const boxes=b.tokens.map(t=>t.box);if(boxes.length){const box=[Math.min(...boxes.map(b=>b[0])),Math.min(...boxes.map(b=>b[1])),Math.max(...boxes.map(b=>b[2])),Math.max(...boxes.map(b=>b[3]))];
   const r=rect(box,`band-${i}`,colors[i%colors.length],`Union token bounds · band ${i}`);r.classList.add('band');}
 });
 else if(mode!=='none')regions(d,mode).forEach((r,i)=>{if(!r.box)return;
  rect(r.box,r.key,colors[i%colors.length],`${r.key} · ${r.text} · confidence ${fmt(r.confidence)}`,()=>{
   selected=new Set([r.key]);selectedBands.clear();$('selection').textContent=json(r);renderSvg();
  });
  if($('labels').checked){const label=document.createElementNS(NS,'text');label.setAttribute('x',r.box[0]);label.setAttribute('y',Math.max(10,r.box[1]-2));label.classList.add('box-label');label.textContent=r.key;svg.append(label);}
 });
 // Row/item selection highlights exact source token boxes even in line/block/none mode.
 if(selected.size&&mode!=='bands')bands.forEach(b=>b.tokens.filter(t=>selected.has(sourceKey(t.source))).forEach(t=>{
  const r=rect(t.box,sourceKey(t.source),'#ed6500',t.text);r.classList.add('selected');r.style.pointerEvents='none';
 }));
}
function render(){
 current=data.documents.find(d=>d.receipt_id===$('receipt').value&&d.variant===$('variant').value);
 selected.clear();selectedBands.clear();const d=current,p=d.parser;
 $('documentTitle').textContent=`${d.receipt_id} · ${d.variant==='before'?'Ảnh gốc / before':'Ảnh corrected / after'}`;
 $('checks').textContent=`${d.ocr.geometry.width}×${d.ocr.geometry.height} · EXIF ${d.image_check.exif_orientation} · SHA256 ${d.image_check.sha256}`;
 $('status').textContent=p.status;$('totals').replaceChildren();
 [['Tổng in',p.printed_vnd],['Tổng tính',p.computed_vnd],['Chênh',p.discrepancy_vnd]].forEach(([label,v])=>{const s=document.createElement('span');s.textContent=`${label}: ${fmt(v)} VND`;$('totals').append(s);});
 $('merchant').textContent=`Nơi mua: ${fmt(p.merchant)} · Ngày: ${fmt(p.purchase_date)} · ${p.items.length} món`;
 $('trace').textContent='P02A actual trace: select an event above. Labels, tracks, hypotheses and branch events come from the isolated parser overlay.';
 $('itemCount').textContent=`(${p.items.length})`;
 table('items',['#','Tên / unit','SL','Đơn giá','Thành tiền','Danh mục','Cần rà / lý do','Thiếu / raw OCR'],p.items.map((i,n)=>[n,`${fmt(i.name)} / ${i.unit}`,i.quantity,i.unit_price_vnd,i.line_total_vnd,i.category,`${i.needs_review}\n${i.review_reasons.join(', ')}`,`${i.missing_fields.join(', ')}\n${i.raw_line}`]),n=>{
  const row=p.rows[n];selectBands(row?.bands||[],{item_index:n,item:p.items[n],evidence:row||null,evidence_available:!!row});
 });
 table('rows',['Món #','Bands','Tổng quan sát','Tổng tính','Issues'],p.rows.map((r,i)=>[i,r.bands.join(', '),r.observed_total_vnd,r.calculated_total_vnd,r.issues.join(', ')]),i=>selectBands(p.rows[i].bands,{item_index:i,evidence:p.rows[i]}));
 const bands=p.layout?.bands||[];
 table('bands',['Band #','OCR text dựng lại','Y / cao','Ambiguous','Token sources'],bands.map((b,i)=>[i,b.text,`${b.y.toFixed(1)} / ${b.height.toFixed(1)}`,b.ambiguous,b.tokens.map(t=>sourceKey(t.source)).join(', ')]),i=>selectBands([i],{band:i,...bands[i]}));
 const rs=regions(d,'elements');table('regions',['Source B/L/E','Text','Box','Confidence'],rs.map(r=>[r.key,r.text,json(r.box),r.confidence]),i=>{selected=new Set([rs[i].key]);$('selection').textContent=json(rs[i]);renderSvg();});
 $('balance').textContent=json({balance:p.balance,notes:p.notes});$('metadata').textContent=json({image:d.image,source:d.metadata,correction_historical:d.historical_correction_decision});
 $('ocrText').textContent=d.ocr.text;$('parserJson').textContent=json(p);$('selection').textContent='Chọn box, band hoặc dòng món để đối chiếu.';
 location.hash=`${d.receipt_id}/${d.variant}`;renderSvg();
}
function variants(preferred='before'){
 const docs=data.documents.filter(d=>d.receipt_id===$('receipt').value);$('variant').replaceChildren();
 docs.forEach(d=>$('variant').add(new Option(d.variant==='before'?'Gốc / before':'Corrected / after',d.variant)));
 $('variant').value=docs.some(d=>d.variant===preferred)?preferred:'before';render();
}
$('run').textContent=`${data.run} · commit ${data.source_commit.slice(0,7)} · ${data.documents.length} captures`;
[...new Set(data.documents.map(d=>d.receipt_id))].forEach(id=>$('receipt').add(new Option(id,id)));
data.limitations.forEach(t=>{const li=document.createElement('li');li.textContent=t;$('limitations').append(li);});
$('receipt').onchange=()=>variants();$('variant').onchange=render;$('overlay').onchange=renderSvg;$('labels').onchange=renderSvg;$('zoom').oninput=renderSvg;
for(const [id,delta] of [['prev',-1],['next',1]])$(id).onclick=()=>{$('receipt').selectedIndex=($('receipt').selectedIndex+delta+$('receipt').options.length)%$('receipt').options.length;variants();};
const [initial,variant]=location.hash.slice(1).split('/');if([...$('receipt').options].some(o=>o.value===initial))$('receipt').value=initial;
variants(variant);window.inspectorReady=true;
