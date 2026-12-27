const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');const S='/tmp/claude-0/s/105609512597/scratchpad/';const D=S+(process.env.PAGE||'pageH');
const T={'.html':'text/html','.js':'text/javascript','.css':'text/css','.svg':'image/svg+xml','.png':'image/png','.webp':'image/webp','.jpg':'image/jpeg','.woff2':'font/woff2'};
(async()=>{
 const srv=http.createServer((q,r)=>{const f=path.join(D,decodeURIComponent(q.url.split('?')[0]).replace(/\/$/,'/index.html'));fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream'});r.end(b)})}).listen(0);
 const url='http://localhost:'+srv.address().port+'/';const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage({viewport:{width:1280,height:800}});
 const bad=[];p.on('console',m=>{if(['error','warning'].includes(m.type()))bad.push(m.text().slice(0,260))});p.on('pageerror',e=>bad.push('PAGE '+String(e).slice(0,300)));const got=[];p.on('response',r=>{if(/heroes/.test(r.url()))got.push(r.url().split('/').pop()+' '+r.status())});
 await p.goto(url);await p.waitForFunction(()=>window.Remi&&Remi.game&&Remi.game.running&&Remi.game.running(),null,{timeout:60000}).catch(()=>bad.push('NOT RUNNING'));await p.waitForTimeout(1500);await p.screenshot({path:S+'h0.png'});
 await p.evaluate(()=>Remi.tools&&Remi.tools.open?Remi.tools.open('hero'):0).catch(e=>bad.push(String(e)));await p.waitForTimeout(700);await p.screenshot({path:S+'h1.png'});
 let i=2;for(const w of (process.env.WHO||'Mira,Bram').split(',')){const n=p.getByRole('radio',{name:w});if(await n.count())await n.first().click();else bad.push('no radio '+w);await p.waitForTimeout(2500);await p.screenshot({path:S+'h'+(i++)+'.png'});}
 console.log('fetched',got.join(', '));console.log([...new Set(bad)].slice(0,14).join('\n'));await b.close();srv.close();
})();
