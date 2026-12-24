/* The game builders of Ghost Code: Ghost Gamer, Ghost Slash, Ghost Architect and Ghost Duo. Remi hands them the game as an order.
   Inside Ghost Chat (its page /remi shows this page in a frame) the order goes into Ghost Code's message box, by message:
     here  -> there   {type: 'remi:ready'}                             until somebody answers
     there -> here    {type: 'ghostchat:remi', agents: [names]}        who can build there; nobody: Ghost Code is switched off
     here  -> there   {type: 'remi:build', id, agent, order}
     there -> here    {type: 'ghostchat:remi-build', id, ok, error}    error: sign_in or bad_request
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
    var all = Remi.all, known = now.gun ? Remi.choices.rules(now.kind).signs : all.signs, signs = Object.keys(known).filter(function (s) { return s !== '.'; }).map(function (s) { return s + ' ' + known[s][1].toLowerCase() + ' (' + known[s][2] + ')'; }).join(', ');
    var gun = now.gun ? all.games[now.kind].gun : {}, dials = Object.keys(gun).map(function (k) { return k + ' = ' + gun[k][0].toLowerCase() + ', from ' + gun[k][1] + ' to ' + gun[k][2]; }).join('; ');
    var feel = Object.keys(all.feel).map(function (k) { return k + ' from ' + all.feel[k].low + ' to ' + all.feel[k].high; }).join(', ');
    var more = ['For ' + AGENTS[agent].name + ': ' + AGENTS[agent].how, '',
      (now.gun ? 'It is a run and shoot: he shoots in eight directions, a shot pushes him back, the button held gives one big shot. Foes always show first what they do. The big one sleeps until he comes near, fights in three phases, and only then the light burns. Weight, sound and light of the gun matter most: change one number at a time and film it.\n\n' : '') + 'If the game studio (tools/studio.gd) is neither in this repository nor among its references, leave out steps 1 to 3 and make the game from the text below, in Godot 4.7, with tests:',
      '- room: rows of signs, each ' + all.room.tile + ' pixels wide and high. ' + signs + '. ' + (now.gun ? 'Other small' : 'Small') + ' letters are decoration, a dot is air.' + (now.gun ? ' No block in the two lowest rows: a gap.' : ''),
      '- feel: 0 to 100, 50 is the middle. ' + feel + '.' + (dials ? '\n- gun: 0 to 100, 50 is as tested. ' + dials + '.' : '') + (Object.keys(now.moves).length ? '\n- moves: key poses of a puppet, for the painter of the studio. Without the studio leave them out.' : '') + (Object.keys(now.noises).length ? '\n- noises: sounds made by hand, as dials from 0 to 100 (50 is the middle): kind, high = pitch, long = length, slide = falls or rises, rough = edge.' : ''), '- Names, looks and tunes stay original.', ''].join('\n');
    var whole = function (brief) { var text = Remi.share.order(now, wishes, brief), at = text.lastIndexOf('remi.json:\n'); return text.slice(0, at) + more + '\n' + text.slice(at); }, long = whole();
    return long.length > MOST ? whole(true) : long;
  }

  // --- the talk with Ghost Chat ------------------------------------------------------------------------------------------------------------
  var here = null, host = null, answered = false, offered = [], waits = {}, changed = function () {};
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
      var had = answered + offered.join(); answered = true; offered = Object.keys(AGENTS).filter(function (a) { return d.agents.indexOf(a) >= 0; });
      if (answered + offered.join() !== had) changed();
    }
    if (d.type === 'ghostchat:remi-build' && typeof d.id === 'string' && Object.prototype.hasOwnProperty.call(waits, d.id)) { waits[d.id](d.ok === true ? 'ok' : d.error === 'sign_in' ? 'sign_in' : 'no'); }
  }
  function begin(win, onChange) {
    here = win; changed = onChange || changed; offered = []; answered = false; host = hostOf(win);
    if (!host) return;
    win.addEventListener('message', heard);
    var n = 0, call = function () { if (answered || n++ > 30) return; here.parent.postMessage({ type: 'remi:ready' }, host); here.setTimeout(call, 1000); };      // the page around may still be waking up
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

  Remi.ghost = { AGENTS: AGENTS, CODE: CODE, MOST: MOST, fits: fits, order: order, begin: begin, build: build, hostOf: hostOf, inside: function () { return answered; }, offered: function () { return answered ? offered : Object.keys(AGENTS); } };
  if (node) module.exports = Remi.ghost;
})(typeof globalThis !== 'undefined' ? globalThis : this);
