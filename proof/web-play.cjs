// Plays the web build in a real browser and reports what the console says.
//   node proof/web-play.cjs <folder of the web build> <folder for pictures> [phone|desk] <step> <step> ...
// Steps: key:Enter  hold:KeyD:800  down:KeyX  up:KeyX  wait:2000  shot:name  tap:x,y  drag:x1,y1,x2,y2,ms  go:?game=blade  size:640x360  sound (how loud it is now)
// size: a smaller window; a 3D game on a machine without a graphics card can be too slow for a picture of 1280x720.
// tap and drag use parts of the page (0..1). Ends with 1 if the console had an error.
const { chromium } = require('playwright')
const http = require('http'), fs = require('fs'), path = require('path')
const [folder, pics, kind, ...steps] = process.argv.slice(2), root = path.resolve(folder)
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' }
const server = http.createServer((q, r) => {
  const file = path.join(root, path.normalize(decodeURIComponent(q.url.split('?')[0])).replace(/\/$/, '/index.html'))
  if (!file.startsWith(root) || !fs.existsSync(file)) { r.writeHead(404); return r.end() }
  r.writeHead(200, { 'content-type': TYPES[path.extname(file)] || 'application/octet-stream' })
  fs.createReadStream(file).pipe(r)
})
const wait = ms => new Promise(done => setTimeout(done, ms))
server.listen(0, '127.0.0.1', async () => {
  const at = `http://127.0.0.1:${server.address().port}/`
  const browser = await chromium.launch()
  const phone = kind === 'phone'
  const context = await browser.newContext(phone ? { viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true, deviceScaleFactor: 1 } : { viewport: { width: 1280, height: 720 } })
  const page = await context.newPage()
  await page.addInitScript(() => {                       // listens at the loudspeaker: is there really sound?
    const connect = AudioNode.prototype.connect
    AudioNode.prototype.connect = function (to, ...rest) {
      if (to === this.context.destination) {
        const ear = this.context.createAnalyser(); ear.fftSize = 32768; connect.call(this, ear); (window.ears ||= []).push(ear)
      }
      return connect.call(this, to, ...rest)
    }
  })
  const bad = []
  page.on('console', m => { const t = m.text(); if (m.type() === 'error' || /ERROR|error:/i.test(t)) bad.push(t); console.log(`[${m.type()}] ${t.slice(0, 400)}`) })
  page.on('pageerror', e => { bad.push(String(e)); console.log('[page error] ' + e) })
  page.on('response', r => { if (r.status() >= 400 && !r.url().includes('favicon')) { bad.push(r.url()); console.log(`[${r.status()}] ${r.url()}`) } })
  const touch = await context.newCDPSession(page)
  const dot = (type, points) => touch.send('Input.dispatchTouchEvent', { type, touchPoints: points })
  const px = (x, y) => ({ x: x * page.viewportSize().width, y: y * page.viewportSize().height })
  const open = async rest => {
    const from = Date.now()
    await page.goto(at + rest)
    await page.waitForFunction(() => { const s = document.getElementById('status'); return !s || s.style.visibility === 'hidden' || getComputedStyle(s).display === 'none' }, null, { timeout: 90000 })
    console.log(`started ${rest || '/'} in ${Date.now() - from} ms`)
  }
  const fingers = new Map()
  await open(steps[0]?.startsWith('go:') ? steps.shift().slice(3) : '')
  for (const step of steps) {
    const [what, a, b] = step.split(/:(.*)/s).flatMap((s, i) => i === 1 ? s.split(':') : [s])
    if (what === 'key') { await page.keyboard.down(a); await wait(90); await page.keyboard.up(a); await wait(+b || 250) }
    else if (what === 'hold') { await page.keyboard.down(a); await wait(+b); await page.keyboard.up(a) }
    else if (what === 'down') await page.keyboard.down(a)
    else if (what === 'up') await page.keyboard.up(a)
    else if (what === 'wait') await wait(+a)
    else if (what === 'sound') console.log('sound: ' + await page.evaluate(() => (window.ears || []).map(e => { const d = new Float32Array(e.fftSize); e.getFloatTimeDomainData(d); return e.context.state + ' peak ' + d.reduce((m, v) => Math.max(m, Math.abs(v)), 0).toFixed(3) }).join(', ') || 'nothing is connected'))
    else if (what === 'go') await open(a)
    else if (what === 'size') { const [width, height] = a.split('x').map(Number); await page.setViewportSize({ width, height }) }
    else if (what === 'shot') {
      const told = await page.screenshot({ path: path.join(pics, a + '.png') }).then(() => '', e => String(e))
      if (!told) console.log('picture ' + a)
      else { bad.push(told); console.log(`no picture ${a}: ${/timeout/i.test(told) ? 'this machine draws the page too slowly. Put size:640x360 before it (a 3D game on a machine without a graphics card needs that)' : told}`) }
    }
    else if (what === 'tap') { const [x, y, ms] = a.split(',').map(Number); fingers.set(1, { ...px(x, y), id: 1 }); await dot('touchStart', [...fingers.values()]); await wait(ms || 90); fingers.delete(1); await dot(fingers.size ? 'touchMove' : 'touchEnd', [...fingers.values()]); await wait(250) }
    else if (what === 'drag') {
      const [x1, y1, x2, y2, ms] = a.split(',').map(Number)
      await dot('touchStart', [{ ...px(x1, y1), id: 0 }])
      for (let i = 1; i <= 8; i++) { await dot('touchMove', [{ ...px(x1 + (x2 - x1) * i / 8, y1 + (y2 - y1) * i / 8), id: 0 }]); await wait(20) }
      await wait(ms || 200); await dot('touchEnd', [])
    } else throw new Error('no such step: ' + step)
  }
  console.log(bad.length ? `ERRORS: ${bad.length}` : 'NO ERRORS')
  await browser.close(); server.close(); process.exit(bad.length ? 1 : 0)
})
