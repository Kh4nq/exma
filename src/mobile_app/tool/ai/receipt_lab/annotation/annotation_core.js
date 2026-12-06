// Pure annotation validation/editing. No OCR/parser code or network dependency.
(function(root){'use strict';
 const states=['visible','absent','unreadable','unassessed'];
 const receiptKeys=['merchant','purchase_date','subtotal','discount','tax','surcharge','total'];
 const itemKeys=['name','quantity','unit_price','line_total','unit'];
 const money=/^-?(?:0|[1-9]\d{0,14})(?:\.\d{1,2})?$/;
 const qty=/^(?:0|[1-9]\d{0,11})(?:\.\d{1,4})?$/;
 const clone=x=>JSON.parse(JSON.stringify(x));
 function fields(d){return [...Object.entries(d.fields),...d.items.flatMap(i=>Object.entries(i.fields)),...d.tax_components.map(t=>['tax',t.amount])];}
 function validate(data,seed){const errors=[];
  if(data.schema_version!=='exma.annotation/1.0.0'||data.corpus_id!==seed.corpus_id)errors.push('Wrong schema/corpus');
  if(!Array.isArray(data.receipts)||data.receipts.length!==seed.receipts.length)return [...errors,'Receipt coverage must match seed'];
  const ids=new Set();
  for(const d of data.receipts){const ref=seed.receipts.find(r=>r.id===d.id);if(!ref||ids.has(d.id)){errors.push('Unknown/duplicate receipt '+d.id);continue;}ids.add(d.id);
   if(d.image!==ref.image||d.image_sha256!==ref.image_sha256||JSON.stringify(d.image_size)!==JSON.stringify(ref.image_size))errors.push(d.id+': image identity changed');
   if(JSON.stringify(d.exposure)!==JSON.stringify(ref.exposure))errors.push(d.id+': exposure ledger is locked');
   if(!Array.isArray(d.items)||!Array.isArray(d.tax_components)||!d.scope||typeof d.scope.target_sheet!=='string'||!Array.isArray(d.scope.cropped_areas)){errors.push(d.id+': receipt structure invalid');continue;}
   if(receiptKeys.some(k=>!d.fields?.[k])||d.items.some(i=>itemKeys.some(k=>!i.fields?.[k]))){errors.push(d.id+': missing field');continue;}
   const itemids=new Set();for(const i of d.items){if(typeof i.id!=='string'||itemids.has(i.id))errors.push(d.id+': item id invalid/duplicate');itemids.add(i.id);}
   for(const [key,f] of fields(d)){
    if(!f||!states.includes(f.state)||!f.provenance||typeof f.notes!=='string'||!f.review){errors.push(d.id+': invalid field '+key);continue;}
    if(f.state==='visible'){
     if(typeof f.value!=='string'||!f.value.trim())errors.push(d.id+': visible '+key+' needs a value');
     else if(['quantity','unit_price','line_total','subtotal','discount','tax','surcharge','total'].includes(key)){
      if(!(key==='quantity'?qty:money).test(f.value)||(key!=='discount'&&f.value.startsWith('-')))errors.push(d.id+': invalid numeric '+key);
     }
    }else if(f.value!==null)errors.push(d.id+': non-visible '+key+' must be null');
    if(!['pending','human_verified'].includes(f.review.status))errors.push(d.id+': invalid field review');
    if(f.review.status==='human_verified'&&(!f.review.reviewer?.trim()||!f.review.at))errors.push(d.id+': missing field reviewer');
   }
   if(!['draft','legacy_unreviewed','ai_draft','needs_review','human_verified'].includes(d.review?.status))errors.push(d.id+': invalid review');
   if(d.review?.status==='human_verified'&&(!d.review.reviewer?.trim()||!d.review.at||fields(d).some(([k,f])=>f.state==='unassessed'||f.review.status!=='human_verified')))errors.push(d.id+': incomplete human review claim');
  }return errors;
 }
 function invalidate(d){d.review={status:'needs_review',reviewer:null,at:null};for(const [,f] of fields(d))f.review={status:'pending',reviewer:null,at:null};}
 function editField(d,f,state,value,actor){invalidate(d);f.state=state;f.value=state==='visible'?value:null;f.raw=null;
  f.provenance={method:'human_edit',reference:'interactive edit; pending explicit review',image_sha256:d.image_sha256,actor:actor||'unnamed_user'};}
 function newField(d){return {state:'unassessed',value:null,raw:null,notes:'',provenance:{method:'human_edit',reference:'new annotation field',image_sha256:d.image_sha256,actor:'unnamed_user'},review:{status:'pending',reviewer:null,at:null}};}
 function addItem(d){invalidate(d);const item={id:d.id+'-edit-'+Date.now()+'-'+Math.random().toString(36).slice(2,7),fields:Object.fromEntries(itemKeys.map(k=>[k,newField(d)])),notes:'',provenance:{method:'human_edit',reference:'user added row',image_sha256:d.image_sha256,actor:'unnamed_user'}};d.items.push(item);return item;}
 function verify(d,reviewer,attested){if(!attested||!reviewer?.trim())throw Error('Nhập người duyệt và xác nhận đã xem toàn ảnh');
  if(fields(d).some(([k,f])=>f.state==='unassessed'))throw Error('Còn trường unassessed; hãy đánh dấu visible/absent/unreadable');
  const at=new Date().toISOString();d.review={status:'human_verified',reviewer:reviewer.trim(),at};for(const [,f] of fields(d))f.review={status:'human_verified',reviewer:reviewer.trim(),at};}
 function minor(s){const [a,b='']=s.split('.');return BigInt(a)*100n+(a.startsWith('-')?-1n:1n)*BigInt(b.padEnd(2,'0'));}
 function warnings(d){const w=[];const val=f=>f.state==='visible'&&money.test(f.value||'')?minor(f.value):f.state==='absent'?0n:null;
  const lines=d.items.map(i=>val(i.fields.line_total)),total=val(d.fields.total),sub=val(d.fields.subtotal);
  if(lines.every(x=>x!==null)&&d.items.length){const sum=lines.reduce((a,b)=>a+b,0n);if(sub!==null&&d.fields.subtotal.state==='visible'&&sum!==sub)w.push('Tổng thành tiền dòng khác subtotal đã in. Chỉ cảnh báo; không sửa nhãn.');
   const discount=val(d.fields.discount),fee=val(d.fields.surcharge);
   const separate=d.tax_components.filter(t=>!t.included_in_total).map(t=>val(t.amount));
   const tax=d.fields.tax.state==='visible'?val(d.fields.tax):separate.some(v=>v===null)?null:val(d.fields.tax)===null?null:separate.reduce((a,b)=>a+b,0n);
   if(total!==null&&d.fields.total.state==='visible'&&discount!==null&&tax!==null&&fee!==null){const deduction=discount<0n?-discount:discount;if(sum-deduction+tax+fee!==total)w.push('Đối soát thử: sum(line_total) − |discount| + tax + surcharge khác total. Có thể giảm giá đã nằm trong dòng/thuế gồm sẵn; cần người duyệt kiểm, không tự sửa.');}
  }else w.push('Chưa đủ thành tiền dòng để đối soát tổng; không suy ra phần thiếu.');
  return w;
 }
 const api={states,receiptKeys,itemKeys,clone,fields,validate,invalidate,editField,newField,addItem,verify,warnings};
 if(typeof module!=='undefined'&&module.exports)module.exports=api;else root.AnnotationCore=api;
})(globalThis);
