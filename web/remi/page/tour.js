/* "How it works": seven short steps on the real controls. A light ring stands round each one, everything can still be used meanwhile, and Skip is always there.
   It comes by itself once, the first time somebody opens the page on this device (prefs.tour in the shelf), and later only from its button in the menu.
     Remi.tour.steps(kind)     [{tool, find, says, title}], for the tests too: tests/tour.test.js, and in a browser: tests/browser.cjs ... tour */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports, all = node ? require('../choices.json') : null;
  var o = null, at = -1, list = [], card = null, ring = null, timer = 0, back = null, kind = '', mine = false;
  /** find: the control, the first of them that is there and can be seen. tool: the panel it lies in. */
  function steps(kind) {
    var game = (all || Remi.all).games[kind], room = game.room, hits = game.gun ? 'X shoots' : 'X hits', duel = game.bout;
    return [
      { title: 'Pick a kind', tool: 'name', find: '[role=radiogroup][aria-label="What kind of game?"]', says: 'Tap the kind of game you like. These are 2D, seen from the side; the last card is 3D.' },
      { title: 'Pick a beginning', tool: 'name', find: '[role=radiogroup][aria-label="How it begins"]', says: 'Each of these is a whole small game to start from.' },
      { title: 'Turn a dial', tool: 'feel', find: '#tool-feel .slide', says: 'Pull one, the game changes at once. Hero, Moves, World and Sound can be changed too.' },
      room ? { title: 'Draw', tool: 'room', draw: true, find: '#tool-room .signs', says: 'Take a thing here, then draw it into the game with your finger or the mouse.' }
        : duel ? { title: 'Set the stage', tool: 'room', find: '#tool-room .slide', says: 'Here you say how good the rival is, how long a round lasts, and how wide the stage is.' }
        : { title: 'Lay the road', tool: 'room', find: '#tool-room .slide', says: 'Here you say what lies on his way. The road lays itself.' },
      { title: 'Tell Remi', tool: '', find: '#composer', says: 'Say it: "make it night". Undo takes it back, and Ghost Code builds bigger things for credits.' },
      { title: 'Play', tool: '', find: '#play', says: duel ? 'Win two rounds: X cuts, F guards: tap it just before he hits. On a phone you get buttons.' : (room ? 'Walk to the light: arrows walk, Z jumps, ' : 'Run as far as you can: Z jumps, ') + hits + '. On a phone you get buttons.' },
      { title: 'It is yours', tool: 'keep', find: '#panel .tabs [data-tool=keep], #nav [data-tool=keep], #tool-keep', says: 'It is kept in this browser by itself. Send it to a friend, or take a file to play anywhere.' }];
  }
  if (node) { module.exports = { steps: steps }; return; }

  function seen(e) { var r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0 && getComputedStyle(e).visibility !== 'hidden'; }
  function target() { return Array.prototype.filter.call(document.querySelectorAll(list[at].find), function (e) { return seen(e) && !(e.closest('#sidebar') && document.querySelector('#sidebar').getBoundingClientRect().right <= 0); })[0] || null; }
  function button(cls, words, does) { var b = document.createElement('button'); b.type = 'button'; b.className = cls; b.textContent = words; b.addEventListener('click', does); return b; }
  function build() {
    ring = document.createElement('div'); ring.className = 'tourRing'; ring.setAttribute('aria-hidden', 'true');
    card = document.createElement('div'); card.className = 'tour'; card.tabIndex = -1; card.setAttribute('role', 'dialog'); card.setAttribute('aria-labelledby', 'tourTitle'); card.setAttribute('aria-describedby', 'tourSays');
    var words = document.createElement('div'), head = document.createElement('p'), title = document.createElement('b'), n = document.createElement('span'), says = document.createElement('p'), row = document.createElement('div');
    words.setAttribute('aria-live', 'polite'); words.setAttribute('aria-atomic', 'true');      // every step is read out, for the button in focus stays the same
    title.id = 'tourTitle'; n.id = 'tourAt'; says.id = 'tourSays'; head.className = 'tourHead'; row.className = 'tourRow'; head.append(title, n); words.append(head, says);
    card.next = button('primary', 'Next', function () { go(at + 1); }); card.before = button('quiet', 'Back', function () { go(at - 1); });
    row.append(button('quiet skipTour', 'Skip', function () { end(); }), card.before, card.next); card.append(words, row); document.body.append(ring, card);
    card.addEventListener('keydown', function (e) { if (e.repeat && (e.key === 'Enter' || e.key === ' ')) e.preventDefault(); });      // a key that is held down turns one page, not all
  }
  function busy() { return document.body.classList.contains('playing') || document.body.classList.contains('menuOpen'); }      // the game or the menu lies over everything: the tour waits
  /** From wherever one is: Escape skips it, and does nothing else then. */
  function escape(e) { if (e.key === 'Escape' && !busy()) { e.preventDefault(); e.stopPropagation(); end(); } }
  /** What is seen of the panel: on a phone its row of tools stays above it, and the box for wishes may lie over its end. */
  function seat(t) {
    var p = document.getElementById('panel').getBoundingClientRect(), tabs = document.querySelector('#panel .tabs'), b = tabs && !tabs.contains(t) && seen(tabs) ? tabs.getBoundingClientRect().bottom : 0, f = document.querySelector('.composerWrap').getBoundingClientRect();
    return { top: Math.max(p.top, b < p.bottom ? b : 0), bottom: f.top > p.top && f.top < p.bottom && f.left < p.right && f.right > p.left ? f.top : p.bottom, left: p.left, right: p.right };
  }
  function write() {
    var s = list[at]; kind = o.kind(); card.querySelector('#tourTitle').textContent = s.title; card.querySelector('#tourAt').textContent = at + 1 + ' of ' + list.length; card.querySelector('#tourSays').textContent = s.says;
    card.before.hidden = !at; card.next.textContent = at === list.length - 1 ? 'Done' : 'Next';
  }
  function common(a, b) { return Math.max(0, Math.min(a.right, b.right) - Math.max(a.left, b.left)) * Math.max(0, Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top)); }
  /** The ring round the control, and the card where it covers least: neither the control nor the game that is spoken of. */
  function place() {
    if (at < 0 || !card) return;
    ring.hidden = card.hidden = busy(); if (busy()) return;
    if (kind !== o.kind()) { list = steps(o.kind()); write(); }                // another kind was picked meanwhile
    var t = target(), w = innerWidth, h = innerHeight, r = null, a, clip, frame = document.getElementById('frame').getBoundingClientRect(), c = card.getBoundingClientRect();
    if (t) {
      a = t.getBoundingClientRect(); clip = t.closest('#panel') ? seat(t) : { top: 0, bottom: h };
      r = { left: Math.max(a.left, 6) - 6, right: Math.min(a.right, w - 6) + 6, top: Math.max(a.top, clip.top, 0) - 6, bottom: Math.min(a.bottom, clip.bottom, h) + 6 };
      if (r.bottom - r.top < 30) r = null;                                     // scrolled away
    }
    ring.hidden = !r; if (r) ring.style.cssText = 'left:' + r.left + 'px;top:' + r.top + 'px;width:' + (r.right - r.left) + 'px;height:' + (r.bottom - r.top) + 'px';
    var middle = r ? (r.left + r.right - c.width) / 2 : (w - c.width) / 2, spots = r ? [[middle, r.bottom + 12], [middle, r.top - 12 - c.height], [r.left - c.width - 12, r.top], [r.right + 12, r.top]] : [], best = null, least = Infinity;
    spots.concat([[middle, frame.top - c.height - 8], [middle, 4], [8, 4], [middle, h - c.height - 8], [8, h - c.height - 8], [w - c.width - 8, h - c.height - 8]]).forEach(function (s) {
      var x = Math.min(Math.max(s[0], 8), w - c.width - 8), y = Math.min(Math.max(s[1], 4), Math.max(h - c.height - 4, 4)), box = { left: x, right: x + c.width, top: y, bottom: y + c.height };
      var bad = (r ? common(box, r) * 4 : 0) + (!r || /^(feel|room)$/.test(list[at].tool) ? common(box, frame) : 0);
      if (bad < least - 1) { least = bad; best = [x, y]; }
    });
    card.style.left = best[0] + 'px'; card.style.top = best[1] + 'px';
  }
  /** Only the panel and its row of tools move, never the page around them, also not the one around a frame. */
  function sight(t) {
    var tabs = t.closest('.tabs'), a = t.getBoundingClientRect(), p, b;
    if (tabs) { b = tabs.getBoundingClientRect(); tabs.scrollLeft += a.left + a.width / 2 - (b.left + b.width / 2); return; }
    if (!t.closest('#panel')) return;
    p = document.getElementById('panel'); b = seat(t); p.scrollTop += a.height > (b.bottom - b.top) * 0.8 ? a.top - b.top - 10 : a.top + a.height / 2 - (b.top + b.bottom) / 2;
  }
  function go(n, quiet) {
    if (n >= list.length) return end(true);
    list = steps(o.kind()); at = Math.max(n, 0); var t;
    if (list[at].tool) o.open(list[at].tool);
    pen(!!list[at].draw);
    write(); t = target(); if (t) sight(t);
    place(); if (!quiet) card.next.focus({ preventScroll: true });
  }
  /** In the step that speaks of drawing the paper lies ready, so that the first stroke draws. The tour takes away only what it has laid there itself. */
  function pen(on) { if (on && !o.drawing()) { mine = true; o.draw(true); } else if (!on && mine) { mine = false; o.draw(false); } }
  function end(done) {
    if (at < 0) return; pen(false); var held = card.contains(document.activeElement) || document.activeElement === document.body, p = document.getElementById('play');
    at = -1; clearInterval(timer); removeEventListener('resize', place); document.removeEventListener('keydown', escape, true); card.remove(); ring.remove(); card = ring = null;
    if (done) o.open('name');
    if (held) (back && back !== document.body && back.isConnected && seen(back) ? back : p).focus({ preventScroll: true });      // whoever writes a wish meanwhile keeps the pen
  }
  /** self: it comes by itself. Then it takes the focus from nobody who writes, and no button has it: the first key that somebody presses is meant for the game. */
  function begin(self) {
    if (at >= 0) return; back = document.activeElement; var writes = back && /^(INPUT|TEXTAREA)$/.test(back.tagName); list = steps(o.kind()); build(); addEventListener('resize', place); document.addEventListener('keydown', escape, true);
    timer = setInterval(place, 250);                                            // somebody uses the control, the panel grows: the ring goes along
    go(0, self === true); if (self === true && !writes) card.focus({ preventScroll: true });
  }
  /** host: {kind(), open(tool), drawing(), draw(on), was(): has it come by itself already?, came()}. */
  Remi.tour = { steps: steps, start: function (host) { o = host; }, begin: function () { o.came(); begin(); }, end: end, on: function () { return at >= 0; }, first: function () { if (o && !o.was()) { o.came(); begin(true); } } };
})(typeof globalThis !== 'undefined' ? globalThis : this);
