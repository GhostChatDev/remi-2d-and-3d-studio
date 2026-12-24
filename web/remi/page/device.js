/* Remi on one's own device: "Put Remi on this device" in the menu, where the browser can do it, and starting without internet afterwards (sw.js).
   A passer-by gets nothing of this but the button. Not in a frame, not in our own apps (they set RemiShell, see share.js), not in a packed game: this file is not in there.
     Remi.device.begin({say, open, credits})     shows the button if there is a way. panel(title, lead, node): how the page shows something else in its panel
     Remi.device.mend()                          for "Try again": if an own copy lies here, it is thrown away and the page comes anew from the net */
(function (root) {
  'use strict';
  var Remi = root.Remi, nav = root.navigator, can = false, asked = null, o = null, packs = false;
  try { can = root.parent === root && !root.RemiShell && root.isSecureContext && !!nav.serviceWorker && !!root.caches && Remi.sizes.device > 0; } catch (e) { /* forbidden here */ }
  var installed = nav.standalone === true || matchMedia('(display-mode: standalone)').matches;
  var ios = /iPhone|iPad|iPod/.test(nav.userAgent) || /Macintosh/.test(nav.userAgent) && nav.maxTouchPoints > 1;
  var safari = /^((?!Chrome|Chromium|Edg|Firefox|Android).)*Version\/(\d+).*Safari/.exec(nav.userAgent), dock = !ios && /Macintosh/.test(nav.userAgent) && safari && +safari[2] >= 17;

  function mine() { return nav.serviceWorker.getRegistrations().then(function (l) { return l.filter(function (r) { return location.href.indexOf(r.scope) === 0; })[0]; }); }
  /** Everything comes along. Said only when somebody asked for it. */
  function pack(loud) {
    if (packs) return; packs = true;
    nav.serviceWorker.register('sw.js', { updateViaCache: 'none' }).then(function (reg) {
      var one = reg.installing;
      if (reg.active) reg.update().catch(function () {});                  // is there a newer one? The browser would look too, but when it likes
      if (!loud || !one || reg.active) return;
      o.say('I pack my things for this device, ' + Remi.sizes.device + ' MB. Stay a moment.', { pose: 'think' });
      one.addEventListener('statechange', function () {
        if (one.state === 'activated') o.say('All of me is here now. I also work without the internet.', { must: true, pose: 'cheer' });
        if (one.state === 'redundant') o.say('Not everything came along yet. I go on the next time you open me.', { must: true, pose: 'oops' });
      });
    }).catch(function (e) { console.warn(e); });
  }
  /** A newer one that is ready: now, before anything runs, is the moment to take it. Once, so that nothing can go round in circles. */
  function renew() {
    var late; try { late = Date.now() - (+sessionStorage.getItem('remi.renewed') || 0) < 20000; } catch (e) { return; }
    mine().then(function (reg) {
      if (!reg || !reg.waiting || late) return;
      nav.serviceWorker.addEventListener('controllerchange', function () { sessionStorage.setItem('remi.renewed', Date.now()); location.reload(); }, { once: true });
      reg.waiting.postMessage('go');
    }).catch(function () {});
  }

  function steps() {
    var el = Remi.tools.el, all = ios ? ['Tap the Share button of the browser: a square with an arrow. If you see none, tap the three dots first.', 'Tap "Add to Home Screen". It may hide behind "More".', 'Tap "Add". Now Remi sits beside your other apps.'] :
      ['In the menu at the top of the screen, open "File".', 'Choose "Add to Dock", then "Add".'];
    all.push('Open him from there once while you have internet. He brings everything along, ' + Remi.sizes.device + ' MB. After that he also works without.');
    o.panel('Put Remi on this device', 'So he opens like any other app.', [el('ol', { class: 'steps' }, all.map(function (t) { return el('li', { text: t }); })),
      el('p', { class: 'hint', text: 'That Remi has a shelf of his own. To take a game along: Keep, "Save the file" here, then "Open a file" there.' })]);
    o.say('Here is how. Then I sit beside your other apps.', { must: true, pose: 'wave' });
  }
  function button() { document.getElementById('device').hidden = !(can && !installed && (asked || ios || dock)); }

  /** Asked for with ?fresh: the own copy goes, and is not made anew before the next start. */
  function away() { return Promise.all([caches.delete('remi-studio'), mine().then(function (reg) { return reg && reg.unregister(); })]); }
  var fresh = /[?&]fresh\b/.test(location.search);

  if (can) {
    if (fresh) away().catch(function () {}).then(function () { history.replaceState(null, '', location.pathname + location.hash); });
    else if (nav.serviceWorker.controller) renew();
    addEventListener('beforeinstallprompt', function (e) { e.preventDefault(); asked = e; if (o) button(); });      // no banner over the game: the button waits in the menu
    addEventListener('appinstalled', function () { asked = null; installed = true; if (o) { button(); pack(true); } });
  }
  Remi.device = {
    begin: function (how) {
      o = how; button();
      document.getElementById('device').addEventListener('click', function () { if (asked) { asked.prompt(); asked = null; button(); } else steps(); });
      if (!can || fresh || !(installed || nav.serviceWorker.controller)) return;
      var go = function () { pack(installed); };                           // after the game itself, which is what somebody waits for
      if (installed && nav.storage && nav.storage.persist) nav.storage.persist().catch(function () {});
      if (nav.serviceWorker.controller) go(); else setTimeout(go, 6000);
    },
    mend: function () {
      if (!can || !nav.serviceWorker.controller) return Promise.resolve();
      return fetch('sw.js?' + Date.now(), { cache: 'no-store' }).then(function (r) {
        if (!r.ok) return;
        return away().then(function () { location.reload(); return new Promise(function () {}); });
      }, function () { /* no internet: what is here stays here */ });
    }
  };
})(globalThis);
