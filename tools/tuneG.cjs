const {chromium}=require('playwright');const S='/tmp/claude-0/s/105609512597/scratchpad/';
const http=require('http'),fs=require('fs'),path=require('path');const R=S+(process.env.PG||'pageL');let got=[],slow=+process.env.SLOW||0,gone=process.env.GONE;
const T={'.html':'text/html','.js':'text/javascript','.css':'text/css','.json':'application/json','.svg':'image/svg+xml','.png':'image/png','.jpg':'image/jpeg'};
const srv=http.createServer((q,r)=>{let n=decodeURIComponent(q.url.split('?')[0]),f=path.join(R,n);if(f.endsWith('/'))f+='index.html';if(gone&&n.includes('tunes/')){if(gone!=='always')gone='';got.push([n,'REFUSED']);r.writeHead(503);return r.end()}
 fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}got.push([n,b.length]);setTimeout(()=>{r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream'});r.end(b)},n.includes('tunes/')?slow:0)})}).listen(0,async()=>{
 const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required']});
 const p=await (await b.newContext({viewport:{width:1100,height:800}})).newPage();p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>{if(m.type()==='error'||m.type()==='warning')console.log('CON',m.text().slice(0,200))});
 await p.addInitScript(()=>{const o=AudioNode.prototype.connect;AudioNode.prototype.connect=function(to,...a){if(to===this.context.destination&&!this.__a){this.__a=1;const an=this.context.createAnalyser();an.fftSize=32768;o.call(this,an);(window.__an=window.__an||[]).push(an)}return o.call(this,to,...a)};
  window.peak=()=>Math.max(0,...(window.__an||[]).map(a=>{const d=new Float32Array(a.fftSize);a.getFloatTimeDomainData(d);return d.reduce((m,x)=>Math.max(m,Math.abs(x)),0)}))});
 const t0=Date.now();await p.goto('http://127.0.0.1:'+srv.address().port+'/');
 await p.waitForFunction(()=>window.Remi&&Remi.game&&Remi.game.running(),{timeout:60000});
 const mb=l=>(l.reduce((n,x)=>n+(+x[1]||0),0)/1e6).toFixed(1);console.log('running after',Date.now()-t0,'ms; MB so far',mb(got),'tunes',JSON.stringify(got.filter(x=>x[0].includes('tunes'))));
 await p.evaluate(()=>{const b=[...document.querySelectorAll('button')].find(b=>b.innerText.trim()==='Skip');if(b)b.click()});
 const hear=async(w)=>{let m=0;for(let i=0;i<8;i++){await p.waitForTimeout(400);m=Math.max(m,await p.evaluate(()=>peak()))}console.log(w,'peak',m.toFixed(3),JSON.stringify(got.filter(x=>x[0].includes('tunes'))))};
 await p.waitForTimeout(gone===''&&process.env.GONE?4500:1500);await hear('first tune');
 for(const t of ['pond']){await p.evaluate(t=>Remi.app.set({sound:{tune:t}}),t);await p.waitForTimeout(1200);await hear(t)}
 console.log('still running',await p.evaluate(()=>Remi.game.running()),'talk:',await p.evaluate(()=>(document.querySelector('#say,.bubble,[role=status]')||{}).innerText));await p.evaluate(()=>document.querySelector('#play').click());await p.waitForTimeout(1500);await p.keyboard.press('Space');await p.waitForTimeout(300);const pic=await p.evaluate(()=>Remi.game.picture(480).then(x=>x.w+'x'+x.h));console.log('picture after play',pic);await b.close();srv.close()});
