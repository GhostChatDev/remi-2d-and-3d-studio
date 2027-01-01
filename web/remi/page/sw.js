/* Keeps Remi Game Studio on a device for days without internet. It is only here where somebody put Remi on the device (page/device.js): never for a passer-by, never
   in the frame of Ghost Chat, never in a packed game.
     Every file lies here once, under the sum of what is in it. tools/build.js writes the list of names and sums below, so each build has another sw.js. The browser
     asks for this file at each start, past its own store: with a new one only the files that changed come down, and at the next start they are taken all at once.
     The way back: the address of the page with ?fresh behind it throws all of this away, and so does "Try again" when the workshop does not open. For everybody at
     once: "device": false in remi.build.json. The list is empty then, and this file takes itself away. Games are not kept here, so none is lost. */
'use strict';
const PARTS = null /*parts*/, STORE = 'remi-studio', HERE = self.registration.scope;
const key = (name) => HERE + name + '?v=' + PARTS[name];
const away = () => caches.delete(STORE).then(() => self.registration.unregister());

/** One file with just the sum that stands in the list; anything else is of another build, and this one is not finished then. */
async function bring(name) {
  for (const cache of ['default', 'reload']) {
    const answer = await fetch(HERE + name, { cache });
    if (!answer.ok) continue;
    const bytes = await answer.arrayBuffer(), sum = Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', bytes))).map((b) => b.toString(16).padStart(2, '0')).join('');
    if (!sum.startsWith(PARTS[name])) continue;
    const headers = {};                                                    // not all: what comes out of the store is unpacked already
    for (const h of ['content-type', 'content-security-policy', 'x-content-type-options', 'referrer-policy']) if (answer.headers.get(h)) headers[h] = answer.headers.get(h);
    return new Response(bytes, { headers });
  }
  throw new Error(name + ' did not come as it should');
}
async function pack() {
  const store = await caches.open(STORE), there = new Set((await store.keys()).map((r) => r.url));
  for (const name of Object.keys(PARTS)) if (!there.has(key(name))) await store.put(key(name), await bring(name));      // broken off: the next time goes on from here
}
async function tidy() {
  const store = await caches.open(STORE), mine = new Set(Object.keys(PARTS).map(key));
  await Promise.all((await store.keys()).filter((r) => !mine.has(r.url)).map((r) => store.delete(r)));
  await self.clients.claim();
}

self.addEventListener('install', (e) => { if (PARTS) e.waitUntil(pack()); else self.skipWaiting(); });
self.addEventListener('activate', (e) => e.waitUntil(PARTS ? tidy() : away()));
/** A page that has just begun lets the new one take over; not while Remi is open a second time. */
self.addEventListener('message', (e) => { if (e.data === 'go') e.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((all) => all.length < 2 && self.skipWaiting())); });
self.addEventListener('fetch', (e) => {
  const url = new URL(e.request.url), ask = e.request;
  if (!PARTS || ask.method !== 'GET' || !url.href.startsWith(HERE) || ask.destination === 'iframe') return;
  if (ask.mode === 'navigate' && url.searchParams.has('fresh')) { e.respondWith(fetch(ask).then((r) => (r.ok ? away().then(() => r) : r))); return; }
  const name = (url.origin + url.pathname).slice(HERE.length) || 'index.html';
  if (!Object.prototype.hasOwnProperty.call(PARTS, name)) return;
  // The page in somebody's frame came from the net, so its scripts come from there too: never half of one version and half of another.
  e.respondWith((e.clientId ? self.clients.get(e.clientId) : Promise.resolve()).then((c) => (c && c.frameType === 'nested' ? fetch(ask) : caches.match(key(name), { cacheName: STORE }).then((r) => r || fetch(ask)))));
});
