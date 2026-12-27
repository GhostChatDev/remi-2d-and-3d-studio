const {chromium,devices}=require('playwright');const S='/tmp/claude-0/s/105609512597/scratchpad/';
const http=require('http'),fs=require('fs'),path=require('path');const R=S+'pageK';
const T={'.html':'text/html','.js':'text/javascript','.css':'text/css','.json':'application/json','.svg':'image/svg+xml','.png':'image/png','.jpg':'image/jpeg','.wasm':'application/wasm'};
const srv=http.createServer((q,r)=>{let f=path.join(R,decodeURIComponent(q.url.split('?')[0]));if(f.endsWith('/'))f+='index.html';fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream'});r.end(b)})}).listen(0,async()=>{
 const url='http://127.0.0.1:'+srv.address().port+'/';const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});
 const c=await b.newContext({viewport:{width:1100,height:800}});const p=await c.newPage();p.on('pageerror',e=>console.log('ERR',e.message));
 await p.goto(url);await p.waitForTimeout(1500);
 await p.evaluate(()=>{const b=[...document.querySelectorAll('button')].find(b=>b.innerText.trim()==='Skip');if(b)b.click()});await p.waitForTimeout(400);
 await p.evaluate(()=>[...document.querySelectorAll('button')].find(b=>/^Hero/.test(b.innerText.trim())).click());
 for(const [n,h] of [['1',{look:'nettle',main:'own',second:'own'}],['2',{look:'wanderer',main:'sky',second:'own'}],['3',{look:'tin',main:'own',second:'own'}]]){
  await p.evaluate(h=>Remi.app.set({hero:h}),h);await p.waitForTimeout(3500);await p.screenshot({path:S+'lk'+n+'.png'})}
 await b.close();srv.close()});
