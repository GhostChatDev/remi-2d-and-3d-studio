const {chromium,devices}=require('playwright');const S='/tmp/claude-0/s/105609512597/scratchpad/';
const http=require('http'),fs=require('fs'),path=require('path');const R=S+(process.env.PG||'pageMain');
const T={'.html':'text/html','.js':'text/javascript','.css':'text/css','.json':'application/json','.svg':'image/svg+xml','.png':'image/png','.jpg':'image/jpeg'};
const srv=http.createServer((q,r)=>{let f=path.join(R,decodeURIComponent(q.url.split('?')[0]));if(f.endsWith('/'))f+='index.html';fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream'});r.end(b)})}).listen(0,async()=>{
 const url='http://127.0.0.1:'+srv.address().port+'/';const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});
 const phone=process.argv[2]==='phone',playFirst=process.argv[3]==='played',kind=process.argv[4]||'side-action';
 const c=await b.newContext(phone?{...devices['iPhone 13']}:{viewport:{width:1280,height:860}});const p=await c.newPage();p.setDefaultTimeout(5000);p.on('pageerror',e=>console.log('ERR',e.message));
 await p.goto(url);await p.waitForFunction(()=>window.Remi&&Remi.game&&Remi.game.running(),null,{timeout:60000});await p.waitForTimeout(800);
 await p.evaluate(()=>{const b=[...document.querySelectorAll('button')].find(b=>b.innerText.trim()==='Skip');if(b)b.click()});await p.waitForTimeout(300);
 if(kind!=='side-action'){await p.evaluate(k=>Remi.app.set({kind:k}),kind);await p.waitForTimeout(1500)}
 const tap=async l=>phone?l.tap():l.click();
 if(playFirst){await tap(p.locator('#play'));await p.waitForTimeout(1200);await p.evaluate(()=>{});await tap(p.locator('#leave'));await p.waitForTimeout(700)}
 const now=()=>p.evaluate(()=>{const g=JSON.parse(JSON.stringify(Remi.app.now()));delete g.way;return JSON.stringify(g)});
 const tools=['name','hero','moves','world','room','feel','sound','build','keep'];
 for(const t of tools){const out=[];try{
   const tab=p.locator('#panel .tabs [data-tool='+t+']:visible, #nav [data-tool='+t+']:visible').first();if(!await tab.count()){out.push('NO TAB');console.log(t,out.join());continue}
   await tab.scrollIntoViewIfNeeded();await tap(tab);await p.waitForTimeout(500);const which=await p.evaluate(()=>Remi.tools.which());out.push(which===t?'opens':'OPENS '+which);
   const list=await p.locator('.tool button:visible, .tool input:visible').all();let worked=0,tried=0,dead=[];
   for(const l of list.slice(0,14)){const txt=((await l.getAttribute('aria-label').catch(()=>''))||(await l.innerText().catch(()=>''))||'').replace(/\s+/g,' ').slice(0,24);const kindOf=await l.evaluate(e=>e.tagName+(e.type||'')).catch(()=>null);if(!kindOf)continue;if(/file|download|zip|project|android|link|picture|share|code/i.test(txt)&&t==='keep')continue;
     const before=await now(),html=await p.evaluate(()=>document.querySelector('.tool').innerHTML.length+document.getElementById('says').textContent+document.body.className);tried++;
     try{await l.scrollIntoViewIfNeeded({timeout:1500});if(/range/.test(kindOf)){const bx=await l.boundingBox();if(phone)await p.touchscreen.tap(bx.x+bx.width*0.85,bx.y+bx.height/2);else await p.mouse.click(bx.x+bx.width*0.85,bx.y+bx.height/2)}else if(/INPUT/.test(kindOf)){await l.fill('Moss Bell')}else phone?await l.tap({timeout:1500}):await l.click({timeout:1500});await p.waitForTimeout(160);
      const after=await now(),h2=await p.evaluate(()=>document.querySelector('.tool').innerHTML.length+document.getElementById('says').textContent+document.body.className);if(after!==before||h2!==html)worked++;else dead.push(txt||kindOf)}catch(e){dead.push('!'+txt+' '+String(e.message).split('\n')[0].slice(0,60))}
     if(await p.evaluate(()=>Remi.tools.which())!==t)break}
   out.push(worked+'/'+tried+' do something'+(dead.length?' | quiet: '+dead.join('; '):''));}catch(e){out.push('FAILED '+String(e.message).split('\n')[0].slice(0,140))}
  console.log(t.padEnd(6),out.join(', '))}
 await p.screenshot({path:S+'tools_'+(phone?'p':'d')+'.png'});await b.close();srv.close()});
