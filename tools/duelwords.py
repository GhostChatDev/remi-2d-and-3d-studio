def ed(p,ch):
    p='web/remi/page/'+p; t=open(p).read()
    for a,b in ch:
        assert t.count(a)==1,(p,t.count(a),a[:140])
        t=t.replace(a,b)
    open(p,'w').write(t)
ed('wish.js',[
 ("castle: 'A castle! You will see the light soon. Find the wings and the claws, then come back for it.' };","castle: 'A castle! You will see the light soon. Find the wings and the claws, then come back for it.', duel: 'A duel! Walk away from him and you guard. When he is done, strike. Two rounds win.' };\n  var FIGHT = /^(?:(?:please|can|could|you|i|we|want|wanna|would|like|love|to|make|play|build|try|it|this|be|turn|into|give|me|let|have|now|small|real|2d|an?|the) )*(?:duels?(?: game)?|fight(?:ing|er)? game|fighter|(?:sword ?fight|1 ?v ?1|1 ?vs ?1|one (?:on|against|versus|vs) one|versus)(?: game| fight| duel)?)(?: please| now| instead)*$/;"),
 ("function pickKind(t) { return KEEP.test(t) ? 'castle' :","function pickKind(t) { return FIGHT.test(t) ? 'duel' : KEEP.test(t) ? 'castle' :"),
 ("to === 'castle' ? 'This is a castle already. Three stand ready in Name, or draw your own.' :","to === 'castle' ? 'This is a castle already. Three stand ready in Name, or draw your own.' : to === 'duel' ? 'It is a duel already. Its Stage has five dials, and three duels stand ready in Name.' :"),
 ("  /** More or fewer things on the road. */","""  /** A duel: five dials. Only what is said with nothing but these words is understood; with one word more he asks, or the other rules look at it. */
  var RING = { rival: 'rival opponent enemy foe computer cpu fighter gatekeeper he him his', health: 'health life lives hp hearts', harm: 'damage hurts hurt hits hit blows cuts', clock: 'round rounds clock time timer seconds', stage: 'stage bridge arena ring plank' },
    UPS = 'better stronger harder smarter tougher more longer bigger wider larger strong hard good tough long wide big smart much high higher', DOWNS = 'easier weaker dumber softer worse less shorter smaller narrower lower easy weak soft short small narrow little bad low calmer calm',
    SMALLTALK = 'the a an my is are it its make made give me i want we please can could you now for of with and to be have let get this that very really even bit lot way far too not so enough fight fights fighting duel level on in at them us by each both both ones one other guy',
    SAYS = { rival: ['He is better now.', 'He goes easier on you now.'], health: ['Both stand more blows now.', 'A few blows, and it is over.'], harm: ['It hurts more now.', 'It hurts less now.'], clock: ['The rounds are longer now.', 'The rounds are shorter now.'], stage: ['A wider stage.', 'A narrower stage: no room to run away.'] };
  var bag = function (s) { var o = {}; s.split(' ').forEach(function (w) { o[w] = true; }); return o; }, UP = bag(UPS), DOWN = bag(DOWNS), SMALL = bag(SMALLTALK), THING = {};
  Object.keys(RING).forEach(function (k) { RING[k].split(' ').forEach(function (w) { THING[w] = k; }); });
  function bout(t, now) {
    if (!now.bout || words.question(t)) return null;
    var list = t.replace(/'s\\b|[^a-z0-9 ]/g, ' ').split(' ').filter(Boolean), things = [], up = 0, n = null, odd = false, c = {}, k, v;
    list.forEach(function (w) { if (/^\\d+$/.test(w)) { odd = odd || n !== null; n = +w; } else if (THING[w]) { if (things.indexOf(THING[w]) < 0) things.push(THING[w]); } else if (UP[w]) up += up < 0 ? 0 : 1; else if (DOWN[w]) up = -1; else if (!SMALL[w]) odd = true; });
    if (odd) return null;
    if (things.length > 1) things = things.filter(function (x) { return x !== 'rival'; });                             // "the rival hits too hard" is about his blows, "his health" about health
    if (/\\blevel \\d\\b/.test(t) && (!things.length || things[0] === 'rival')) { if (n < 1 || n > 5) return { says: 'He has five levels, 1 to 5.', pose: 'think' }; k = 'rival'; v = n <= 2 ? (n - 1) * 50 : Math.round(50 + (n - 2) / 3 * 50); }
    else if (things.length === 1 && things[0] === 'clock' && n !== null && /\\bseconds?\\b/.test(t)) { k = 'clock'; v = Math.round(n <= 60 ? (n - 20) / 40 * 50 : 50 + (n - 60) / 40 * 50); }
    else {
      if (!up && !/\\bno\\b/.test(t) || things.length > 1) return null;
      k = things[0] || (/\\b(easier|harder|easy|hard)\\b/.test(t) ? 'rival' : ''); if (!k) return null;
      if (/\\btoo\\b/.test(t)) up = -up; if (/\\bnot (?:so |as |that )?(?!enough)\\w+/.test(t) && !/\\btoo\\b/.test(t)) up = -up;
      if (n !== null) { v = n; } else v = now.bout[k] + (up < 0 ? -1 : 1) * (/\\b(much|lot|way|far)\\b/.test(t) && !/\\btoo much\\b/.test(t) ? 40 : 25);
    }
    v = Math.min(Math.max(v, 0), 100); if (v === now.bout[k]) return { says: 'That is as far as it goes.', pose: 'think' };
    c[k] = v; return { changes: { bout: c }, n: 1, says: SAYS[k][v > now.bout[k] ? 0 : 1] };
  }

  /** More or fewer things on the road. */"""),
 ("  function easier(easy, now) {\n    if (now.road) return ease(easy, now);\n","  function easier(easy, now) {\n    if (now.road) return ease(easy, now);\n    if (now.bout) return bout(easy ? 'an easier rival' : 'a harder rival', now);\n"),
 ("if ((found = road(t, now) ||","if ((found = bout(t, now) || road(t, now) ||"),
 ("over the roofs|steam yard|up the chimney|old castle|down the well|well|two towers)( +","over the roofs|steam yard|up the chimney|old castle|down the well|well|two towers|moon bridge|two of a kind|on the plank)( +"),
 ("all.games['run-shoot'].starts, all.games.castle.starts)","all.games['run-shoot'].starts, all.games.castle.starts, all.games.duel.starts)"),
 ("  var HOW = { time: function","""  var NOSTAGE = { changes: {}, says: 'A duel has one rival and a stage, no room to draw. Stage has dials for him, health, damage, time and width.', offers: [{ label: 'Open Stage', act: 'open', tool: 'room' }, { label: 'Back to a room', say: 'back to a room' }] };
  var HOW = { time: function"""),
 ("    if (now.road && r && !Object","    if (now.bout && r && (r.changes && r.changes.room && !r.changes.kind || !Object.keys(r.changes || {}).length && /^There (?:is|are) (?:no|\\d+) (?:foe|coin|spike)/.test(r.says))) return NOSTAGE;\n    if (now.road && r && !Object"),
 ("    if (!now.road) return heardOf(text, now, how);\n    var t = low(text), touch = how && how.touch;","""    if (now.bout) {
      var ask = low(text), thumbs = how && how.touch;
      if (/^(how|what|where|when)\\b.*\\b(win|won|finish|beat|goal|the end|point)\\b/.test(ask)) return whole({ says: 'Win two rounds. Guard when he winds up, and strike when he is done.', offers: [{ label: 'Play', act: 'play' }, { label: 'Show me', act: 'way' }] });
      if (/^(how|what|which)\\b.*\\b(play|control\\w*|jump|keys?|buttons?|hit|cut|guard|block|throw|wave|walk)\\b/.test(ask) && !/\\b(high|fast|far)\\b/.test(ask)) return whole({ says: thumbs ? 'Walk away from him and you guard. Cut is quick, Hard is strong, Wave costs a part of the bar, Throw takes whoever only guards.' : 'Arrows walk and jump, away from him guards. X cuts, C cuts hard, V sends a wave, F throws. Down and V with a full bar: the great blow.', offers: [{ label: 'Play', act: 'play' }, { label: 'Show me', act: 'way' }] });
      ask = heardOf(text, now, how); return ask.says === NOSTAGE.says ? whole(NOSTAGE) : ask;
    }
    if (!now.road) return heardOf(text, now, how);
    var t = low(text), touch = how && how.touch;"""),
])
ed('named.js',[
 ("/^count\\.[fyr]$|^road\\.foes$|^gun\\.sparks$|^halls\\.(foes|harm|flyers)$|^foes\\.|^goal\\./]","/^count\\.[fyr]$|^road\\.foes$|^gun\\.sparks$|^halls\\.(foes|harm|flyers)$|^bout\\.(rival|harm|health)$|^foes\\.|^goal\\./]"),
 ("/^feel\\.blow$|^gun\\.|^halls\\.(harm|foes|flyers)$|^foes\\./]","/^feel\\.blow$|^gun\\.|^halls\\.(harm|foes|flyers)$|^bout\\.harm$|^foes\\./]"),
])
ed('exact.js',[("    if (was.halls && now.halls)","    if (was.bout && now.bout) Object.keys(now.bout).forEach(function (k) { to(was.bout[k], now.bout[k], all.games[now.kind].bout[k][0]); });\n    if (was.halls && now.halls)")])
ed('hands.js',[("['', 'There is no room to draw: the road lays itself anew for ever, by its dials.']","['', game.bout ? 'There is no room to draw: a duel has a stage, one hero and one rival. \"bout\" has its dials.' : 'There is no room to draw: the road lays itself anew for ever, by its dials.']"),
 ("if (!game.room) { no('In this kind of game there is no room to draw. The road lays itself.'); return; }","if (!game.room) { no(game.bout ? 'In this kind of game there is no room to draw. A duel has a stage.' : 'In this kind of game there is no room to draw. The road lays itself.'); return; }"),
 ("'In this kind of game there is no room to draw. The road lays itself.'],","'In this kind of game there is no room to draw.'],"),
])
ed('helper.js',[
 ("halls = false;      // what is known only in a castle","halls = false, bouts = false,      // what is known only in a castle, and only in a duel\n    BOUTS = set('rival rivals opponent computer cpu fighter gatekeeper duel fight fighting health life lives hp hearts damage hurt hurts cuts round rounds clock timer seconds stage bridge arena ring plank smarter tougher dumber wider narrower wide narrow better worse longer shorter larger his level');"),
 ("return !w || USED[w] || halls && KEEPS[w] ||","return !w || USED[w] || halls && KEEPS[w] || bouts && BOUTS[w] ||"),
 ("return !USED[w] && !(halls && KEEPS[w]) &&","return !USED[w] && !(halls && KEEPS[w]) && !(bouts && BOUTS[w]) &&"),
 ("var own = String(text); halls = !!game.halls;","var own = String(text); halls = !!game.halls; bouts = !!game.bout;"),
])
ed('eyes.js',[
 ("    if (!other && diff.indexOf('road') < 0 &&","    if (now.bout) return { views: [], near: hero && !other ? 1 : -1, words: hero && !other ? 'the hero from near' : '' };      // both always stand in the first one\n    if (!other && diff.indexOf('road') < 0 &&"),
 ("    if (runs(g)) f.road = g.road;","    if (g.bout) f.bout = g.bout; else if (runs(g)) f.road = g.road;"),
 ("      if (runs(g)) f.long","      if (g.road) f.long"),
 ("coins: tried.coins, foesLeft","rounds: tried.rounds, coins: tried.coins, foesLeft"),
 ("    if (p.end === 'light') return","    if (p.rounds) return (p.end === 'light' ? 'won ' : p.end === 'down' ? 'lost ' : 'had ') + p.rounds.join(' to ') + ' after ' + p.seconds + ' s, ' + hurt;\n    if (p.end === 'light') return"),
 ("    if (t) {\n","    if (f.bout) out.push('It is a duel on a stage, one against one. Rival ' + f.bout.rival + ', health ' + f.bout.health + ', damage ' + f.bout.harm + ', time of a round ' + f.bout.clock + ', width of the stage ' + f.bout.stage + ', each 0 to 100, 50 as tested.');\n    if (t && !f.bout) {\n"),
])
