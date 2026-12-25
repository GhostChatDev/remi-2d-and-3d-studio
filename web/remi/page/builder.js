/* The tool "Build": one box for what shall be changed or built. What happens to it decides helper.js; this draws the three things that a person can see: the box, the work, and the
   card with before and after. Big wishes go to one of the four of Ghost Code (ghost.js) as an order.
   o: now() the game, was() the game without the change that lies on the card, way() what is known about the way to the light, wishes(list) what stands in the box (without a list: tells
   it), settled() ready when the way is found, say(words, how), copy(text) true when it lies in the clipboard, show(text) to take it by hand */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, chosen = '', busy = false, IDEAS = ['A boss at the end', 'A second room behind the light', 'A story with somebody to talk to', 'A new move for the hero'], SHOOTS = ['A second gun to find on the way', 'A foe that throws its lid', 'A second boss on another roof', 'A story with somebody to talk to'];
  var SMALL = { 'side-action': ['A tower in the middle', 'A bridge with coins on it', 'Fewer foes and more coins', 'A boss at the end'], 'endless-run': ['More boxes and no holes', 'Easy for my little brother', 'A red knight at night', 'A second road to choose'], 'run-shoot': ['Close some of the gaps', 'Slower sparks and more flyers', 'A weaker boss', 'A second gun to find on the way'] };
  /** One wish on each line. More than twenty stand together on the last one: none is dropped in silence. */
  var lines = function (text) { var l = text.split('\n').map(function (l) { return l.trim(); }).filter(Boolean); return l.length > 20 ? l.slice(0, 19).concat(l.slice(19).join('; ')) : l; };
  /** What the price means for one wish, so that nobody has to work it out: helper.js, rule 3. */
  function priced(offer) {
    var p = offer.price.charAt(0).toUpperCase() + offer.price.slice(1).replace(/\.$/, '');
    return p + '.' + (offer.tries < 2 ? ' One try for each wish.' : ' Most wishes need one, drawn things two, and never more than ' + ['', '', 'two', 'three'][offer.tries] + '.');
  }

  function panel(into, el, button, group, o) {
    var H = Remi.helper, ghost = Remi.ghost, view = el('div', { class: 'helps' }), live = el('p', { class: 'sr', role: 'status' }), drawn = -1, at = 0, fresh = function () {}, inside = ghost.inside(), ids = ghost.offered(), name = function (id) { return ghost.AGENTS[id].name; };
    into.append(view, live);
    /** A button that has only just come takes no tap: it was meant for what stood there before. */
    var late = function (f) { return function () { if (performance.now() - at > 350) f(); }; };
    var p = function (cls, text) { return el('p', { class: cls, text: text }); };
    var best = function (of, text) { var a = ghost.fits(text); return of.indexOf(a) >= 0 ? a : of[0]; }, who = function () { return ids.indexOf(chosen) >= 0 ? chosen : best(ids, o.wishes().join('\n')); }, order = function () { return (inside ? 'Build with ' : 'Copy the order for ') + name(who()); };

    function draw() {
      var s = H.state(), had = view.contains(document.activeElement), first = drawn < 0, to;
      if (s.n !== drawn) {
        drawn = s.n; view.textContent = ''; view.dataset.at = s.at; at = first ? -1000 : performance.now(); fresh = (s.at === 'work' ? work : s.at === 'card' ? card : box)(s);
        if (!first) { into.parentNode.scrollTop = 0; to = had && (view.querySelector('[data-first]') || into.parentNode); if (to) to.focus({ preventScroll: true }); }
      }
      fresh();
    }

    // --- the box ----------------------------------------------------------------------------------------------------------------------------------
    function box(s) {
      var offer = ghost.changes(), known = { text: null }, plan = function () { var t = words.value; if (known.text !== t || known.game !== o.now()) known = { text: t, game: o.now(), way: H.sort(t, o.now()) }; return known.way; };
      if (s.note) view.append(note(s.note));
      if (!ids.length && !offer) { view.append(p('hint', 'Building further is not possible right now. Your game is safe, and Keep saves it as a file.')); return function () {}; }
      var gun = o.now().gun, small = SMALL[Remi.choices.kind(o.now())], cards = null, words = el('textarea', { class: 'box asks', id: 'asks', rows: offer ? 3 : 4, maxlength: 4000, 'aria-describedby': 'askHint', placeholder: offer ? 'For example: make it evening and build a tower in the middle' : 'One wish on each line. For example: ' + (gun ? 'a foe that hides behind chimneys' : 'a boss who throws bells') });
      var hint = el('p', { class: 'hint', id: 'askHint' }), change = button('primary wide', 'build', 'Change it here', function () { H.go(words.value, best(offer.agents, words.value)); }), go = button('primary wide', 'agent', '', function () { if (alone()) H.go(words.value, ''); else hand(go); }), label = go.querySelector('span');
      /** Without Ghost Chat's helper: can Remi do all of it by himself? Whoever has picked a builder wants the builder. */
      var alone = function () { var w = plan(); return !chosen && w.way === 'free' && !w.big.length; };
      words.value = o.wishes().join('\n'); change.id = 'changeIt';
      words.addEventListener('input', function () { o.wishes(lines(words.value)); show(); });
      words.addEventListener('keydown', function (e) { if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) { e.preventDefault(); (offer ? change : go).click(); } });
      if (ids.length) cards = group('Who builds it', 'stack builders', ids.map(function (id) {
        var a = ghost.AGENTS[id];
        return { id: id, node: el('button', { class: 'pick row', 'data-agent': id, html: Remi.icon(id) }, [el('span', {}, [el('b', { text: a.name }), el('small', { text: a.good })]), el('em', { class: 'fits', 'data-agent': id, hidden: '', text: 'fits best' })]) };
      }), who, function (id) { chosen = id; show(); });
      var paid = 'It opens Ghost Code with the order in the box. You read it, pick a repository, see the price and tap Send. Nothing is paid before that.';
      function show() {
        var mine = !offer && alone(), way = offer ? plan() : null;
        if (document.activeElement !== words) words.value = o.wishes().join('\n');
        label.textContent = mine ? 'Change it here' : ids.length ? order() : ''; go.querySelector('svg').outerHTML = Remi.icon(mine ? 'build' : 'agent');
        hint.textContent = offer ? (way.way === 'free' ? 'This one I can do myself. It costs nothing.' : way.way === 'big' ? 'That is a bigger thing: Ghost Code builds it. To look costs nothing.' : priced(offer)) : mine ? 'This one I can do myself, right here. It costs nothing.' : inside ? paid : 'They work in Ghost Code, on ghostchat.tech. There you see the price before anything is paid.';
        if (cards) { cards.querySelectorAll('.fits').forEach(function (f) { f.hidden = f.dataset.agent !== best(ids, words.value); }); cards.querySelectorAll('[role=radio]').forEach(function (n) { var on = n.dataset.agent === who(); n.setAttribute('aria-checked', on); n.tabIndex = on ? 0 : -1; }); }
      }
      var chips = el('div', { class: 'chips' }, (offer ? small : gun ? SHOOTS : IDEAS).map(function (t) { return el('button', { type: 'button', class: 'chip', text: t, onclick: function () { var l = lines(words.value); if (l.indexOf(t) < 0) l.push(t); words.value = l.join('\n'); o.wishes(l); show(); } }); }));
      view.append(el('label', { for: 'asks', class: 'asksLabel', text: 'What shall be changed or built?' }), words);
      if (offer) {
        hint.classList.add('price'); view.append(hint, change, chips);     // the price above the button: whoever comes to the button has seen it
        if (cards) view.append(el('details', { class: 'fine bigger' }, [el('summary', { text: 'Something bigger, with Ghost Code' }), cards, go, p('hint', paid)]));
      } else view.append(chips, el('h3', { text: 'Who builds it' }), cards, go, hint);
      return show;
    }

    /** What came of the last wish, and the way on. The wish itself is still in the box below. */
    function note(n) {
      var offer = ghost.changes(), ACT = {
        build: ids.length && [function (b) { hand(b); }, order(), 'agent'], take: [H.take, 'Look at that one', 'play'],
        force: offer && [H.force, 'Ask ' + name(best(offer.agents, o.wishes().join('\n'))) + ', ' + offer.price, 'build'] };
      var acts = n.acts.map(function (a) { return ACT[a]; }).filter(Boolean).map(function (a) { var b = button('quiet wide', a[2], a[1], late(function () { a[0](b); })); return b; });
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
      var list = el('ol', { class: 'doing' }, STEPS.map(function (t) { return el('li', { 'data-step': t[0] }, [el('i', { 'aria-hidden': 'true', html: Remi.icon('check') }), el('span', { text: t[1] }), el('small', {})]); })), said = p('soFar', '');
      view.append(el('h3', { text: name(w.agent) + ' is at work', tabindex: '-1', 'data-first': '' }), p('asked', w.wish), list, said, el('div', { class: 'stopIt' }, [button('quiet wide', 'stop', 'Stop', late(H.stop))]), p('hint', 'Your game stays as it is until all of it is ready. Go on playing or changing things.'));
      return function () {
        list.querySelectorAll('li').forEach(function (li) {
          var id = li.dataset.step, now = id === w.step; li.className = now ? 'now' : w.been[id] ? 'done' : ''; if (now) li.setAttribute('aria-current', 'step'); else li.removeAttribute('aria-current');
          li.querySelector('small').textContent = now && w.nth > 1 && w.asks ? 'try ' + w.nth : id === 'mend' && !w.been.mend ? 'only if something is wrong' : '';
        });
        said.textContent = w.waits ? 'You are playing. I wait until you are done.' : w.said || (w.slow ? 'This one takes a while. Play meanwhile, or stop it.' : w.asks && w.step === 'look' ? 'He looks at the picture of it himself. That is one more try.' : WHILE[w.step]);
        var tell = STEPS.filter(function (t) { return t[0] === w.step; })[0]; tell = tell ? name(w.agent) + ': ' + tell[1] : ''; if (live.textContent !== tell) live.textContent = tell;
      };
    }

    // --- before and after -------------------------------------------------------------------------------------------------------------------------
    /** One picture over the other, and a slider between them: left of the line it is before, right of it after. What changed lies in the middle of both, so the line begins left of it. */
    function compare(pic, half, told) {
      var img = function (url, alt, cls) { return el('span', { class: 'shot ' + cls }, [el('img', { src: url, alt: alt, 'data-half': half, draggable: 'false' })]); }, slide;
      if (!pic.before) return el('div', { class: 'compare' }, [img(pic.after, 'After: ' + told, '')]);
      slide = el('input', { type: 'range', min: 0, max: 100, value: 26, 'aria-label': 'Slide between before and after', 'aria-valuetext': '26 percent before' });
      var c = el('div', { class: 'compare' }, [img(pic.after, 'After: ' + told, 'after'), img(pic.before, 'Before', 'before'), el('b', { 'aria-hidden': 'true', text: 'Before' }), el('b', { 'aria-hidden': 'true', text: 'After' }), slide]);
      slide.addEventListener('input', function () { var v = +slide.value; c.classList.add('held'); c.style.setProperty('--cut', v + '%'); slide.setAttribute('aria-valuetext', v > 97 ? 'only before' : v < 3 ? 'only after' : v + ' percent before'); });
      return c;
    }
    function card(s) {
      var c = s.card, told = function () { return Remi.exact.lines(o.was(), o.now()); }, shown, had = null, list = el('ul', { class: 'changes' }), warn = p('warn', 'Careful: like this I find no way to the light.'), rest = [];
      var parts = Remi.eyes.parts(o.was(), o.now()), heard = parts.indexOf('sound') >= 0 || parts.indexOf('noises') >= 0, felt = parts.indexOf('feel') >= 0 || parts.indexOf('gun') >= 0;
      if (c.picture) shown = el('div', { class: 'shots' }); else shown = p('hint', heard ? 'One hears this one: press Play and listen.' : felt ? 'One feels this one: press Play and try it.' : 'Your game has it already.');
      if (c.big.length && ids.length) rest = [el('div', { class: 'note' }, [p('', 'Too big for here: ' + c.big.join(', ') + '. Ghost Code can build it.'), button('quiet wide', 'agent', inside ? 'Keep, and build the rest' : 'Keep, and copy the order for the rest', late(function () { H.keep(true); var b = document.createElement('button'); hand(b); }))])];
      view.append(el('h3', { text: c.free ? 'Done, and it cost nothing' : 'Here it is', tabindex: '-1', 'data-first': '' }), shown,
        el('div', { class: 'choose' }, [button('primary', 'check', 'Keep', late(function () { H.keep(false); })), button('quiet', 'undo', 'Undo', late(H.undo))]), warn);
      if (c.words) view.append(p('spoken', c.words));
      view.append(list);
      if (c.both.length) view.append(p('hint', 'You changed ' + c.both.join(' and ') + ' meanwhile. There your own choice stays.'));
      if (c.odd.length) view.append(el('details', { class: 'fine' }, [el('summary', { text: 'Not all of it did fit' })].concat(c.odd.slice(0, 6).map(function (t) { return p('hint', t); }))));
      if (c.cost) view.append(p('hint cost', 'It cost ' + c.cost + '.'));
      rest.concat(button('quiet wide', 'plus', 'Change something more', late(function () { H.keep(true); var a = document.getElementById('asks'); if (a) a.focus({ preventScroll: true }); }))).forEach(function (e) { view.append(e); });
      if (c.free && ghost.changes()) view.append(p('hint', 'Not what you meant?'), button('quiet wide', 'build', 'Ask ' + name(c.agent || ghost.changes().agents[0]) + ', ' + ghost.changes().price, late(H.force)));
      return function () {
        var way = o.way(), l = told(), pic = c.picture;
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
