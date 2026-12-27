/* The game builders of Ghost Code: Ghost Gamer, Ghost Slash, Ghost Architect and Ghost Duo. Remi hands them the game as an order.
   Inside Ghost Chat (its page /remi shows this page in a frame) the order goes into Ghost Code's message box, by message:
     here  -> there   {type: 'remi:ready', drawings: true}             until somebody answers. drawings: this Remi takes them
     there -> here    {type: 'ghostchat:remi', agents: [names]}        who can build there; nobody: Ghost Code is switched off
     here  -> there   {type: 'remi:build', id, agent, order}
     there -> here    {type: 'ghostchat:remi-build', id, ok, error}    error: sign_in or bad_request
   And a small change right here, if Ghost Chat offers it (the whole contract: web/remi/ASK.md):
     there -> here    {type: 'ghostchat:remi', agents, change: {agents: [names], price: 'words', tries: 3}}      without change: all is as before
     here  -> there   {type: 'remi:change', id, of, try, agent, wish, ask, picture}                               only after a tap of the person
     there -> here    {type: 'ghostchat:remi-change-words', id, text}                                             the answer so far, while it is written
     there -> here    {type: 'ghostchat:remi-change-waits', id, on}                                               it asks the person for a yes: our clock stands still until on is false
     there -> here    {type: 'ghostchat:remi-change', id, ok: true, text, cost} or {id, ok: false, error, cost}
     here  -> there   {type: 'remi:stop', id}
   Anywhere else the order is copied, and a link leads to Ghost Code. Nothing is ever sent by itself, and no sign-in ever comes here.
   The other side: lib/remi/bridge.ts in Ghost Chat. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var CODE = 'https://ghostchat.tech/code', HOSTS = [/^https:\/\/(www\.)?ghostchat\.tech$/, /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/], MOST = 20000;

  // good: what one reads on the card. how: what the order says to that agent.
  var AGENTS = {
    gamer: { name: 'Ghost Gamer', good: 'Foes, bosses, moves and new rooms', how: 'You are the game maker here. One new thing at a time, played after each, until it feels good in the hands: every hit, jump and pickup gets an answer one can see and hear.' },
    slash: { name: 'Ghost Slash', good: '3D, effects and a level that shines', how: 'You are the expert for 2D and 3D here. Make one part shine before you begin the next: light, effects, camera, weight. Stay in 2D unless 3D is asked for.' },
    architect: { name: 'Ghost Architect', good: 'Many levels, saving, menus, a story', how: 'You are the planner here. First a short plan of the parts (levels as data, saving, menus, story), then build them one after the other. The game can be played after each.' },
    duo: { name: 'Ghost Duo', good: 'Something is wrong: it finds and mends it', how: 'You are the mender here. First show the fault with a test that fails, then the smallest mend, then the whole check. No new things unless they are asked for.' }
  };
  var RULES = [['duo', /\b(bugs?|broken|fix|mend|crash\w*|(is|goes|went|something|feels|looks) wrong|stuck|glitch\w*|((does|do|is|wo|ca|can|did) ?n[o']?t|not|never) (work|open|start|stop|move)(s|ing)?(?! (shoot|jump|fir)ing)( any ?more)?)\b/], ['slash', /\b(3 ?d|three dimension\w*|shaders?|particles?|effects?|lighting|glow\w*|snow|rain|fog|cinematic)\b/],
    ['architect', /\b(levels|chapters?|saving|save (my |the )?(games?|progress|points?|slots?)|saved games?|menus?|settings|story|quests?|dialogue|talk\w*|shop|inventory|online|high ?scores?|many rooms|world map)\b/]];
  /** Who fits what was asked for. A plain guess by words; the person can always take another. */
  function fits(words) { var t = String(words || '').toLowerCase().replace(/\u2019/g, "'"), hit = RULES.filter(function (r) { return r[1].test(t); })[0]; return hit ? hit[0] : 'gamer'; }

  /** The order for one of them: the usual one, what is special for this agent, and how to do it where our studio is not at hand. */
  function order(now, wishes, agent) {
    var all = Remi.all, known = now.gun || now.halls ? Remi.choices.rules(now.kind).signs : all.signs, signs = Object.keys(known).filter(function (s) { return s !== '.'; }).map(function (s) { return s + ' ' + known[s][1].toLowerCase() + ' (' + known[s][2] + ')'; }).join(', ');
    var part = now.halls ? 'halls' : now.bout ? 'bout' : 'gun', gun = now[part] ? all.games[now.kind][part] : {}, dials = Object.keys(gun).map(function (k) { return k + ' = ' + gun[k][0].toLowerCase() + ', from ' + gun[k][1] + ' to ' + gun[k][2]; }).join('; ');
    var feel = Object.keys(all.feel).map(function (k) { return k + ' from ' + all.feel[k].low + ' to ' + all.feel[k].high; }).join(', ');
    var more = ['For ' + AGENTS[agent].name + ': ' + AGENTS[agent].how, '',
      (now.gun ? 'It is a run and shoot: he shoots in eight directions, a shot pushes him back, the button held gives one big shot. Foes always show first what they do. The big one sleeps until he comes near, fights in three phases, and only then the light burns. Weight, sound and light of the gun matter most: change one number at a time and film it.\n\n' : now.halls ? 'It is a castle to explore: joined rooms of 20 x 12 signs, an opening in a wall is a door. He sees the light early and can not reach it. Wings (j) let him jump twice, claws (k) hold walls; until he touches them he can do neither, so each opens a way that he has seen before. He rests on a seat (s) and wakes there when he falls. For the next rooms read in the studio: 38 sections 1 to 4, 42 A5, 36 section 1. A test has to prove after every change that nobody can be stuck.\n\n' : now.bout ? 'It is a duel, one against one, by the rules of kit/fight in whole numbers: a row of five blows, a guard that repels when it is tapped late, swaying on the spot, a red blow that no guard stops, posture, and a finish when it breaks (game/fight.gd). For the next blows, rivals or lessons read in the studio: 32 sections 1 to 7, 34 sections 1 to 3, 42 A2. After every change the tests have to say that no row of hits takes half a bar and that no single blow is the whole game.\n\n' : '') + 'If the game studio (tools/studio.gd) is neither in this repository nor among its references, leave out steps 1 to 3 and make the game from the text below, in Godot 4.7, with tests:',
      now.bout ? '- stage: one screen wide and a little more, both always in the picture.' : '- room: rows of signs, each ' + all.room.tile + ' pixels wide and high. ' + signs + '. ' + (now.gun || now.halls ? 'Other small' : 'Small') + ' letters are decoration, a dot is air.' + (now.gun ? ' No block in the two lowest rows: a gap.' : ''),
      '- feel: 0 to 100, 50 is the middle. ' + feel + '.' + (dials ? '\n- ' + part + ': 0 to 100, 50 is as tested. ' + dials + '.' : '') + (Object.keys(now.moves).length ? '\n- moves: key poses of a puppet, for the painter of the studio. Without the studio leave them out.' : '') + (Object.keys(now.noises).length ? '\n- noises: sounds made by hand, as dials from 0 to 100 (50 is the middle): kind, high = pitch, long = length, slide = falls or rises, rough = edge.' : ''), '- Names, looks and tunes stay original.', ''].join('\n');
    var whole = function (brief) { var text = Remi.share.order(now, wishes, brief), at = text.lastIndexOf('remi.json:\n'); return text.slice(0, at) + more + '\n' + text.slice(at); }, long = whole();
    return long.length > MOST ? whole(true) : long;
  }

  // --- the talk with Ghost Chat ------------------------------------------------------------------------------------------------------------
  var here = null, host = null, answered = false, offered = [], waits = {}, offer = null, deal = { of: '', offer: null }, asked = {}, changed = function () {};
  var draws = function () { return Promise.resolve('busy'); }, ids = {}, VIEWS = ['front', 'side', 'top', 'back'];
  /** A drawing from there: 'ok' when we have it and show it, else why not. The person says whether it goes into the game (app.js). What was answered once is answered the same again. */
  function drawing(d) {
    if (typeof d.id !== 'string' || !d.id || d.id.length > 80) return;
    var say = function (r) { ids[d.id] = r; here.parent.postMessage(r === 'ok' ? { type: 'remi:drawing-got', id: d.id, ok: true } : { type: 'remi:drawing-got', id: d.id, ok: false, why: r }, host); }, v = d.views;
    if (own(ids, d.id)) { if (ids[d.id]) say(ids[d.id]); return; }
    if (!Array.isArray(v) || v.length < 1 || v.length > 4 || !v.every(function (one) { return one && typeof one === 'object' && typeof one.picture === 'string' && (one.view === undefined || VIEWS.indexOf(one.view) >= 0); })) { say('bad'); return; }
    if (v.some(function (one) { return one.picture.length > PICTURE; })) { say('big'); return; }
    if (!v.every(function (one) { return /^data:image\/png;base64,[A-Za-z0-9+\/]+=*$/.test(one.picture); })) { say('bad'); return; }
    ids[d.id] = '';
    draws({ views: v.map(function (one) { return { view: one.view || 'side', picture: one.picture }; }), game: /^g[a-z0-9]{1,20}$/.test(d.game) ? d.game : '' }).then(function (r) { say(r === 'ok' || r === 'busy' || r === 'big' ? r : 'bad'); }, function () { say('bad'); });
  }
  var ASK = 24000, PICTURE = 400000, WISH = 4000, ANSWER = 200000, PATIENCE = 120000, TRIES = 3, SHOWN = /^data:image\/(png|jpeg);base64,(?=.)/, WHY = ['sign_in', 'credits', 'busy', 'stopped', 'bad_request', 'failed'];
  var own = function (o, k) { return typeof k === 'string' && Object.prototype.hasOwnProperty.call(o, k); }, short = function (v, most) { return typeof v === 'string' ? v.replace(/\s+/g, ' ').trim().slice(0, most) : ''; };
  /** The page around this one, if it is Ghost Chat. */
  function hostOf(win) {
    if (win.parent === win) return null;
    var list = win.location.ancestorOrigins, from = list && list.length ? list[0] : '';
    if (!from) try { from = new URL(win.document.referrer).origin; } catch (e) { from = ''; }
    var home = /^http:/.test(from);                                        // Ghost Chat on one's own computer: only for a Remi that runs there too
    if (home && !/^(localhost|127\.0\.0\.1)$/.test(win.location.hostname)) return null;
    return HOSTS.some(function (h) { return h.test(from); }) ? from : null;
  }
  function heard(e) {
    if (!host || e.origin !== host || e.source !== here.parent) return;
    var d = e.data;
    if (!d || typeof d !== 'object') return;
    if (d.type === 'ghostchat:remi' && Array.isArray(d.agents)) {
      var had = answered + offered.join() + JSON.stringify(offer); answered = true; offered = Object.keys(AGENTS).filter(function (a) { return d.agents.indexOf(a) >= 0; }); offer = offerOf(d.change);
      if (answered + offered.join() + JSON.stringify(offer) !== had) changed();
    }
    if (d.type === 'ghostchat:remi-drawing') drawing(d);
    if (d.type === 'ghostchat:remi-change-words' && own(asked, d.id) && typeof d.text === 'string' && d.text.length <= ANSWER) asked[d.id].words(d.text);
    if (d.type === 'ghostchat:remi-change-waits' && own(asked, d.id) && typeof d.on === 'boolean') asked[d.id].waits(d.on);
    if (d.type === 'ghostchat:remi-change' && own(asked, d.id)) asked[d.id].done(resultOf(d));
    if (d.type === 'ghostchat:remi-build' && typeof d.id === 'string' && Object.prototype.hasOwnProperty.call(waits, d.id)) { waits[d.id](d.ok === true ? 'ok' : d.error === 'sign_in' ? 'sign_in' : 'no'); }
  }
  /** What Ghost Chat offers to change right here, or null: who does it, the words about the price, and how many tries one wish has.
      Without words about the price there is no offer: nobody shall pay for a tap and learn it later. */
  function offerOf(c) {
    if (!c || typeof c !== 'object' || !Array.isArray(c.agents)) return null;
    var who = Object.keys(AGENTS).filter(function (a) { return c.agents.indexOf(a) >= 0; }), n = c.tries;
    return who.length && short(c.price, 160) ? { agents: who, price: short(c.price, 160), tries: typeof n === 'number' && n >= 1 ? Math.min(Math.floor(n), TRIES) : TRIES } : null;
  }
  function resultOf(d) {
    var fine = d.ok === true && typeof d.text === 'string' && d.text.length <= ANSWER;
    return { ok: fine, text: fine ? d.text : '', cost: short(d.cost, 60), error: fine ? '' : d.ok !== true && WHY.indexOf(d.error) >= 0 ? d.error : d.ok === true && typeof d.text === 'string' ? 'long' : 'failed' };
  }
  function begin(win, onChange, onDrawing) {
    here = win; ids = {}; if (onDrawing) draws = onDrawing; changed = onChange || changed; offered = []; offer = null; deal = { of: '', offer: null }; answered = false; host = hostOf(win);
    if (!host) return;
    win.addEventListener('message', heard);
    var n = 0, call = function () { if (answered || n++ > 30) return; here.parent.postMessage({ type: 'remi:ready', drawings: true }, host); here.setTimeout(call, 1000); };      // the page around may still be waking up
    call();
  }
  /** Hands the order over: 'ok', 'sign_in' (Ghost Chat opens it), or 'no' (then it is copied). */
  function build(agent, text) {
    if (offered.indexOf(agent) < 0 || text.length > MOST) return Promise.resolve('no');
    var id = 'b' + Date.now().toString(36) + Math.random().toString(36).slice(2, 8);
    return new Promise(function (go) {
      var done = function (r) { delete waits[id]; here.clearTimeout(t); go(r); }, t = here.setTimeout(function () { done('no'); }, 8000);
      waits[id] = done; here.parent.postMessage({ type: 'remi:build', id: id, agent: agent, order: text }, host);
    });
  }
  /** Who changes the game right here, or null: {agents, price, tries}. A copy, so nobody can bend the offer. */
  function changes() { return offer ? { agents: offer.agents.slice(), price: offer.price, tries: offer.tries } : null; }
  /** One try at a wish. o: {of, nth, agent, wish, ask, picture, onWords, onWaits}. Gives a promise of {ok, text, cost, error} that never fails, with stop() on it.
      What was on offer at the first try of a wish holds for its later ones, as long as anything is on offer at all.
      A text that is too long is refused, never cut: half a brief would be paid for and answered wrong. A picture that does not fit only stays at home. */
  function change(o) {
    var id = 'c' + Date.now().toString(36) + Math.random().toString(36).slice(2, 8), over = null, clock = null, go, on = offer && o.nth > 1 && deal.offer && deal.of === o.of ? deal.offer : offer;
    var no = function (error) { return { ok: false, text: '', cost: '', error: error }; }, tell = function (m) { here.parent.postMessage(m, host); };
    var end = function (r) { if (over) return; over = r; delete asked[id]; if (clock !== null) here.clearTimeout(clock); go(r); };
    var promise = new Promise(function (f) { go = f; });
    promise.stop = function () { if (over) return; tell({ type: 'remi:stop', id: id }); end(no('stopped')); };
    var picture = typeof o.picture === 'string' && o.picture.length <= PICTURE && SHOWN.test(o.picture) && !/[^A-Za-z0-9+\/=]/.test(o.picture.replace(SHOWN, '')) ? o.picture : '';
    var fits = typeof o.ask === 'string' && o.ask.trim() && o.ask.length <= ASK && typeof o.wish === 'string' && o.wish.trim() && o.wish.length <= WISH && typeof o.of === 'string' && o.of && o.of.length <= 64;
    if (!on || on.agents.indexOf(o.agent) < 0) end(no('failed'));
    else if (!fits || typeof o.nth !== 'number' || o.nth % 1 !== 0 || o.nth < 1 || o.nth > on.tries) end(no('bad_request'));
    else {
      if (o.nth === 1) deal = { of: o.of, offer: offer };
      var hand = function (f, v) { try { if (f) f(v); } catch (e) { console.warn(e); } }, wind = function () { clock = here.setTimeout(function () { if (over) return; tell({ type: 'remi:stop', id: id }); end(no('failed')); }, PATIENCE); };      // whoever is late shall not go on working, and not cost
      asked[id] = { done: end, words: function (t) { hand(o.onWords, t); }, waits: function (still) {
        if (still === (clock === null)) return;                            // said already: a clock is never wound twice for one yes
        if (still) { here.clearTimeout(clock); clock = null; } else wind();
        hand(o.onWaits, still);
      } };
      wind();
      tell({ type: 'remi:change', id: id, of: o.of, try: o.nth, agent: o.agent, wish: o.wish, ask: o.ask, picture: picture });
    }
    return promise;
  }

  Remi.ghost = { AGENTS: AGENTS, CODE: CODE, MOST: MOST, fits: fits, order: order, begin: begin, build: build, changes: changes, change: change, hostOf: hostOf, inside: function () { return answered; }, offered: function () { return answered ? offered : Object.keys(AGENTS); } };
  if (node) module.exports = Remi.ghost;
})(typeof globalThis !== 'undefined' ? globalThis : this);
