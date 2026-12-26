/* "How it works": seven short steps on the real controls. A light ring stands round each one, everything can still be used meanwhile, and Skip is always there.
   It comes by itself once, the first time somebody opens the page on this device (prefs.tour in the shelf), and later only from its button in the menu.
     Remi.tour.steps(kind)     [{tool, find, says, title}], for the tests too: tests/tour.test.js, and in a browser: tests/browser.cjs ... tour */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports, all = node ? require('../choices.json') : null;
  var o = null, at = -1, list = [], card = null, ring = null, timer = 0, back = null;
  /** find: the control, the first of them that is there and can be seen. tool: the panel it lies in. */
  function steps(kind) {
    var room = (all || Remi.all).games[kind].room;
    return [
      { title: 'Pick a kind', tool: 'name', find: '[role=radiogroup][aria-label="What kind of game?"]', says: 'Tap the kind of game you like. All of them are 2D today, the first 3D one comes later.' },
      { title: 'Pick a beginning', tool: 'name', find: '[role=radiogroup][aria-label="How it begins"]', says: 'Each of these is a whole small game to start from.' },
      { title: 'Turn a dial', tool: 'feel', find: '#tool-feel .slide', says: 'Pull one, and the game that runs feels different at once.' },
      room ? { title: 'Draw', tool: 'room', find: '#tool-room .signs', says: 'Take a thing here, then draw it into the game with your finger or the mouse.' }
        : { title: 'Lay the road', tool: 'room', find: '#tool-room .slide', says: 'Here you say what lies on his way. The road lays itself.' },
      { title: 'Tell Remi', tool: '', find: '#composer', says: 'Or just say it: "make it night", "jump higher". Undo takes it back.' },
      { title: 'Play', tool: '', find: '#play', says: 'Play whenever you like. The cross brings you back here.' },
      { title: 'It is yours', tool: 'keep', find: '#panel .tabs [data-tool=keep], #nav [data-tool=keep], #tool-keep', says: 'Keep it as a page, a file or a Godot project. Bigger wishes go to Ghost Code, in Build.' }];
  }
  if (node) { module.exports = { steps: steps }; return; }

  function seen(e) { var r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0 && getComputedStyle(e).visibility !== 'hidden'; }
  function target() { return Array.prototype.filter.call(document.querySelectorAll(list[at].find), function (e) { return seen(e) && !(e.closest('#sidebar') && document.querySelector('#sidebar').getBoundingClientRect().right <= 0); })[0] || null; }
  function button(cls, words, does) { var b = document.createElement('button'); b.type = 'button'; b.className = cls; b.textContent = words; b.addEventListener('click', does); return b; }
  function build() {
    ring = document.createElement('div'); ring.className = 'tourRing'; ring.setAttribute('aria-hidden', 'true');
    card = document.createElement('div'); card.className = 'tour'; card.setAttribute('role', 'dialog'); card.setAttribute('aria-labelledby', 'tourTitle'); card.setAttribute('aria-describedby', 'tourSays');
    var head = document.createElement('p'), title = document.createElement('b'), n = document.createElement('span'), says = document.createElement('p'), row = document.createElement('div');
    title.id = 'tourTitle'; n.id = 'tourAt'; says.id = 'tourSays'; head.className = 'tourHead'; row.className = 'tourRow'; head.append(title, n);
    card.next = button('primary', 'Next', function () { go(at + 1); }); card.before = button('quiet', 'Back', function () { go(at - 1); });
    row.append(button('quiet skipTour', 'Skip', function () { end(); }), card.before, card.next); card.append(head, says, row); document.body.append(ring, card);
    card.addEventListener('keydown', function (e) {
      if (e.key === 'ArrowRight') { e.preventDefault(); go(at + 1); } else if (e.key === 'ArrowLeft') { e.preventDefault(); go(at - 1); }
    });
  }
  /** From wherever one is: Escape skips it, and does nothing else then. */
  function escape(e) { if (e.key === 'Escape' && !document.body.classList.contains('playing')) { e.preventDefault(); e.stopPropagation(); end(); } }
  /** What is seen of the panel: on a phone its row of tools stays above it. */
  function seat(t) {
    var p = document.getElementById('panel').getBoundingClientRect(), tabs = document.querySelector('#panel .tabs'), b = tabs && !tabs.contains(t) && seen(tabs) ? tabs.getBoundingClientRect().bottom : 0;
    return { top: Math.max(p.top, b < p.bottom ? b : 0), bottom: p.bottom, left: p.left, right: p.right };
  }
  /** The ring round the control, the card where there is room: below, above, else over the game. */
  function place() {
    var t = at >= 0 && target(); if (!card) return;
    if (document.body.classList.contains('playing')) { ring.hidden = card.hidden = true; return; } card.hidden = false;
    ring.hidden = !t; var w = innerWidth, h = innerHeight, r = t ? t.getBoundingClientRect() : { left: w / 2, right: w / 2, top: h / 2, bottom: h / 2, width: 0 }, clip = t && t.closest('#panel') ? seat(t) : { top: 0, bottom: h };
    var foot = document.querySelector('.composerWrap').getBoundingClientRect(), low = t && t.closest('#panel') && foot.top > clip.top && foot.top < clip.bottom && foot.left < clip.right ? foot.top : clip.bottom, top = Math.max(r.top, clip.top, 0) - 6, bottom = Math.min(r.bottom, low, h) + 6;
    ring.style.cssText = 'left:' + (Math.max(r.left, 6) - 6) + 'px;top:' + top + 'px;width:' + (Math.min(r.right, w - 6) - Math.max(r.left, 6) + 12) + 'px;height:' + Math.max(bottom - top, 0) + 'px';
    var c = card.getBoundingClientRect(), y = bottom + 12 + c.height < h - 8 ? bottom + 12 : top - 12 - c.height > 8 ? top - 12 - c.height : r.left - c.width - 18 > 8 || w - r.right - c.width - 18 > 8 ? Math.min(Math.max(top, 8), h - c.height - 8) : 8;
    var beside = y !== bottom + 12 && y !== top - 12 - c.height, x = beside && r.left - c.width - 18 > 8 ? r.left - c.width - 18 : beside && w - r.right - c.width - 18 > 8 ? r.right + 18 : r.left + r.width / 2 - c.width / 2;
    card.style.left = Math.min(Math.max(x, 8), w - c.width - 8) + 'px'; card.style.top = y + 'px';
  }
  function go(n) {
    if (n >= list.length) return end(true);
    list = steps(o.kind()); at = Math.max(n, 0); var s = list[at], t;
    if (s.tool) o.open(s.tool);
    card.querySelector('#tourTitle').textContent = s.title; card.querySelector('#tourAt').textContent = at + 1 + ' of ' + list.length; card.querySelector('#tourSays').textContent = s.says;
    card.before.hidden = !at; card.next.textContent = at === list.length - 1 ? 'Done' : 'Next';
    t = target(); if (t) t.scrollIntoView({ block: t.getBoundingClientRect().height > innerHeight * 0.3 ? 'start' : 'center', behavior: 'auto' });
    if (t && t.closest('#panel')) { var gap = seat(t).top + 10 - t.getBoundingClientRect().top; if (gap > 0) document.getElementById('panel').scrollTop -= gap; }
    place(); card.next.focus({ preventScroll: true });
  }
  function end(done) {
    if (at < 0) return; at = -1; clearInterval(timer); removeEventListener('resize', place); document.removeEventListener('keydown', escape, true); card.remove(); ring.remove(); card = ring = null;
    if (done) o.open('name');
    if (back && back.isConnected && seen(back)) back.focus({ preventScroll: true }); else { var p = document.getElementById('play'); if (p) p.focus({ preventScroll: true }); }
  }
  function begin() {
    if (at >= 0) return; back = document.activeElement; list = steps(o.kind()); build(); addEventListener('resize', place); document.addEventListener('keydown', escape, true);
    timer = setInterval(place, 250);                                            // somebody uses the control, the panel grows: the ring goes along
    go(0);
  }
  /** host: {kind(), open(tool), was(): has it come by itself already?, came()}. */
  Remi.tour = { steps: steps, start: function (host) { o = host; }, begin: begin, end: end, on: function () { return at >= 0; }, first: function () { if (o && !o.was()) { o.came(); begin(); } } };
})(typeof globalThis !== 'undefined' ? globalThis : this);
