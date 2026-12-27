/* Remi himself: he looks where something happens, changes his pose, and says one short line at a time.
     Remi.frog.say('Saved.', {pose: 'cheer', acts: [['Open it', fn]], must: true})     must: also when his bubble is switched off (he needs an answer)
     also in how: line: what has changed, in a few words, and undo: the function that takes it back. Both go away with the next change: Remi.frog.settle()
     Remi.frog.look(element) or look(x, y)      Remi.frog.pose('oops', 1200)      Remi.frog.hop() */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, box, svg, bubble, words, acts, back = 0, busy = 0, seen = null;
  var calm = function () { return document.documentElement.classList.contains('calm') || matchMedia('(prefers-reduced-motion: reduce)').matches; };

  function pose(name, ms) {
    clearTimeout(back);
    svg.setAttribute('data-pose', name);
    if (ms) back = setTimeout(function () { svg.setAttribute('data-pose', 'idle'); }, ms);
  }
  function hop() {
    if (calm()) return;
    box.classList.remove('hop'); void box.offsetWidth; box.classList.add('hop');
  }
  /** His pupils go to a place of the page. The head stays, so nothing jumps. */
  function look(x, y) {
    if (x && x.getBoundingClientRect) { var r = x.getBoundingClientRect(); y = r.top + r.height / 2; x = r.left + r.width / 2; }
    var me = box.getBoundingClientRect(), dx = x - (me.left + me.width / 2), dy = y - (me.top + me.height * 0.35), far = Math.hypot(dx, dy) || 1, k = Math.min(far / 160, 1) * 17;
    seen = 'translate(' + (dx / far * k).toFixed(1) + 'px,' + (dy / far * k * 0.8).toFixed(1) + 'px)';
    svg.querySelectorAll('.remi-pupil').forEach(function (p) { p.style.transform = seen; });
  }
  function say(text, how) {
    how = how || {};
    words.textContent = text;
    if (how.all) acts.dataset.all = ''; else delete acts.dataset.all;       // a question: no answer to it is left out
    acts.textContent = ''; Array.from(words.parentNode.querySelectorAll('.shown')).forEach(function (n) { n.remove(); });
    if (how.show) { how.show.classList.add('shown'); words.parentNode.insertBefore(how.show, acts); }
    (how.acts || []).concat(how.undo ? [['Undo', how.undo]] : []).forEach(function (a) {
      var b = document.createElement('button');
      b.type = 'button'; b.className = a[2] ? 'primary' : 'quiet'; b.textContent = a[0];
      b.addEventListener('click', function () { a[1](b); });
      if (a[0] === 'Undo') b.dataset.undo = ''; if (a[3]) b.dataset.paid = '';
      acts.appendChild(b);
    });
    if (how.line) { var line = document.createElement('span'); line.className = 'receipt'; line.textContent = how.line; acts.insertBefore(line, how.undo ? acts.lastChild : acts.firstChild); }
    bubble.classList.toggle('must', !!(how.must || (how.acts && how.acts.length)));
    bubble.classList.remove('whole'); refit();
    if (!calm()) { bubble.classList.remove('new'); void bubble.offsetWidth; bubble.classList.add('new'); }
    if (how.pose) pose(how.pose, how.pose === 'think' ? 2600 : 1700);
    busy = Date.now() + (how.acts && how.acts.length ? 20000 : 3500);
  }
  /** On a phone they stand in one row. What finds no place there is left out, the least needed first: the small numbers, then the later suggestions. The button that leads to somebody else (a price, or a builder), Undo and the first of what is free stay always. */
  function fit() {
    acts.classList.remove('two');
    if (getComputedStyle(acts).flexWrap !== 'nowrap') return;
    var l = Array.from(acts.querySelectorAll('button:not([data-undo]):not([data-paid])')).slice(1).concat(Array.from(acts.querySelectorAll('.receipt'))), full = function () { return acts.scrollWidth > acts.clientWidth + 1; };
    while (!('all' in acts.dataset) && l.length && full()) l.pop().hidden = true;
    acts.classList.toggle('two', full());                                   // still too much: two rows. What is free never gives way to what costs something
  }
  function refit() {
    Array.from(acts.children).forEach(function (e) { e.hidden = false; });
    fit(); cut();
  }
  /** Are his words longer than there is room? */
  function cut() {
    bubble.classList.remove('cut');
    bubble.classList.toggle('cut', !bubble.classList.contains('whole') && words.scrollHeight > words.clientHeight + 1 && getComputedStyle(words).webkitLineClamp !== 'none');
  }
  /** Something else has changed since: what stands below his words is no longer the last thing that Undo takes back. */
  function settle() { acts.querySelectorAll('.receipt, [data-undo]').forEach(function (e) { e.remove(); }); }
  /** Somebody plays now: Undo and Play stand somewhere else, and a tap beside the thumbs shall not take the game away. */
  function clear() { acts.textContent = ''; bubble.classList.remove('must', 'whole'); fit(); }
  /** Something he remarks while one plays: only when he has nothing more important to say. */
  function remark(text, how) { if (Date.now() > busy) say(text, how); }

  Remi.frog = {
    begin: function () {
      box = document.getElementById('mascot'); svg = box.querySelector('svg.remi'); bubble = document.getElementById('bubble'); words = document.getElementById('says'); acts = document.getElementById('bubbleActs');
      svg.removeAttribute('width'); svg.removeAttribute('height'); svg.setAttribute('data-pose', 'wave');
      var last = 0;
      addEventListener('pointermove', function (e) { if (Date.now() - last > 60) { last = Date.now(); look(e.clientX, e.clientY); } }, { passive: true });
      addEventListener('focusin', function (e) { if (e.target.id !== 'canvas') look(e.target); });
      var lines = ['Tap something beside the game and I change it.', 'You can also write to me, down there.', 'Every game starts small. Mine too.', 'Draw a room. I tell you if nobody can get through.'], n = 0;
      words.addEventListener('click', function () { if (bubble.classList.contains('cut')) { bubble.classList.remove('cut'); bubble.classList.add('whole'); } });      // on a phone his words are cut after a few lines: a tap shows them all
      if (typeof ResizeObserver !== 'undefined') new ResizeObserver(cut).observe(words); if (document.fonts && document.fonts.ready) document.fonts.ready.then(cut);      // the letters come a little later, and the place for them changes
      box.addEventListener('click', function () { hop(); say(lines[n++ % lines.length], { pose: 'cheer' }); });
    },
    say: say, clear: clear, refit: refit, settle: settle, remark: remark, pose: pose, hop: hop, look: look,
    still: function (on) { if (on) svg.setAttribute('data-still', ''); else svg.removeAttribute('data-still'); }
  };
})(globalThis);
