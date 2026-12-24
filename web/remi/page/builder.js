/* The panel "Build": who builds the game further, and what. The four are Ghost Code's agents (ghost.js); this draws them and hands the order over.
   o: now() the game, wishes(list) what is asked for (without a list: tells it), settled() ready when the way is found, say(words, how), copy(text) true when it lies in the clipboard, show(text) to take it by hand */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, chosen = '', IDEAS = ['A boss at the end', 'A second room behind the light', 'A story with somebody to talk to', 'A new move for the hero'], SHOOTS = ['A second gun to find on the way', 'A foe that throws its lid', 'A second boss on another roof', 'A story with somebody to talk to'];
  /** One wish on each line. More than twenty stand together on the last one: none is dropped in silence. */
  var lines = function (text) { var l = text.split('\n').map(function (l) { return l.trim(); }).filter(Boolean); return l.length > 20 ? l.slice(0, 19).concat(l.slice(19).join('; ')) : l; };

  function panel(into, el, button, group, o) {
    var ghost = Remi.ghost, ids = ghost.offered(), inside = ghost.inside(), busy = false;
    if (!ids.length) { into.append(el('p', { class: 'hint', text: 'Building further is not possible right now. Your game is safe, and Keep saves it as a file.' })); return function () {}; }
    var words = el('textarea', { class: 'box asks', id: 'asks', rows: 4, maxlength: 4000, placeholder: 'One wish on each line. For example: ' + (o.now().gun ? 'a foe that hides behind chimneys' : 'a boss who throws bells') });
    var best = function () { return ids.indexOf(ghost.fits(words.value)) >= 0 ? ghost.fits(words.value) : ids[0]; }, who = function () { return ids.indexOf(chosen) >= 0 ? chosen : best(); };
    var go = button('primary wide', 'agent', '', hand), label = go.querySelector('span'), cards, fresh;
    var show = function () {
      label.textContent = (inside ? 'Build with ' : 'Copy the order for ') + ghost.AGENTS[who()].name;
      cards.querySelectorAll('.fits').forEach(function (f) { f.hidden = f.dataset.agent !== best(); });
    };
    words.value = o.wishes().join('\n');
    cards = group('Who builds it', 'stack builders', ids.map(function (id) {
      var a = ghost.AGENTS[id];
      return { id: id, node: el('button', { class: 'pick row', 'data-agent': id, html: Remi.icon(id) }, [el('span', {}, [el('b', { text: a.name }), el('small', { text: a.good })]), el('em', { class: 'fits', 'data-agent': id, hidden: '', text: 'fits best' })]) };
    }), who, function (id) { chosen = id; fresh(); });
    fresh = function () { if (document.activeElement !== words) words.value = o.wishes().join('\n'); show(); cards.querySelectorAll('[role=radio]').forEach(function (n) { var on = n.dataset.agent === who(); n.setAttribute('aria-checked', on); n.tabIndex = on ? 0 : -1; }); };
    words.addEventListener('input', function () { o.wishes(lines(words.value)); fresh(); });

    function hand() {
      if (busy) return;
      var agent = who(), name = ghost.AGENTS[agent].name, over = function () { busy = false; go.disabled = false; };
      busy = true; go.disabled = true;
      o.settled().then(function (game) {
        var text = ghost.order(game || o.now(), o.wishes(), agent);
        return (inside ? ghost.build(agent, text) : Promise.resolve('no')).then(function (did) {
          if (did === 'ok') return o.say('Here you go. ' + name + ' has my order in the box. Read it, then tap Send.', { pose: 'cheer', must: true });
          if (did === 'sign_in') return o.say('Sign in first, then tap it once more. Your game waits here.', { must: true });
          return o.copy(text).then(function (ok) {
            if (!ok) { o.show(text); return o.say('I may not copy here. The order stands ready, take it by hand.', { must: true }); }
            o.say('Copied. In Ghost Code pick ' + name + ', then paste it.', { pose: 'cheer', must: true, acts: [['Open Ghost Code', function () { root.open(ghost.CODE, '_blank', 'noopener'); }, true]] });
          });
        });
      }).then(over, function (e) { over(); console.warn(e); o.say('Oops, that did not work. Your game is safe. Try once more.', { pose: 'oops', must: true }); });
    }

    into.append(el('label', { for: 'asks', class: 'asksLabel', text: 'What shall be built?' }), words,
      el('div', { class: 'chips' }, (o.now().gun ? SHOOTS : IDEAS).map(function (t) { return el('button', { type: 'button', class: 'chip', text: t, onclick: function () { var l = lines(words.value); if (l.indexOf(t) < 0) l.push(t); words.value = l.join('\n'); o.wishes(l); fresh(); } }); })),
      el('h3', { text: 'Who builds it' }), cards, go,
      el('p', { class: 'hint', text: inside ? 'It opens Ghost Code with the order in the box. You read it, pick a repository, see the price and tap Send. Nothing is paid before that.' : 'They work in Ghost Code, on ghostchat.tech. There you see the price before anything is paid.' }));
    fresh();
    return fresh;
  }

  Remi.builder = { panel: panel, lines: lines, forget: function () { chosen = ''; } };
  if (typeof module !== 'undefined' && module.exports) module.exports = Remi.builder;
})(typeof globalThis !== 'undefined' ? globalThis : this);
