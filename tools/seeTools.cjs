const {chromium,devices}=require('playwright');const S='/tmp/claude-0/s/105609512597/scratchpad/';
const http=require('http'),fs=require('fs'),path=require('path');const R=S+(process.env.PG||'pageMain');
const T={'.html':'text/html','.js':'text/javascript','.css':'text/css','.json':'application/json','.svg':'image/svg+xml','.png':'image/png','.jpg':'image/jpeg'};
const srv=http.createServer((q,r)=>{let f=path.join(R,decodeURIComponent(q.url.split('?')[0]));if(f.endsWith('/'))f+='index.html';fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream'});r.end(b)})}).listen(0,async()=>{
 const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});const [w,h]=(process.argv[2]||'390x664').split('x').map(Number);
 const p=await (await b.newContext({viewport:{width:w,height:h},hasTouch:true,isMobile:true,deviceScaleFactor:1})).newPage();await p.goto('http://127.0.0.1:'+srv.address().port+'/');await p.waitForFunction(()=>window.Remi&&Remi.game&&Remi.game.running(),null,{timeout:60000});await p.waitForTimeout(600);
 await p.evaluate(()=>{const b=[...document.querySelectorAll('button')].find(b=>b.innerText.trim()==='Skip');if(b)b.click()});
 for(const t of (process.argv[3]||'name,hero,moves,world,room,feel,sound,build,keep').split(',')){await p.evaluate(t=>Remi.app.open(t),t);await p.waitForTimeout(800);await p.screenshot({path:S+'st_'+t+'.png'});
  console.log(t,JSON.stringify(await p.evaluate(()=>{const q=s=>{const e=document.querySelector(s);if(!e||!e.offsetWidth)return null;const r=e.getBoundingClientRect();return [Math.round(r.top),Math.round(r.bottom)]};const c=q('.composerWrap'),tool=q('.tool');return {frame:q('#frame'),tabs:q('.tabs'),tool,composer:c,room:c&&tool?Math.min(c[0],innerHeight)-Math.max(tool[0],0):null,puppet:q('.puppet')}})))}
 await b.close();srv.close()});
