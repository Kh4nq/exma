'use strict';
let activeEvent=null;
const productRender=render, productSvg=renderSvg;
function traceOverlay(){
 if(!activeEvent)return;
 const e=activeEvent,g=current.ocr.geometry,svg=$('photo');
 const line=(x1,y1,x2,y2,label,color='#d13865')=>{
  const l=document.createElementNS(NS,'line');
  for(const [k,v] of Object.entries({x1,y1,x2,y2,stroke:color,'stroke-width':2,'stroke-dasharray':'6 4'}))l.setAttribute(k,v);
  l.style.pointerEvents='none';svg.append(l);
  const t=document.createElementNS(NS,'text');t.setAttribute('x',x1+3);t.setAttribute('y',Math.max(14,y1+14));t.textContent=label;t.style.fill=color;t.style.fontSize='14px';svg.append(t);
 };
 for(const label of e.headers||e.labels||e.labeled||[])line(label.x,0,label.x,g.height,label.role);
 for(const [i,t] of (e.tracks||[]).entries()){
  const x=typeof t==='number'?t:t.center;line(x,0,x,g.height,'track '+i);
  if(typeof t==='object')line(t.right,0,t.right,g.height,'right '+i,'#8654a6');
 }
 for(const c of e.cells||[]){if(!Array.isArray(c)||!c.length||!c[0].box)continue;
  const b=[Math.min(...c.map(t=>t.box[0])),Math.min(...c.map(t=>t.box[1])),Math.max(...c.map(t=>t.box[2])),Math.max(...c.map(t=>t.box[3]))];
  rect(b,'trace-cell','#e86b12',c.map(t=>t.text).join(' '));
 }
 if(e.event==='group_candidate'){
  const bands=current.parser.layout?.bands||[],a=bands.find(b=>b.text===e.anchor),b=bands.find(b=>b.text===e.row);
  if(a&&b)line(g.width*.48,a.y,g.width*.48,b.y,e.accepted?'accepted candidate':'rejected candidate',e.accepted?'#168357':'#cf3333');
 }
}
renderSvg=function(){productSvg();traceOverlay();};
function showEvent(e,i){
 activeEvent=e;$('eventDetail').textContent=JSON.stringify({event_index:i,...e},null,2);
 const texts=[e.band,e.text,typeof e.row==='string'?e.row:e.row?.band,e.anchor?.band||e.anchor].filter(t=>typeof t==='string');
 const indices=(current.parser.layout?.bands||[]).flatMap((b,i)=>texts.includes(b.text)?[i]:[]);
 selectBands(indices,{trace_event:i,...e});
}
function eventTable(){
 const events=current.trace||[],filter=$('eventFilter').value;
 const shown=events.map((e,i)=>({e,i})).filter(({e})=>filter==='all'||e.event===filter);
 table('events',['#','Event','Decision / reason','Band / row'],shown.map(({e,i})=>[i,e.event,e.decision||e.reason||(e.accepted!==undefined?String(e.accepted):''),e.text||e.band||(typeof e.row==='string'?e.row:e.row?.band)||'']),n=>showEvent(shown[n].e,shown[n].i));
 $('traceCounts').textContent=`${events.length} actual events · ${shown.length} shown`;
}
render=function(){
 activeEvent=null;productRender();
 $('trace').textContent='P02A actual decision trace · Source overlay isolated from product. Select an event to see its real values, labels/tracks/cells and grouping candidates on the image. ';
 $('run').textContent=`${data.run} · source ${data.source_commit}`;
 const filter=$('eventFilter');filter.replaceChildren();filter.add(new Option('All events','all'));
 [...new Set((current.trace||[]).map(e=>e.event))].sort().forEach(t=>filter.add(new Option(t,t)));
 filter.onchange=eventTable;$('eventDetail').textContent='Select an event. Only executed branches have trace.';eventTable();
};
$('variant').onchange=()=>render();
render();window.traceReady=true;
