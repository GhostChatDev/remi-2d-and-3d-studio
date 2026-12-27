const {chromium,devices}=require('playwright');const S='/tmp/claude-0/s/105609512597/scratchpad/';
const http=require('http'),fs=require('fs'),path=require('path');const R=S+(process.env.PG||'pageS');
const T={'.html':'text/html','.js':'text/javascript','.css':'text/css','.json':'application/json','.svg':'image/svg+xml','.png':'image/png','.jpg':'image/jpeg'};
const srv=http.createServer((q,r)=>{let f=path.join(R,decodeURIComponent(q.url.split('?')[0]));if(f.endsWith('/'))f+='index.html';fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream'});r.end(b)})}).listen(0,async()=>{
 const url='http://127.0.0.1:'+srv.address().port+'/';const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});
 for(const [n,d] of [['tall','iPhone 13'],['wide','iPhone 13 landscape'],['small','iPhone SE']]){
  const c=await b.newContext({...devices[d]});const p=await c.newPage();p.on('pageerror',e=>console.log('ERR',e.message));
  await p.goto(url);await p.waitForFunction(()=>window.Remi&&Remi.game&&Remi.game.running(),{timeout:60000});
  await p.evaluate(()=>{const b=[...document.querySelectorAll('button')].find(b=>b.innerText.trim()==='Skip');if(b)b.click()});await p.waitForTimeout(300);
  await p.evaluate(()=>document.querySelector('#play').click());await p.waitForTimeout(2500);
  const box=await p.evaluate(()=>[...document.querySelectorAll('.thumb')].filter(e=>getComputedStyle(e).display!=='none').map(e=>{const r=e.getBoundingClientRect();return [e.dataset.act,Math.round(r.left),Math.round(r.top),Math.round(r.width),Math.round(r.height)]}));
  const hit=(a,b)=>{const ax=a[1]+a[3]/2,ay=a[2]+a[4]/2,bx=b[1]+b[3]/2,by=b[2]+b[4]/2;return Math.hypot(ax-bx,ay-by)<(a[3]+b[3])/2};
  const bad=[];box.forEach((a,i)=>box.slice(i+1).forEach(b=>{if(hit(a,b))bad.push(a[0]+'/'+b[0])}));console.log(n,JSON.stringify(box),'overlap',bad.join(' ')||'none');
  await p.screenshot({path:S+'ph_'+n+'.png'});await c.close()}
 await b.close();srv.close()});
