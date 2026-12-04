'use strict';
const $=id=>document.getElementById(id),A=AnnotationCore,seed=window.ANNOTATION_SEED;
let data=A.clone(seed),current=seed.receipts[0].id,history=[],timer,dirty=false;
const storageKey='exma-receipt-lab-'+seed.corpus_id+'-'+location.pathname;
const labels={merchant:'Nơi mua',purchase_date:'Ngày mua (nguyên văn)',subtotal:'Subtotal / cộng tiền hàng',discount:'Giảm giá (âm/dương như in)',tax:'Thuế tổng (nếu in riêng)',surcharge:'Phụ phí',total:'Tổng thanh toán',name:'Tên món',quantity:'Số lượng',unit_price:'Đơn giá',line_total:'Thành tiền',unit:'Đơn vị'};
const doc=()=>data.receipts.find(d=>d.id===current);
const errors=()=>[...AnnotationSchemaCheck(data,ANNOTATION_SCHEMA),...A.validate(data,seed)];
function backup(){history.push(A.clone(data));if(history.length>20)history.shift();}
function status(text,bad=false){$('saveStatus').textContent=text;$('saveStatus').className=bad?'bad':'good';}
function isIncomplete(d){return A.fields(d).some(([k,f])=>['unassessed','unreadable'].includes(f.state));}
function selectedDocs(){const f=$('filter').value;return data.receipts.filter(d=>f==='all'||f==='pending'&&d.review.status!=='human_verified'||f==='verified'&&d.review.status==='human_verified'||f==='legacy'&&d.review.status==='legacy_unreviewed'||f==='incomplete'&&isIncomplete(d));}
function menu(){const list=selectedDocs(),sel=$('document');sel.replaceChildren();list.forEach(d=>sel.add(new Option(d.id+' · '+d.review.status,d.id)));if(list.some(d=>d.id===current))sel.value=current;else if(list.length){current=list[0].id;sel.value=current;}
 $('coverage').textContent=`${data.receipts.length} ảnh · ${data.receipts.reduce((n,d)=>n+d.items.length,0)} dòng hàng · ${data.receipts.filter(d=>d.review.status==='human_verified').length} người duyệt xác nhận · ${data.receipts.filter(isIncomplete).length} ảnh có trường chưa đủ dữ liệu`;
 $('prev').disabled=$('next').disabled=!list.length;document.querySelector('main').hidden=!list.length;
}
function check(){const es=errors();$('validation').textContent=es.length?'Chưa thể lưu/export: '+es.slice(0,6).join('; '):'Schema và kiểu giá trị hợp lệ — chưa xác nhận tính đúng của nhãn.';$('validation').className=es.length?'bad':'good';$('warnings').replaceChildren();for(const w of A.warnings(doc())){const p=document.createElement('p');p.className='notice';p.textContent=w;$('warnings').append(p);}return es;}
function save(){clearTimeout(timer);if(check().length){status('Chưa lưu: cần sửa lỗi dữ liệu',true);return false;}try{localStorage.setItem(storageKey,JSON.stringify({saved_at:new Date().toISOString(),data}));dirty=false;status('Đã lưu '+new Date().toLocaleTimeString());return true;}catch(e){status('Không lưu được: '+e.message+' — hãy Export JSON',true);return false;}}
function changed(){dirty=true;status('Có thay đổi chưa lưu');check();const before=current;menu();if(before!==current)render();$('reviewStatus').textContent=doc().id+' · '+doc().review.status;clearTimeout(timer);timer=setTimeout(save,500);}
function fieldEditor(parent,f,key){
 const input=document.createElement('input');input.className='field-value';input.value=f.value??'';input.placeholder=f.state==='visible'?'Nhập đúng giá trị nhìn thấy':'Trống theo trạng thái';input.disabled=f.state!=='visible';input.dataset.key=key;
 const select=document.createElement('select');select.className='field-state';A.states.forEach(s=>select.add(new Option(s,s)));select.value=f.state;select.dataset.key=key;
 input.oninput=()=>{backup();A.editField(doc(),f,'visible',input.value,$('reviewer').value);changed();};
 select.onchange=()=>{backup();A.editField(doc(),f,select.value,select.value==='visible'?(f.value??''):null,$('reviewer').value);render();changed();};
 const detail=document.createElement('details'),summary=document.createElement('summary');summary.textContent='Ghi chú / nguồn';detail.append(summary);
 const notes=document.createElement('textarea');notes.value=f.notes;notes.placeholder='Ghi chú vùng chữ mờ, bị cắt…';notes.oninput=()=>{backup();A.invalidate(doc());f.notes=notes.value;changed();};
 const raw=document.createElement('input');raw.value=f.raw??'';raw.placeholder='Nguyên văn dấu câu/số (tùy chọn)';raw.oninput=()=>{backup();A.invalidate(doc());f.raw=raw.value||null;changed();};
 const prov=document.createElement('pre');prov.textContent=JSON.stringify({provenance:f.provenance,review:f.review},null,2);detail.append(notes,raw,prov);
 parent.append(input,select,detail);
}
function render(){const d=doc();menu();$('reviewStatus').textContent=d.id+' · '+d.review.status;$('reviewer').value=d.review.reviewer??$('reviewer').value;$('attest').checked=false;
 $('imageTitle').textContent='Ảnh gốc '+d.id;const svg=$('photo');svg.replaceChildren();svg.setAttribute('viewBox',`0 0 ${d.image_size[0]} ${d.image_size[1]}`);svg.style.width=$('zoom').value+'%';$('zoomValue').textContent=$('zoom').value+'%';
 const imagePath=window.ANNOTATION_IMAGES?.[d.id]||d.image;
 const image=document.createElementNS(svg.namespaceURI,'image');image.setAttribute('href',imagePath);image.setAttribute('width',d.image_size[0]);image.setAttribute('height',d.image_size[1]);svg.append(image);
 const bitmap=new Image(),id=d.id;$('imageStatus').textContent='Đang nạp ảnh…';bitmap.onload=()=>{if(current===id)$('imageStatus').textContent=bitmap.naturalWidth===d.image_size[0]&&bitmap.naturalHeight===d.image_size[1]?'Ảnh gốc đã nạp · kích thước khớp':'LỖI: kích thước ảnh khác manifest';};bitmap.onerror=()=>{if(current===id)$('imageStatus').textContent='LỖI: không mở được ảnh';};bitmap.src=imagePath;
 $('imageHash').textContent='SHA256 '+d.image_sha256;$('provenance').textContent=JSON.stringify({provenance:d.provenance,exposure:d.exposure},null,2);
 const rt=$('receiptFields');rt.replaceChildren();for(const k of A.receiptKeys){const tr=rt.insertRow();tr.insertCell().textContent=labels[k];fieldEditor(tr.insertCell(),d.fields[k],k);}
 const table=$('items');table.replaceChildren();const head=table.createTHead().insertRow();['#',...A.itemKeys.map(k=>labels[k]),'Ghi chú / xóa'].forEach(t=>{const th=document.createElement('th');th.textContent=t;head.append(th);});const body=table.createTBody();
 d.items.forEach((it,i)=>{const tr=body.insertRow();tr.dataset.itemId=it.id;tr.insertCell().textContent=i+1;for(const k of A.itemKeys)fieldEditor(tr.insertCell(),it.fields[k],k);
  const td=tr.insertCell(),note=document.createElement('textarea');note.value=it.notes;note.oninput=()=>{backup();A.invalidate(d);it.notes=note.value;changed();};
  const del=document.createElement('button');del.textContent='Xóa dòng';del.className='delete-item';del.onclick=()=>{backup();A.invalidate(d);d.items.splice(i,1);render();changed();};td.append(note,del);
 });$('itemCount').textContent='('+d.items.length+')';
 const taxes=$('taxes');taxes.replaceChildren();d.tax_components.forEach((t,i)=>{const tr=taxes.insertRow(),a=tr.insertCell(),label=document.createElement('input');label.value=t.label;label.oninput=()=>{backup();A.invalidate(d);t.label=label.value;changed();};const inc=document.createElement('input');inc.type='checkbox';inc.checked=t.included_in_total;inc.onchange=()=>{backup();A.invalidate(d);t.included_in_total=inc.checked;changed();};const l=document.createElement('label');l.textContent='Đã gồm trong tổng';l.prepend(inc);a.append(label,l);fieldEditor(tr.insertCell(),t.amount,'tax');const del=document.createElement('button');del.textContent='Xóa thuế';del.onclick=()=>{backup();A.invalidate(d);d.tax_components.splice(i,1);render();changed();};tr.insertCell().append(del);});
 $('target').value=d.scope.target_sheet;$('cropped').value=d.scope.cropped_areas.join('\n');$('completeness').value=d.scope.image_completeness;$('inventory').value=d.scope.item_inventory;$('notes').value=d.notes;location.hash=d.id;check();
}
function exportData(){if(check().length)throw Error('Dữ liệu chưa hợp lệ, không export');return JSON.stringify(data,null,2)+'\n';}
function importData(text){const candidate=JSON.parse(text),es=[...AnnotationSchemaCheck(candidate,ANNOTATION_SCHEMA),...A.validate(candidate,seed)];if(es.length)throw Error(es.slice(0,8).join('; '));backup();data=candidate;render();changed();}
$('save').onclick=save;$('export').onclick=()=>{try{const text=exportData(),a=document.createElement('a'),u=URL.createObjectURL(new Blob([text],{type:'application/json'}));a.href=u;a.download=seed.corpus_id+'-progress-'+new Date().toISOString().replace(/[:.]/g,'-')+'.json';a.click();setTimeout(()=>URL.revokeObjectURL(u),1000);}catch(e){status(e.message,true);}};
$('importFile').onchange=async e=>{try{if(e.target.files[0])importData(await e.target.files[0].text());}catch(err){status('Import bị từ chối: '+err.message,true);}finally{e.target.value='';}};
$('document').onchange=()=>{current=$('document').value;render();};$('filter').onchange=()=>{menu();render();};
for(const [id,delta]of [['prev',-1],['next',1]])$(id).onclick=()=>{const list=selectedDocs(),i=list.findIndex(d=>d.id===current);if(list.length){current=list[(i+delta+list.length)%list.length].id;render();}};
$('zoom').oninput=()=>{$('photo').style.width=$('zoom').value+'%';$('zoomValue').textContent=$('zoom').value+'%';};
$('addItem').onclick=()=>{backup();A.addItem(doc());render();changed();};$('addTax').onclick=()=>{backup();A.invalidate(doc());doc().tax_components.push({label:'',included_in_total:true,amount:A.newField(doc())});render();changed();};
$('undo').onclick=()=>{if(history.length){data=history.pop();render();changed();}};
for(const [id,set]of [['target',(d,v)=>d.scope.target_sheet=v],['cropped',(d,v)=>d.scope.cropped_areas=v.split('\n').filter(Boolean)],['completeness',(d,v)=>d.scope.image_completeness=v],['inventory',(d,v)=>d.scope.item_inventory=v],['notes',(d,v)=>d.notes=v]])$(id).onchange=()=>{backup();A.invalidate(doc());set(doc(),$(id).value);changed();};
$('verify').onclick=()=>{try{if(check().length)throw Error('Cần sửa lỗi schema trước');backup();A.verify(doc(),$('reviewer').value,$('attest').checked);render();changed();}catch(e){status(e.message,true);}};
$('draft').onclick=()=>{backup();A.invalidate(doc());render();changed();};
let restoreMessage='Bản nháp gốc; chưa có tiến độ lưu trong origin này.';try{const raw=localStorage.getItem(storageKey);if(raw){const loaded=JSON.parse(raw).data,es=[...AnnotationSchemaCheck(loaded,ANNOTATION_SCHEMA),...A.validate(loaded,seed)];if(es.length)throw Error(es.slice(0,3).join('; '));data=loaded;restoreMessage='Đã khôi phục tiến độ lưu trong trình duyệt.';}}catch(e){restoreMessage='Không khôi phục được tiến độ: '+e.message+'; bản nháp gốc đang hiển thị, dữ liệu lỗi chưa bị ghi đè.';}
if(data.receipts.some(d=>d.id===location.hash.slice(1)))current=location.hash.slice(1);render();status(restoreMessage,restoreMessage.startsWith('Không'));
window.addEventListener('beforeunload',e=>{if(dirty){e.preventDefault();e.returnValue='';}});window.annotationReady=true;
