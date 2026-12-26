/* The tool "Build": one box for what shall be changed or built. What happens to it decides helper.js; this draws the three things that a person can see: the box, the work, and the
   card with before and after. Big wishes go to one of the four of Ghost Code (ghost.js) as an order.
   o: now() the game, was() the game without the change that lies on the card, way() what is known about the way to the light, wishes(list) what stands in the box (without a list: tells
   it), settled() ready when the way is found, say(words, how), copy(text) true when it lies in the clipboard, show(text) to take it by hand */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, chosen = '', busy = false, read = '', IDEAS = ['A boss at the end', 'A second room behind the light', 'A story with somebody to talk to', 'A new move for the hero'], SHOOTS = ['A second gun to find on the way', 'A foe that throws its lid', 'A second boss on another roof', 'A story with somebody to talk to'], KEEPS = ['A lord who guards the light', 'A third skill and a way that needs it', 'More rooms behind the towers', 'Somebody to talk to on the seat'], BOUTS = ['A second rival who fights another way', 'A lesson that teaches one blow after the other', 'Two players on one keyboard', 'A ladder of five rivals'], ROADS = ['More boxes and no holes', 'A red knight at night', 'A second road to choose', 'Somebody who runs after him'];      // read: the price that stood here last
  var SMALL = { 'duel': ['An easier rival', 'Longer rounds and more health', 'A second rival who fights another way', 'Two players on one keyboard'], 'side-action': ['A tower in the middle', 'A bridge with coins on it', 'Fewer foes and more coins', 'A boss at the end'], 'endless-run': ['More boxes and no holes', 'Easy for my little brother', 'A red knight at night', 'A second road to choose'], 'castle': ['Easier for my little brother', 'More coins in the high places', 'A third foe on the way', 'A lord who guards the light'], 'run-shoot': ['Close some of the gaps', 'Slower sparks and more flyers', 'A weaker boss', 'A second gun to find on the way'] };
  /** One wish on each line. More than twenty stand together on the last one: none is dropped in silence. */
  var lines = function (text) { var l = text.split('\n').map(function (l) { return l.trim(); }).filter(Boolean); return l.length > 20 ? l.slice(0, 19).concat(l.slice(19).join('; ')) : l; };
  /** What the price means for one wish, so that nobody has to work it out: helper.js, rule 3. */
  function priced(offer) {
    var p = offer.price.charAt(0).toUpperCase() + offer.price.slice(1).replace(/\.$/, '');
    return p + '.' + (offer.tries < 2 ? ' One try for each wish.' : ' Most wishes need one, towers and bridges need two, and never more than ' + ['', '', 'two', 'three'][offer.tries] + '.');
  }

  /** Until then another price stands here than a moment ago, and a tap is taken for the old one. Whoever goes on tapping winds that second up again. It outlives the panel, which may be drawn anew meanwhile. */
  var dear = 0;
  function panel(into, el, button, group, o) {
    var H = Remi.helper, ghost = Remi.ghost, view = el('div', { class: 'helps' }), live = el('p', { class: 'sr', role: 'status' }), drawn = -1, at = 0, fresh = function () {}, inside = ghost.inside(), ids = ghost.offered(), name = function (id) { return ghost.AGENTS[id].name; };
    into.append(view, live);
    /** A button that has only just come takes no tap: it was meant for what stood there before. So is one whose price has only just changed. */
    var late = function (f) { return function () { var now = performance.now(); if (now < dear) { dear = now + 1000; return; } if (now - at > 350) f(); }; };
    var p = function (cls, text) { return el('p', { class: cls, text: text }); };
    var best = function (of, text) { var a = ghost.fits(text); return of.indexOf(a) >= 0 ? a : of[0]; }, who = function () { return ids.indexOf(chosen) >= 0 ? chosen : best(ids, o.wishes().join('\n')); }, order = function () { return (inside ? 'Build with ' : 'Copy the order for ') + name(who()); };

    function draw() {
      var s = H.state(), had = view.contains(document.activeElement), first = drawn < 0, to;
      if (s.n !== drawn) {
        drawn = s.n; view.textContent = ''; view.dataset.at = s.at; to = (ghost.changes() || {}).price || ''; at = first && (!read || read === to) ? -1000 : performance.now(); if (read && read !== to) dear = performance.now() + 1000; read = to; fresh = (s.at === 'work' ? work : s.at === 'card' ? card : box)(s);
        if (!first) { into.parentNode.scrollTop = 0; to = had && (view.querySelector('[data-first]') || into.parentNode); if (to) to.focus({ preventScroll: true }); }
      }
      fresh();
    }

    // --- the box ----------------------------------------------------------------------------------------------------------------------------------
    function box(s) {
      var offer = ghost.changes(), known = { text: null }, plan = function () { var t = words.value; if (known.text !== t || known.game !== o.now()) known = { text: t, game: o.now(), way: H.sort(t, o.now()) }; return known.way; };
      var said = s.note ? note(s.note) : null; if (said) view.append(said);
      if (!ids.length && !offer) { view.append(p('hint', 'Building further is not possible right now. Your game is safe, and Keep saves it as a file.')); return function () {}; }
      var gun = o.now().gun, small = SMALL[Remi.choices.kind(o.now())], cards = null, words = el('textarea', { class: 'box asks', id: 'asks', rows: offer ? 3 : 4, maxlength: 4000, 'aria-describedby': 'askHint', placeholder: offer ? 'For example: make it evening and build a tower in the middle' : 'One wish on each line. For example: ' + (gun ? 'a foe that hides behind chimneys' : o.now().halls ? 'a lord who guards the light' : 'a boss who throws bells') });
      var hint = el('p', { class: 'hint price', id: 'askHint' }), change = button('primary wide', 'build', 'Change it here', late(function () { H.go(words.value, offer ? best(offer.agents, words.value) : ''); })), go = button('primary wide', 'agent', '', late(function () { hand(go); })), label = go.querySelector('span');
      /* It came back as too big already: now the big button is the one that costs nothing, and to pay once more is a choice of its own. */
      var over = button('primary wide', 'agent', '', late(function () { hand(over); })), again = button('quiet wide', 'build', '', late(function () { H.once(words.value, best(ghost.changes().agents, words.value)); }));
      /** Without Ghost Chat's helper: can Remi do all of it by himself? Whoever has picked a builder wants the builder. */
      var alone = function () { var w = plan(); return !chosen && (w.way === 'free' && !w.big.length || w.way === 'part'); };
      words.value = o.wishes().join('\n'); change.id = 'changeIt'; go.id = 'handIt';
      words.addEventListener('input', function () { o.wishes(lines(words.value)); show(); });
      words.addEventListener('keydown', function (e) { if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) { e.preventDefault(); var b = !change.hidden ? change : !over.hidden ? over : again.hidden ? go : view.querySelector('[data-builds]'); if (b) b.click(); } });      // the one that pays once more is never the one for the keys
      if (ids.length) cards = group('Who builds it', 'stack builders', ids.map(function (id) {
        var a = ghost.AGENTS[id];
        return { id: id, node: el('button', { class: 'pick row', 'data-agent': id, html: Remi.icon(id) }, [el('span', {}, [el('b', { text: a.name }), el('small', { text: a.good })]), el('em', { class: 'fits', 'data-agent': id, hidden: '', text: 'fits best' })]) };
      }), who, function (id) { chosen = id; show(); });
      var paid = inside ? 'It opens Ghost Code with the order in the box. You read it, pick a repository, see the price and tap Send. Nothing is paid before that.' : 'They work in Ghost Code, on ghostchat.tech. There you see the price before anything is paid.';
      /** What this one costs, before the tap. */
      function cost(w) {
        if (!offer) return w.way === 'part' ? 'What I understand of it I do myself, right here, for free.' : 'This one I can do myself, right here. It costs nothing.';
        if (w.way === 'free') return w.big.length ? 'Part of it I do myself, for free. The rest is a bigger thing for Ghost Code.' : 'This one I can do myself. It costs nothing.';
        if (w.way === 'part') return 'What I understand of it I do myself, for free. If something is missing then, you can ask for the rest.';
        return w.way === 'answer' ? w.act ? 'That I do myself. It costs nothing.' : 'That I can answer myself. It costs nothing.' : w.told ? 'That one is too big for here.' + (ids.length ? ' Ghost Code can build it. To look costs nothing.' : ' Try it in smaller steps.') : w.way === 'big' ? 'That is a bigger thing: Ghost Code builds it. To look costs nothing.' : priced(offer);
      }
      function show() {
        var mine = !!offer || alone();
        if (document.activeElement !== words) words.value = o.wishes().join('\n');
        var told = !!offer && !!plan().told, noted = said && said.querySelector('[data-builds]'); if (noted) noted.className = (told ? 'primary' : 'quiet') + ' wide';      // it stands above already, and higher up
        label.textContent = ids.length ? order() : ''; hint.hidden = !mine; change.hidden = !mine || told; hint.textContent = mine ? cost(plan()) : paid;
        over.hidden = !told || !ids.length || !!noted; again.hidden = !told; if (told) { over.querySelector('span').textContent = order(); again.querySelector('span').textContent = 'Ask ' + name(best(offer.agents, words.value)) + ' here once more, ' + offer.price; }
        if (said) said.querySelectorAll('[data-again]').forEach(function (b) { b.hidden = s.note.box !== o.wishes().join('\n'); });      // another wish has a button of its own
        if (cards) { cards.querySelectorAll('.fits').forEach(function (f) { f.hidden = f.dataset.agent !== best(ids, words.value); }); cards.querySelectorAll('[role=radio]').forEach(function (n) { var on = n.dataset.agent === who(); n.setAttribute('aria-checked', on); n.tabIndex = on ? 0 : -1; }); }
      }
      var chips = el('div', { class: 'chips' }, (offer ? small : gun ? SHOOTS : o.now().halls ? KEEPS : o.now().bout ? BOUTS : o.now().road ? ROADS : IDEAS).map(function (t) { return el('button', { type: 'button', class: 'chip', text: t, onclick: function () { var l = lines(words.value); if (l.indexOf(t) < 0) l.push(t); words.value = l.join('\n'); o.wishes(l); show(); } }); }));
      view.append(el('label', { for: 'asks', class: 'asksLabel', text: 'What shall be changed or built?' }), words, hint, change, over, again, chips);      // the price above the button: whoever comes to the button has seen it
      if (!offer) view.append(el('h3', { text: 'Who builds it' }), cards, go, p('hint', paid));
      else if (cards) view.append(el('details', { class: 'fine bigger' }, [el('summary', { text: 'Something bigger, with Ghost Code' }), cards, go, p('hint', paid)]));
      return show;
    }

    /** What came of the last wish, and the way on. The wish itself is still in the box below. */
    function note(n) {
      var offer = ghost.changes(), ACT = {
        build: ids.length && [function (b) { hand(b); }, order(), 'agent'], take: [H.take, 'Look at that one', 'play'],
        force: offer && [H.force, 'Ask ' + name(H.doer(n.agent)) + ', ' + offer.price, 'build'] };
      var acts = n.acts.filter(function (a) { return ACT[a]; }).map(function (id) { var a = ACT[id], b = button('quiet wide', a[2], a[1], late(function () { a[0](b); })); if (id === 'force') b.dataset.again = ''; if (id === 'build') b.dataset.builds = ''; return b; });
      return el('div', { class: 'note', 'data-kind': n.kind, tabindex: '-1', 'data-first': '' }, [p('', n.text)].concat(acts));
    }

    /** Hands the order over: into Ghost Code's box, or into the clipboard. */
    function hand(b) {
      if (busy) return;
      var agent = who(), over = function () { busy = false; b.disabled = false; };
      busy = true; b.disabled = true;
      o.settled().then(function (game) {
        var text = ghost.order(game || o.now(), o.wishes(), agent);
        return (inside ? ghost.build(agent, text) : Promise.resolve('no')).then(function (did) {
          if (did === 'ok') return o.say('Here you go. ' + name(agent) + ' has my order in the box. Read it, then tap Send.', { pose: 'cheer', must: true });
          if (did === 'sign_in') return o.say('Sign in first, then tap it once more. Your game waits here.', { must: true });
          return o.copy(text).then(function (ok) {
            if (!ok) { o.show(text); return o.say('I may not copy here. The order stands ready, take it by hand.', { must: true }); }
            o.say('Copied. In Ghost Code pick ' + name(agent) + ', then paste it.', { pose: 'cheer', must: true, acts: [['Open Ghost Code', function () { root.open(ghost.CODE, '_blank', 'noopener'); }, true]] });
          });
        });
      }).then(over, function (e) { over(); console.warn(e); o.say('Oops, that did not work. Your game is safe. Try once more.', { pose: 'oops', must: true }); });
    }

    // --- the work ---------------------------------------------------------------------------------------------------------------------------------
    function work(s) {
      var w = s.work, STEPS = [['read', 'Looks at your game'], ['change', 'Changes it'], ['look', 'Looks at what came out'], ['mend', 'Mends it']], WHILE = { read: 'A picture and the facts go along with your wish.', change: 'He writes down what shall be different.', look: 'It is built behind the scenes first, and a test player runs through it.', mend: 'Something was not right yet. That is one more try.' };
      var YES = 'Ghost Chat asks you first. Say yes over there, then it goes on. Until then I wait, and nothing is paid.', list = el('ol', { class: 'doing' }, STEPS.map(function (t) { return el('li', { 'data-step': t[0] }, [el('i', { 'aria-hidden': 'true', html: Remi.icon('check') }), el('span', { text: t[1] }), el('small', {})]); })), said = p('soFar', '');
      view.append(el('h3', { text: name(w.agent) + ' is at work', tabindex: '-1', 'data-first': '' }), p('asked', w.wish), list, said, el('div', { class: 'stopIt' }, [button('quiet wide', 'stop', 'Stop', late(H.stop))]), p('hint', 'Your game stays as it is until all of it is ready. Go on playing or changing things. The price stays too: ' + w.price.replace(/\.$/, '') + '.'));
      return function () {
        list.querySelectorAll('li').forEach(function (li) {
          var id = li.dataset.step, now = id === w.step; li.className = now ? 'now' : w.been[id] ? 'done' : ''; if (now) li.setAttribute('aria-current', 'step'); else li.removeAttribute('aria-current');
          li.querySelector('small').textContent = now && w.nth > 1 && w.asks ? 'try ' + w.nth : id === 'mend' && !w.been.mend ? 'only if something is wrong' : '';
        });
        said.textContent = w.yes ? YES : w.waits ? 'You are playing. I wait until you are done.' : w.said || (w.slow ? 'This one takes a while. Play meanwhile, or stop it.' : w.asks && w.step === 'look' ? 'He looks at the picture of it himself. That is one more try.' : WHILE[w.step]);
        var tell = STEPS.filter(function (t) { return t[0] === w.step; })[0]; tell = w.yes ? YES : tell ? name(w.agent) + ': ' + tell[1] : ''; if (live.textContent !== tell) live.textContent = tell;
      };
    }

    // --- before and after -------------------------------------------------------------------------------------------------------------------------
    /** Where the two pictures differ, from the left, in percent: left of that lies this share of all that is different. What differs everywhere alike (another time of day) has no place: only what sticks out counts. */
    function middle(a, b, half, share) {
      var c = document.createElement('canvas'), g = c.getContext('2d', { willReadFrequently: true }), W = c.width = 96, H = c.height = 27, by = [], sum = 0, x, n, usual;
      var two = [a, b].map(function (i) { var w = i.naturalWidth, part = half === 'all' ? w : w / 2; g.drawImage(i, half === 'right' ? part : 0, 0, part, i.naturalHeight, 0, 0, W, H); return g.getImageData(0, 0, W, H).data; });
      for (n = 0; n < two[0].length; n++) { x = (n >> 2) % W; by[x] = (by[x] || 0) + Math.abs(two[0][n] - two[1][n]); }
      usual = by.slice().sort(function (p, q) { return p - q; })[W >> 1]; by = by.map(function (v) { return Math.max(0, v - usual * 1.2); }); sum = by.reduce(function (p, q) { return p + q; }, 0);
      for (x = 0, n = 0; sum > 120 && x < W && n + by[x] < sum * share; x++) n += by[x];
      return sum > 120 ? Math.round(Math.max(18, Math.min(74, (x + 0.5) / W * 100))) : 50;
    }
    /** One picture over the other, and a slider between them: left of the line it is before, right of it after. The line comes to rest in what changed, so that both can be seen: a hero is half the old and half
        the new one, of something built more than half stands there. */
    function compare(pic, half, told) {
      var img = function (url, alt, cls) { return el('span', { class: 'shot ' + cls }, [el('img', { src: url, alt: alt, 'data-half': half, draggable: 'false' })]); }, tag = function (t) { return el('b', { 'aria-hidden': 'true', text: t }); }, slide, c, put;
      if (!pic.before) return el('div', { class: 'compare' }, [img(pic.after, 'After: ' + told, ''), tag('After')]);
      slide = el('input', { type: 'range', min: 0, max: 100, value: 50, 'aria-label': 'Slide between before and after' });
      c = el('div', { class: 'compare' }, [img(pic.after, 'After: ' + told, 'after'), img(pic.before, 'Before', 'before'), tag('Before'), tag('After'), el('i', { 'aria-hidden': 'true', text: 'Slide' }), slide]);
      put = function (v) { c.style.setProperty('--cut', v + '%'); slide.setAttribute('aria-valuetext', v > 97 ? 'only before' : v < 3 ? 'only after' : v + ' percent before'); }; put(50);
      slide.addEventListener('input', function () { c.classList.add('held'); put(+slide.value); });
      Promise.all(Array.from(c.querySelectorAll('img')).map(function (i) { return i.decode().then(function () { return i; }); })).then(function (l) { if (c.classList.contains('held')) return; slide.value = pic.all ? 50 : middle(l[0], l[1], half, half === 'right' && pic.built ? 0.3 : 0.5); put(+slide.value); }).catch(function () {});      // no matter: it rests in the middle
      return c;
    }
    function card(s) {
      var c = s.card, told = function () { return Remi.exact.lines(o.was(), o.now()); }, shown, had = null, list = el('ul', { class: 'changes' }), warn = p('warn', 'Careful: like this I find no way to the light.'), rest = [];
      var parts = Remi.eyes.parts(o.was(), o.now()), heard = parts.indexOf('sound') >= 0 || parts.indexOf('noises') >= 0, felt = parts.indexOf('feel') >= 0 || parts.indexOf('gun') >= 0 || parts.indexOf('halls') >= 0 || parts.indexOf('bout') >= 0;
      if (c.picture) shown = el('div', { class: 'shots' }); else shown = p('hint', heard ? 'You can hear this one. Press Play and listen.' : felt ? 'You can feel this one. Press Play and try it.' : parts.indexOf('name') >= 0 ? 'That is its name now.' : 'Your game has it already.');
      if (c.big.length && ids.length) rest = [el('div', { class: 'note' }, [p('', 'Too big for here: ' + c.big.join(', ') + '. Ghost Code can build it.'), button('quiet wide', 'agent', inside ? 'Keep, and build the rest' : 'Keep, and copy the order for the rest', late(function () { H.keep(true); var b = document.createElement('button'); hand(b); }))])];
      var short = el('p', { class: 'brief', 'aria-hidden': 'true' });      // on a phone the list lies below the edge: the same in one line, right under the picture
      view.append(el('h3', { class: c.cost ? 'cost' : '', text: c.free ? 'Done, and it cost nothing' : c.cost ? (/ for /.test(c.cost) ? 'Here it is. ' : 'Here it is, for ') + c.cost : 'Here it is', tabindex: '-1', 'data-first': '' }), shown, short,
        el('div', { class: 'choose' }, [button('primary', 'check', 'Keep', late(function () { H.keep(false); })), button('quiet', 'undo', 'Undo', late(H.undo))]), warn);
      if (c.clash) view.append(p('warn', 'What you did meanwhile and my change do not go together yet: ' + c.clash.charAt(0).toLowerCase() + c.clash.slice(1)));
      if (c.words) view.append(p('spoken', c.words));
      view.append(list);
      if (c.both.length) view.append(p('hint', 'You changed ' + c.both.join(' and ') + ' meanwhile. There your own choice stays.'));
      if (c.odd.length) view.append(el('details', { class: 'fine' }, [el('summary', { text: 'Not all of it did fit' })].concat(Remi.hands.plain(c.odd).slice(0, 6).map(function (t) { return p('hint', t); }))));
      rest.concat(button('quiet wide', 'plus', 'Change something more', late(function () { H.keep(true); var a = document.getElementById('asks'); if (a) a.focus({ preventScroll: true }); }))).forEach(function (e) { view.append(e); });
      if (c.free && ghost.changes()) view.append(p('hint', 'Not what you meant?'), button('quiet wide', 'build', 'Ask ' + name(H.doer(c.agent)) + ', ' + ghost.changes().price, late(H.force)));
      return function () {
        var way = o.way(), l = told(), pic = c.picture;
        short.textContent = (c.cost || (c.free ? 'For free' : '')) + (l.length ? (c.cost || c.free ? ': ' : '') + l.join(', ') : '');
        warn.hidden = !(way.done && !way.way && way.start !== 'run'); if (list.dataset.is !== l.join('|')) { list.dataset.is = l.join('|'); list.textContent = ''; l.slice(0, 8).concat(l.length > 8 ? ['and ' + (l.length - 8) + ' more'] : []).forEach(function (t) { list.append(el('li', { text: t })); }); }
        if (!pic || pic === had) return;
        had = pic; shown.textContent = '';
        if (pic.waits) for (var i = 0; i < pic.waits; i++) shown.append(el('div', { class: 'compare empty' }, [el('span', { text: 'One moment, I take a picture.' })]));
        else if (pic.none) shown.append(el('div', { class: 'compare empty' }, [el('span', { text: 'No picture this time. The game itself shows it.' })]));
        else pic.halves.forEach(function (h) { shown.append(compare(pic, h, l.join(', '))); });
      };
    }

    draw(); return draw;
  }

  Remi.builder = { panel: panel, lines: lines, priced: priced, forget: function () { chosen = ''; } };
  if (typeof module !== 'undefined' && module.exports) module.exports = Remi.builder;
})(typeof globalThis !== 'undefined' ? globalThis : this);
