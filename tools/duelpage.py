def ed(p,ch):
    p='web/remi/page/'+p; t=open(p).read()
    for a,b in ch:
        assert t.count(a)==1,(p,t.count(a),a[:140])
        t=t.replace(a,b)
    open(p,'w').write(t)
ed('choices.js',[("var DIALS = ['road', 'gun', 'halls'];","var DIALS = ['road', 'gun', 'halls', 'bout'];"),("'sound', 'road', 'gun', 'halls', 'noises', 'moves'].filter","'sound', 'road', 'gun', 'halls', 'bout', 'noises', 'moves'].filter")])
ed('app.js',[
 ("best: runs() ? bests()[id] || 0 : undefined","best: now.road ? bests()[id] || 0 : undefined"),
 ("if (!guest && runs() && n >","if (!guest && now.road && n >"),
 ("(runs() ? ['More boxes',","(now.bout ? ['A better rival', 'An easier rival', 'Longer rounds', 'A narrow stage', 'Make it evening', 'Back to a room'] : runs() ? ['More boxes',"),
 ("'Make it a castle', 'Jump higher'","'Make it a castle', 'Make it a duel', 'Jump higher'"),
 ("else if (w.mode === 'lost' && runs())","else if (now.bout && (w.mode === 'lost' || w.mode === 'won')) { var r = w.rounds || was.rounds || [0, 0]; frog.say(w.mode === 'won' ? r[0] + ' to ' + r[1] + '. You win! A better rival you find in Stage.' : r[0] + ' to ' + r[1] + '. Guard when he winds up, then strike. Again?', { pose: w.mode === 'won' ? 'cheer' : 'oops' }); }\n      else if (w.mode === 'lost' && runs())"),
 ("if (a.changes.room || a.changes.road)","if (a.changes.room || a.changes.road || a.changes.bout)"),
 ("function showWay() { if (runs()) {","function showWay() { if (now.bout) { Remi.game.send({ do: 'way', way: [] }); say('Watch me. I guard when he winds up, and strike when he is done.'); return; } if (runs()) {"),
 ("p.kind === 'castle' ? 'A castle!","p.kind === 'duel' ? 'A duel! ' + (document.body.classList.contains('touch') ? 'Cut and Hard strike.' : 'X cuts, C cuts hard.') + ' Walk away from him and you guard. Two rounds win.' : p.kind === 'castle' ? 'A castle!"),
 ("say(tool === 'room' && runs() ?","say(tool === 'room' && now.bout ? 'A duel has a stage, no room to draw. Here you say how good he is, how long a round is and how wide the stage. Its colours are in World.' : tool === 'room' && runs() ?"),
 ("' Play, ' + (runs() ?","' Play, ' + (now.bout ? 'and win two rounds.' : runs() ?"),
 ("(runs() ? 'It runs, and so does he.","(now.bout ? 'It runs! X cuts, C cuts hard. Walk away from him and you guard.' : runs() ? 'It runs, and so does he."),
 ("'castle': ['How do I win?', 'Higher second jump', 'Weaker foes', 'One more seat', 'Make it evening'] }","'castle': ['How do I win?', 'Higher second jump', 'Weaker foes', 'One more seat', 'Make it evening'], 'duel': ['How do I win?', 'An easier rival', 'Longer rounds', 'Blue frog', 'Make it evening'] }"),
])
ed('tools.js',[
 ("return l[0] === 'room' && runs() ? ['room', 'Road', 'What lies on his way?'] : l;","return l[0] === 'room' && o.now().bout ? ['room', 'Stage', 'Who waits there, and for how long?'] : l[0] === 'room' && runs() ? ['room', 'Road', 'What lies on his way?'] : l;"),
 ("JSON.stringify(n.road) === JSON.stringify(g.road);","JSON.stringify(n.road || n.bout) === JSON.stringify(g.road || g.bout);"),
 ("""        var dials = all.games[o.now().kind].road;
""","""        var named = o.now().bout ? 'bout' : 'road', dials = all.games[o.now().kind][named];
"""),
 ("return slider('road-' + id, d[0], d[1], d[2], 100, function () { return (o.now().road || {})[id] || 0; }, function (v) { var c = {}; c[id] = v; o.set({ road: c }, 'road.' + id); }, function (v) { return v === 50 ? 'as tested' : v === 0 ? d[1] : v > 80 ? d[2] : v < 50 ? 'fewer' : 'more'; });",
  "return slider(named + '-' + id, d[0], d[1], d[2], 100, function () { return (o.now()[named] || {})[id] || 0; }, function (v) { var c = {}, to = {}; c[id] = v; to[named] = c; o.set(to, named + '.' + id); }, function (v) { return id === 'rival' ? 'level ' + Math.round(v <= 50 ? 1 + v / 50 : 2 + (v - 50) / 50 * 3) + ' of 5' : v === 50 ? 'as tested' : v === 0 ? d[1] : v > 80 ? d[2] : named === 'bout' ? v < 50 ? 'less' : 'more' : v < 50 ? 'fewer' : 'more'; });"),
 ("text: 'The road lays itself from small pieces, each time another way. It gets faster every 100 metres. No hole is wider than he can jump.' })","text: named === 'bout' ? 'A duel has a stage and no room to draw. Its colours and the time of day are in World, his jump and his speed in Feel.' : 'The road lays itself from small pieces, each time another way. It gets faster every 100 metres. No hole is wider than he can jump.' })"),
 ("['gun', 'halls'].every(","['gun', 'halls', 'bout'].every("),
])
ed('builder.js',[
 ("ROADS = [","BOUTS = ['A second rival who fights another way', 'A lesson that teaches one blow after the other', 'Two players on one keyboard', 'A ladder of five rivals'], ROADS = ["),
 ("var SMALL = { ","var SMALL = { 'duel': ['An easier rival', 'Longer rounds and more health', 'A second rival who fights another way', 'Two players on one keyboard'], "),
 ("o.now().halls ? KEEPS :","o.now().halls ? KEEPS : o.now().bout ? BOUTS :"),
 ("parts.indexOf('halls') >= 0;","parts.indexOf('halls') >= 0 || parts.indexOf('bout') >= 0;"),
])
ed('ghost.js',[
 ("var part = now.halls ? 'halls' : 'gun'","var part = now.halls ? 'halls' : now.bout ? 'bout' : 'gun'"),
 ("Nobody" if False else "A test has to prove after every change that nobody can be stuck.\\n\\n' : '')","A test has to prove after every change that nobody can be stuck.\\n\\n' : now.bout ? 'It is a duel, one against one, by the rules of kit/fight in whole numbers: guard by walking away, low cuts, a throw against whoever guards, a wave and a great blow that cost a bar. For the next blows, rivals or lessons read in the studio: 32 sections 1 to 7, 34 sections 1 to 3, 42 A2. After every change the tests have to say that no row of hits takes half a bar and that no single blow is the whole game.\\n\\n' : '')"),
 ("      '- room: rows of signs, each '","      now.bout ? '- stage: one screen wide and a little more, both always in the picture.' : '- room: rows of signs, each '"),
])
ed('share.js',[("a lord who guards the light?' :","a lord who guards the light?' : now.bout ? '4. Then ask what the game should get next: a second rival, a lesson, two players?' :")])
ed('eyes.js',[("'gun', 'halls', 'sound', 'noises', 'moves'].forEach","'gun', 'halls', 'bout', 'sound', 'noises', 'moves'].forEach"),("g.gun, g.halls]);","g.gun, g.halls, g.bout]);")])
ed('helper.js',[("!same(base.halls, to.halls)))","!same(base.halls, to.halls) || !same(base.bout, to.bout)))"),("'road', 'gun', 'halls'].forEach(function (g) { if (base[g]","'road', 'gun', 'halls', 'bout'].forEach(function (g) { if (base[g]"),
 ("halls: 'the castle',","halls: 'the castle', bout: 'the stage',"),("(road|gun|halls|" if False else "/^(?:count|road|gun|halls|feel|foes)\\.","/^(?:count|road|gun|halls|bout|feel|foes)\\.")])
