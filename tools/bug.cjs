const {chromium,devices}=require('playwright');const S='/tmp/claude-0/s/105609512597/scratchpad/';
const http=require('http'),fs=require('fs'),path=require('path');const R=S+(process.env.PG||'pageK');
const T={'.html':'text/html','.js':'text/javascript','.css':'text/css','.json':'application/json','.svg':'image/svg+xml','.png':'image/png','.jpg':'image/jpeg'};
const srv=http.createServer((q,r)=>{let f=path.join(R,decodeURIComponent(q.url.split('?')[0]));if(f.endsWith('/'))f+='index.html';fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream'});r.end(b)})}).listen(0,async()=>{
 const url='http://127.0.0.1:'+srv.address().port+'/';const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});
 const phone=process.argv[2]==='phone',kinds=(process.argv[3]||'side-action').split(',');
 const c=await b.newContext(phone?{...devices['iPhone 13']}:{viewport:{width:1280,height:800}});const p=await c.newPage();p.on('pageerror',e=>console.log('ERR',e.message));
 await p.goto(url);await p.waitForFunction(()=>window.Remi&&Remi.game&&Remi.game.running(),{timeout:60000});
 await p.evaluate(()=>{const b=[...document.querySelectorAll('button')].find(b=>b.innerText.trim()==='Skip');if(b)b.click();
  window.log=[];const strip=()=>{const g=JSON.parse(JSON.stringify(Remi.app.now()));delete g.way;return g};window.base=JSON.stringify(strip());
  setInterval(()=>{const g=strip(),t=JSON.stringify(g);if(t!==base){const a=JSON.parse(base);log.push('CHANGED '+Object.keys({...a,...g}).filter(k=>JSON.stringify(a[k])!==JSON.stringify(g[k])).map(k=>k+': '+String(JSON.stringify(a[k])).slice(0,60)+' -> '+String(JSON.stringify(g[k])).slice(0,60)).join(' ; ')+' | '+document.getElementById('says').textContent.slice(0,70));base=t}},100);
  const o=Remi.game.send;window.sent=[];Remi.game.send=function(w){if(w.do!=='press')sent.push(w.do+(w.do==='choose'?'':JSON.stringify(w).slice(0,60)));return o(w)}});
 for(const k of kinds){
  await p.evaluate(k=>{Remi.app.set({kind:k})},k);await p.waitForTimeout(1800);
  if(process.argv[4]){await p.evaluate(t=>Remi.app.open(t),process.argv[4]);await p.waitForTimeout(400);const cards=p.locator('.tool button.pick');if(await cards.count()){const l=cards.nth(1);phone?await l.tap():await l.click();await p.waitForTimeout(600)}}
  await p.evaluate(()=>{log.length=0;sent.length=0});
  const play=p.locator('#play');phone?await play.tap():await play.click();await p.waitForTimeout(800);
  if(phone){const acts=['right','jump','attack','dash','left','up','down','special','shoot'];const cdp=await c.newCDPSession(p);
   for(let i=0;i<70;i++){const a=acts[(i*7+(i>>2))%acts.length];const r=await p.evaluate(a=>{const e=document.querySelector('.thumb[data-act="'+a+'"]');if(!e||!e.offsetWidth)return null;const r=e.getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2]},a);if(!r)continue;
    await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:r[0],y:r[1]}]});await p.waitForTimeout(60+i%5*30);await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});}
   for(let i=0;i<14;i++){const x=40+(i*97)%310,y=60+(i*211)%700;const at=await p.evaluate(([x,y])=>{const e=document.elementFromPoint(x,y);return e?(e.id||e.className||e.tagName)+' '+(e.closest('button')?.innerText||'').slice(0,30):''},[x,y]);await p.touchscreen.tap(x,y);await p.waitForTimeout(320);const n=await p.evaluate(()=>log.length+' '+document.body.classList.contains('playing'));console.log('tap',x,y,at,'->',n)}
  }else{const keys=['ArrowRight','z','x','c','Space','ArrowLeft','f','v','ArrowUp','x','x','Enter','ArrowDown'];for(let i=0;i<110;i++){await p.keyboard.down(keys[(i*5+(i>>3))%keys.length]);await p.waitForTimeout(40+i%4*25);await p.keyboard.up(keys[(i*5+(i>>3))%keys.length])}}
  console.log('== '+k,JSON.stringify(await p.evaluate(()=>({log,sent:sent.slice(0,14),mode:document.body.dataset.mode,playing:document.body.classList.contains('playing'),focus:document.activeElement.id||document.activeElement.className}))));
  await p.screenshot({path:S+'bug_'+(phone?'p':'d')+'_'+k+'.png'});await p.keyboard.press('Escape');await p.waitForTimeout(300);
  await p.evaluate(()=>{if(document.body.classList.contains('playing'))document.getElementById('leave').click()});await p.waitForTimeout(500)}
 await b.close();srv.close()});
