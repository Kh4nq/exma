// Offline Inspector smoke/interaction checks via an explicitly supplied Chrome/Edge.
// Usage: node test_browser.cjs --chrome <exe> --output <NEW-dir>
//   --diagnostic <url> [--annotation <url>] [--evaluation <url>]
'use strict';
const {spawn}=require('node:child_process'),fs=require('node:fs'),path=require('node:path'),net=require('node:net'),assert=require('node:assert/strict');
const args=Object.fromEntries(Array.from({length:(process.argv.length-2)/2},(_,i)=>[process.argv[2+i*2].replace(/^--/,''),process.argv[3+i*2]]));
assert(args.chrome&&args.output,'--chrome and --output required');
assert(!fs.existsSync(args.output),'Use NEW output directory');fs.mkdirSync(args.output,{recursive:true});
const delay=ms=>new Promise(r=>setTimeout(r,ms));
async function port(){return new Promise(r=>{const s=net.createServer();s.listen(0,'127.0.0.1',()=>{const p=s.address().port;s.close(()=>r(p));});});}
const report={checks:[],errors:[],failed_requests:[],external_requests:[]};
(async()=>{
 const debugPort=await port();
 const browser=spawn(args.chrome,['--headless','--disable-gpu','--disable-background-networking','--disable-component-update','--no-first-run','--no-default-browser-check',`--user-data-dir=${path.resolve(args.output,'profile')}`,`--remote-debugging-port=${debugPort}`,'about:blank'],{windowsHide:true,stdio:'ignore'});
 let socket;
 try{
  let tabs;for(let i=0;i<100;i++){try{tabs=await(await fetch(`http://127.0.0.1:${debugPort}/json/list`)).json();if(tabs.length)break;}catch{}await delay(100);}
  assert(tabs?.length,'Browser debugger available');socket=new WebSocket(tabs.find(t=>t.type==='page').webSocketDebuggerUrl);await new Promise((r,j)=>{socket.onopen=r;socket.onerror=j;});
  let seq=0;const pending=new Map();
  socket.onmessage=e=>{const m=JSON.parse(e.data);if(m.id){const p=pending.get(m.id);pending.delete(m.id);m.error?p.reject(Error(JSON.stringify(m.error))):p.resolve(m.result);}
   else if(m.method==='Runtime.exceptionThrown')report.errors.push(m.params.exceptionDetails.text);
   else if(m.method==='Network.loadingFailed')report.failed_requests.push(m.params.errorText);
   else if(m.method==='Network.requestWillBeSent'&&/^https?:/.test(m.params.request.url)&&!/^http:\/\/(127\.0\.0\.1|localhost)(:|\/)/.test(m.params.request.url))report.external_requests.push(m.params.request.url);};
  const call=(method,params={})=>new Promise((resolve,reject)=>{const id=++seq;pending.set(id,{resolve,reject});socket.send(JSON.stringify({id,method,params}));});
  const evaluate=async expression=>{const r=await call('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});if(r.exceptionDetails)throw Error(r.exceptionDetails.text+': '+r.result.description);return r.result.value;};
  const check=async(name,expression)=>{assert(await evaluate(expression),name);report.checks.push(name);};
  await call('Page.enable');await call('Runtime.enable');await call('Network.enable');
  for(const kind of ['diagnostic','annotation','evaluation']){
   if(!args[kind])continue;
   await call('Page.navigate',{url:args[kind]});
   const ready=kind==='annotation'?'annotationReady':kind==='evaluation'?'evaluationReady':'traceReady';
   for(let i=0;i<100&&!await evaluate(`window.${ready}===true`);i++)await delay(100);
   await check(kind+': ready',`window.${ready}===true`);await delay(250);
   if(kind==='annotation'){
    await check('annotation: valid seed',`errors().length===0`);
    await check('annotation: all receipts selectable',`$('document').options.length===seed.receipts.length`);
    await check('annotation: original dimensions',`$('imageStatus').textContent.includes('kích thước khớp')`);
    await check('annotation: every source image loads',`Promise.all(seed.receipts.map(d=>new Promise(resolve=>{const i=new Image();i.onload=()=>resolve(i.naturalWidth===d.image_size[0]&&i.naturalHeight===d.image_size[1]);i.onerror=()=>resolve(false);i.src=window.ANNOTATION_IMAGES?.[d.id]||d.image}))).then(v=>v.every(Boolean))`);
    await check('annotation: edit invalidates review',`(()=>{const d=A.clone(doc());A.verify(d,'Synthetic test reviewer',true);A.editField(d,d.fields.merchant,'visible','Synthetic edit','test');return d.review.status==='needs_review'&&A.fields(d).every(([,f])=>f.review.status==='pending')})()`);
    await check('annotation: export/import roundtrip',`(()=>{const original=JSON.stringify(data);const exported=exportData();importData(exported);return JSON.stringify(data)===original})()`);
    await evaluate('dirty=false');
   }else{
    await check(kind+': image dimensions',`$('checks').dataset.ok==='true'`);
    await check(kind+': every capture image loads',`Promise.all(data.documents.map(d=>new Promise(resolve=>{const i=new Image();i.onload=()=>resolve(i.naturalWidth===d.ocr.geometry.width&&i.naturalHeight===d.ocr.geometry.height);i.onerror=()=>resolve(false);i.src=d.image}))).then(v=>v.every(Boolean))`);
    await check(kind+': selectable captures',`$('receipt').options.length===new Set(data.documents.map(d=>d.receipt_id)).size`);
    await check(kind+': band overlay',`(()=>{$('overlay').value='bands';renderSvg();return document.querySelectorAll('#photo rect').length>0})()`);
    await check(kind+': trace selection',`(()=>{if(!current.trace.length)return true;showEvent(current.trace[0],0);return $('eventDetail').textContent.includes('event_index')})()`);
    if(kind==='evaluation'){
     await check('evaluation: matches and denominators displayed',`$('comparison').tBodies[0].rows.length===current.ground_truth.items.length&&$('globalMetrics').textContent.includes('TP')`);
     await check('evaluation: GT evidence selection',`(()=>{selectGT(0);return selected.size===current.identity_anchors.items[0].tokens.length})()`);
    }
   }
   await call('Emulation.setDeviceMetricsOverride',{width:650,height:850,deviceScaleFactor:1,mobile:false});
   await check(kind+': responsive viewport',`document.documentElement.scrollWidth<=660`);
   const shot=await call('Page.captureScreenshot',{format:'png'});fs.writeFileSync(path.join(args.output,kind+'.png'),Buffer.from(shot.data,'base64'));
   await call('Emulation.clearDeviceMetricsOverride');
  }
  assert.deepEqual(report.errors,[]);assert.deepEqual(report.failed_requests,[]);assert.deepEqual(report.external_requests,[]);report.passed=true;
 }catch(e){report.passed=false;report.failure=String(e);process.exitCode=1;}
 finally{if(socket)socket.close();browser.kill();fs.writeFileSync(path.join(args.output,'report.json'),JSON.stringify(report,null,2));console.log(JSON.stringify(report));}
})().catch(e=>{console.error(e);process.exitCode=1;});
