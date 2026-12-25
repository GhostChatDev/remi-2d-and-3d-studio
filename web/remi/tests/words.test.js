// Remi's ears: questions, typing mistakes, four other languages, and the nearest thing instead of a no.
// The sentences of the first two lists were typed by a beginner who tried the page; 53 of those 95 were refused then.
const { test } = require('node:test');
const assert = require('node:assert');
const C = require('../page/choices.js'), W = require('../page/words.js'), wish = require('../page/wish.js');
const R = require('../page/room.js'), count = (g, sign) => R.count(g.room, sign);
const now = C.first(), after = (t, from = now) => C.change(from, wish(t, from).changes), same = (t) => assert.deepStrictEqual(after(t), now, t);

test('what somebody asks gets an answer, never a builder and never a change', () => {
  const said = [
    [/^Get to the light/, ['how do i win', 'what do i have to do?', 'where is the light', 'How can I finish this?', 'what am I supposed to do', 'whats the goal', 'wie gewinne ich', 'wo ist das licht?', 'hoe kan ik winnen', 'donde esta la luz', 'comment gagner', 'so how do I get to the light']],
    [/Shall I help/, ['i died', 'I keep dying', "i can't win", 'I cant do this', 'im stuck', 'we lost again', "I can't get up there"]],
    [/space bar/, ['how do i jump', 'how can he jump?', 'which key is jump']], [/^Press X/, ['how do i attack', 'how do I hit the foe']], [/^Press C/, ['how do i dash?']], [/^Walk with/, ['how do i play', 'what are the controls', 'how do I move?']],
    [/^My workshop/, ['wat is this', 'what is this?', 'what can i do here', 'whats this page for']], [/ghostchat\.tech/, ['what is ghost code', 'who are the builders?']], [/in this browser/, ['is it saved?', 'will my game be saved', 'where is my game saved']],
    [/don't know that one/, ['why', 'why is it so dark', 'what is the meaning of life?', 'when is lunch', 'who made the moon?', 'is there a god']], [/^Lots/, ['what can I change?', 'what should i write']]
  ];
  for (const [says, all] of said) for (const t of all) { const a = wish(t, now); assert.match(a.says, says, t); assert.strictEqual(a.order, undefined, t); same(t); }
  assert.match(wish('how do i jump', now, { touch: true }).says, /^Tap Jump/); assert.match(wish('how do i play', now, { touch: true }).says, /thumb/);
  for (const [t, tool] of [['how do I change the music?', 'sound'], ['where can I draw walls', 'room'], ['how do i change the clothes', 'hero'], ['how do I send this to my friend', 'keep'], ['show my friend', 'keep'], ['what about the name?', 'name']]) { const a = wish(t, now); assert.deepStrictEqual([a.act, a.tool, a.order], ['open', tool, undefined], t); }
  assert.strictEqual(after('how do i make it night?').world.time, 'night'); assert.strictEqual(after('how about a red hero').hero.main, 'red'); assert.strictEqual(wish('can he dance when I win?', now).act, 'dance');
});

test('typing mistakes are mended, and he says what he read', () => {
  const night = (g) => g.world.time === 'night', jump = (g) => g.feel.jump > 50, fast = (g) => g.feel.speed > 50, coins = (g) => count(g, 'o') > count(now, 'o');
  for (const [t, ok] of [['mak the jumpp biger', jump], ['make it nite', night], ['fastr', fast], ['more coinz', coins], ['jump highr', jump], ['make it nihgt', night], ['more cions', coins], ['make him fastter plz', fast], ['blu frog', (g) => g.hero.look === 'remi' && g.hero.main === 'sky'], ['purpel knight', (g) => g.hero.look === 'tin' && g.hero.main === 'lilac'], ['nighttt', night], ['make the hero oragne', (g) => g.hero.main === 'orange'], ['no enemys', (g) => !count(g, 'f')]])
    assert.ok(ok(after(t)), t + ' -> ' + JSON.stringify(wish(t, now).says));
  assert.match(wish('mak it nigth', now).says, /^"make it night": /);
  assert.strictEqual(after('mak it nigth and call it Zoes Wrld').name, 'Zoes Wrld'); assert.strictEqual(after('call it Nite Coinz').name, 'Nite Coinz');
});

test('a word that he does not know is not bent into another one', () => {
  for (const w of ['snake', 'dog', 'boat', 'cake', 'shark', 'skate', 'house', 'cave', 'crown', 'tree', 'ghost', 'sheep', 'lamp', 'horse', 'spider', 'robber', 'hammer', 'ladder', 'camel', 'tiger', 'wizzle', 'moose', 'cabbage', 'penguin', 'football', 'trampoline', 'bridge', 'candle', 'fountain', 'spoon', 'cheese', 'mirror']) { const t = 'add a ' + w, a = wish(t, now); same(t); assert.ok(a.order || a.act, t + ': ' + a.says); }
  for (const t of ['make the light closer', 'change the frog to a cat', 'he should shoot fire', 'can he fly', 'bigger frog', 'i want to be invincible', 'let him swim', 'give him a dragon to ride']) { same(t); assert.ok(wish(t, now).order, t); }
});

test('Dutch, German, Spanish and French are heard too', () => {
  const night = (g) => g.world.time === 'night', jump = (g) => g.feel.jump > 50, fast = (g) => g.feel.speed > 50, blue = (g) => g.hero.main === 'sky', soft = (g) => g.sound.music < now.sound.music, coins = (g) => count(g, 'o') > count(now, 'o'), gone = (g) => !count(g, 'f');
  const all = [[night, 'maak het nacht', 'noche', 'nacht', 'quiero que sea de noche', 'mach es dunkel', 'nuit', 'il fait nuit', 'haz que sea de noche'], [jump, 'ik wil dat hij hoger springt', 'springe höher', 'hoeher springen', 'salta más alto', 'saute plus haut', 'spring hoger'], [fast, 'hazlo mas rapido', 'fait le plus rapide', 'schneller', 'maak hem sneller', 'más rápido'],
    [coins, 'mas monedas', 'plus de pièces', 'mehr Münzen', 'meer munten'], [blue, 'blauer Frosch', 'maak de kikker blauw', 'héroe azul', 'grenouille bleue'], [soft, 'mach die Musik leise', 'muziek zachter'], [gone, 'geen vijanden', 'keine Gegner', 'sin enemigos', "pas d'ennemis"]];
  for (const [ok, ...words] of all) for (const t of words) assert.ok(ok(after(t)), t + ' -> ' + wish(t, now).says);
  assert.strictEqual(after('nenne es Froschland').name, 'Froschland'); assert.strictEqual(wish('spelen', now).act, 'play'); assert.strictEqual(wish('zurück', now).act, 'undo');
});

test('what he cannot do comes with the nearest thing, and every offer is one that he can', () => {
  for (const [t, label] of [['make it scary', 'Yes, spooky'], ['double jump', 'Jump over a house'], ['add a cat', 'See the heroes'], ['make another level', 'Draw the room'], ['i want a boss', 'Two more foes'], ['make it pink', 'The hero'], ['i want a gun', 'Harder blows'], ['more hearts', 'One foe less']]) { const a = wish(t, now); same(t); assert.strictEqual(a.offers[0].label, label, t); assert.strictEqual(a.order, t); assert.doesNotMatch(a.says, /can't do that one here/); }
  const many = C.change(now, { room: after('add 3 spikes').room }), other = C.change(many, { world: { time: 'noon', mood: 'ember' } }), offers = [].concat(...W.all, wish('make it pink', now).offers, ...['who are you', 'help', 'i died', 'how do i win', 'what can i say?', 'what is this'].map((t) => wish(t, now).offers || []));
  assert.ok(offers.length > 30);
  for (const o of offers) { assert.ok(o.label.length < 24, o.label); if (o.say) { const a = wish(o.say, many); assert.strictEqual(a.order, undefined, o.say); assert.ok(a.offers || a.act === 'begin' || [many, other].some((g) => JSON.stringify(C.change(g, wish(o.say, g).changes)) !== JSON.stringify(g)), o.say); } else assert.ok(['way', 'play', 'surprise', 'undo'].includes(o.act) || o.act === 'open' && ['name', 'hero', 'moves', 'world', 'room', 'feel', 'sound', 'build', 'keep'].includes(o.tool), o.label); }
  assert.deepStrictEqual(wish('make it snow', now).offers.map((o) => o.label), ['Mist at night']); assert.deepStrictEqual(wish('make it snow', other).offers.map((o) => o.label), ['Cold mist', 'Mist at night']);      // the first game lies in the mist already
  const half = wish('make it night and give him a dragon', now); assert.match(half.says, /Night it is.*one kind of foe/); assert.strictEqual(half.order, 'give him a dragon');
});

test('the dice always gives a whole look that the game knows, and another one than before', () => {
  let seed = 7; const dice = () => (seed = (seed * 16807) % 2147483647) / 2147483647, seen = new Set(); let game = now;
  for (let i = 0; i < 300; i++) { const a = W.surprise(game, dice), next = C.change(game, a.changes); for (const part of ['hero', 'world', 'sound']) for (const k of Object.keys(a.changes[part])) assert.strictEqual(next[part][k], a.changes[part][k], k); assert.notStrictEqual(next.hero.look, game.hero.look); assert.notStrictEqual(next.world.time, game.world.time); assert.deepStrictEqual(next.room, game.room); seen.add(JSON.stringify(a.changes)); game = next; }
  assert.ok(seen.size > 200); assert.ok(W.surprise(now, () => 1).says); for (const t of ['surprise me', 'random', 'this is boring', 'make it cool']) assert.strictEqual(wish(t, now).act, 'surprise', t);
});

test('small talk is no order for a builder, and a cry for help is heard', () => {
  for (const t of ['yes', 'ok', 'no', 'cool', 'wow!', 'lol', 'i love it', 'i won', 'Good job Remi', 'this is so cool']) { const a = wish(t, now); same(t); assert.strictEqual(a.order, undefined, t); assert.ok(a.says && a.offers.length, t); }
  for (const t of ['i need help', 'can you help me', 'i dont understand', "i don't get it", 'hilfe', 'ayuda', 'aide']) { const a = wish(t, now); same(t); assert.strictEqual(a.order, undefined, t); assert.match(a.says, /own words|Try: /, t); }
  for (const t of ['is it night', 'is there a dragon', 'when will it be night', 'does it cost anything', 'are there more coins']) { const a = wish(t, now); same(t); assert.notStrictEqual(a.act, 'surprise', t); assert.strictEqual(a.order, undefined, t); }
  for (const [t, says] of [['how do i climb', /he climbs/], ['how do i get up there', /he climbs/], ['how can he get over the wall', /he climbs/], ['how do i beat the monster', /Press X/], ['where do i go', /^Get to the light/], ['how does this work', /^My workshop/], ['how do i move the light', /draw yourself/], ['how do i undo', /arrow/]]) assert.match(wish(t, now).says, says, t);
  assert.strictEqual(wish('is it possible to win?', now).act, 'way'); assert.strictEqual(wish('does he dance when he wins?', now).act, 'dance');
});

test('what the workshop has is shown, not handed to a builder', () => {
  for (const [t, tool] of [['draw a wall', 'room'], ['add a platform', 'room'], ['add a block', 'room'], ['delete the floor', 'room'], ['change the hero', 'hero'], ['another character', 'hero'], ['change the world', 'world'], ['change the background', 'world'], ['change the time', 'world'], ['turn the lights off', 'world']]) { const a = wish(t, now); same(t); assert.ok(a.offers && a.offers.some((o) => o.tool === tool), t + ': ' + a.says); }
});

test('a right English word is never taken for a mistake', () => {
  for (const w of 'block blocks blank swap down file scare stage stranger friendly feast fist stamp shower shame blame fired spoke drawn firm grew guide gross remote root stats dare stroke lover stays trips fever blown blake stake forecast slot loser chin weigh sprint spine mint stare players movies starts frog'.split(' ')) assert.strictEqual(W.hear('add a ' + w, true), null, w);
  const loud = C.change(now, { sound: { loud: 8, music: 6 } }), quieter = after('turn the music down', loud); assert.deepStrictEqual([quieter.sound.music, quieter.sound.tune], [4, now.sound.tune]); same('turn it down'); same('swap the hero');
});

test('another language is not taken for bad English', () => {
  for (const t of ['ich verstehe das nicht', 'mach es nicht dunkel', 'ik wil niet dat het donker is']) same(t);
  for (const [t, ok] of [['speel als de ridder', (g) => g.hero.look === 'tin' && g.feel.speed === 50], ['er springt zu niedrig', (g) => g.feel.jump > 50 && g.world.mood === 'mist'], ['lass ihn höher springen', (g) => g.feel.jump > 50 && g.world.mood === 'mist'], ['salta más bajo', (g) => g.feel.jump < 50], ['saute plus bas', (g) => g.feel.jump < 50], ["c'est trop difficile", (g) => !count(g, 'f')], ["c'est trop facile", (g) => count(g, 'f') > 1], ['es demasiado fácil', (g) => count(g, 'f') > 1],
    ['quita la música', (g) => g.sound.tune === 'none'], ['make it geen frog', (g) => g.hero.main === 'leaf'], ['noem het spel Kikkerland', (g) => g.name === 'Kikkerland'], ['appelle le jeu Lune', (g) => g.name === 'Lune']]) assert.ok(ok(after(t)), t + ' -> ' + wish(t, now).says);
});

test('share, a link, a game site: he opens Keep and says what it is for', () => {
  for (const t of ['share my game', 'how do I share this', 'can i send it to my friends', 'make a link', 'where is the link', 'share', 'deel mijn spel', 'spiel teilen', 'comparte el juego', 'partager le jeu']) { const a = wish(t, now); assert.ok(a.tool === 'keep' && /link/.test(a.says) && a.offers[0].act === 'send' && !a.order, t + ': ' + a.says); }
  for (const t of ['how do I put it on itch.io', 'upload to itch', 'publish my game', 'put it on the internet', 'make a zip']) { const a = wish(t, now); assert.ok(a.tool === 'keep' && /itch\.io/.test(a.says) && !a.order, t + ': ' + a.says); }
  assert.match(wish('make him look like Link', now).says, /looks of my own/); assert.match(wish('I want to play with my friend', now).says, /one player/); assert.strictEqual(wish('shake more', now).act, undefined);
});

test('Godot, the code, the project: he opens Keep and offers the whole of it; for other engines he promises nothing', () => {
  const told = (t) => { const a = wish(t, now); assert.ok(a.tool === 'keep' && a.offers && a.offers[0].act === 'project' && /Godot/.test(a.says) && !a.order, t + ': ' + a.says); return a.says; };
  for (const t of ['export to godot', 'godot project', 'open it in Godot', 'give me the source code', 'can i get the code', 'where is the code?', 'download the whole project', 'i want to code it myself', 'can i program it myself', 'how do i code this', 'edit the code', 'is this made in godot', 'what engine is this', 'ik wil de broncode', 'gib mir den Quellcode', 'dame el código fuente', 'le code source']) assert.match(told(t), /code, pictures/, t);
  for (const t of ['export for unity', 'can i open it in unreal', 'make it a unity game']) assert.match(told(t), /other engines/, t);
  for (const t of ['save my project', 'save the game', 'cheat code', 'let ghost code build it', 'make the light brighter']) { const a = wish(t, now); assert.ok(!(a.offers || []).some((o) => o.act === 'project'), t); }
});

test('what somebody complains about gets better, not worse', () => {
  const fast = (g) => g.feel.speed > 50, fewer = (g) => count(g, 'f') < count(now, 'f'), more = (g) => count(g, 'f') > count(now, 'f'), soft = (g) => g.sound.music < now.sound.music, loud = (g) => g.sound.music > now.sound.music;
  for (const [ok, ...all] of [[fast, 'he is slow', 'the hero is very slow', "he's slow", 'it is slow', 'my frog is so slow'], [(g) => g.feel.jump > 50, 'his jump is low', 'the jumps are very low'], [(g) => g.feel.blow > 50, 'he is weak', 'the hero is weak', 'his blows are soft'],
    [soft, 'the music is loud', 'it is loud', 'the music is too loud'], [loud, 'the music is quiet', 'it is very quiet'], [fewer, 'this is hard', 'the game is hard', 'its hard', "it's difficult", 'this level is so hard', 'it is too difficult', 'das ist schwer'], [more, 'this game is easy', "it's easy", 'the room is very easy', 'its too easy']]) for (const t of all) assert.ok(ok(after(t)), t + ' -> ' + wish(t, now).says);
  for (const t of ['the light is weak', 'the room is low', 'take the coin']) same(t);
  for (const t of ['it is hard to win', "it's so hard to get up there"]) { same(t); assert.match(wish(t, now).says, /Shall I help/, t); }
  assert.ok(more(after('make a hard game')) && more(after('make it hard')) && fewer(after('i want an easy game')), 'a wish is still one');
});

test('who is fed up with foes, coins or spikes gets rid of them', () => {
  const full = C.change(now, { room: after('add 3 spikes').room }), left = (t, sign) => [count(full, sign), count(after(t, full), sign)];
  for (const [sign, ...all] of [['f', 'kill the foes', 'kill all the foes', 'kill all monsters', 'get rid of the monsters', 'destroy all the enemies', 'clear the foes', 'please remove the enemies', 'take the foes away', 'can you kill the foes please'], ['o', 'take away all the coins', 'get rid of all the coins', 'erase the coins'], ['^', 'take away the spikes', 'take the spikes away', 'delete all spikes from the room']])
    for (const t of all) { const [was, is] = left(t, sign); assert.ok(was > 0 && is === 0, t + ' -> ' + wish(t, full).says); }
  for (const [t, sign] of [['take away one foe', 'f'], ['kill one foe', 'f'], ['take away a coin', 'o'], ['remove one spike', '^']]) { const [was, is] = left(t, sign); assert.strictEqual(is, was - 1, t + ' -> ' + wish(t, full).says); }
  for (const t of ['kill the foes faster', 'kill foes harder', 'hit the foes harder']) assert.strictEqual(count(after(t, full), 'f'), count(full, 'f'), t);
});

test('whoever wants to play plays, and nothing is lost by "start over"', () => {
  for (const t of ['play now', 'restart', 'start again', 'play again', 'lets play', "let's play", 'i want to play', 'can i play now', 'start the game', 'run the game', 'play the game', 'once more', 'again', 'try again', 'restart the game', 'test my game', 'test the jump', 'opnieuw spelen']) { const a = wish(t, now); assert.strictEqual(a.act, 'play', t + ' -> ' + a.says); assert.strictEqual(a.order, undefined, t); same(t); }
  const over = wish('start over', now); assert.strictEqual(over.act, undefined); assert.deepStrictEqual(over.offers.map((o) => o.act), ['play', 'new']); same('start over');
  const all = wish('delete everything', now); same('delete everything'); assert.deepStrictEqual([all.offers[0].say, all.offers[1].act, all.order], ['clear the room', 'new', undefined]);
  assert.strictEqual(wish('new game', now).act, 'new'); for (const t of ['play as the knight', 'play with the knight']) { assert.strictEqual(wish(t, now).act, undefined); assert.strictEqual(after(t).hero.look, 'tin'); } assert.strictEqual(wish('you play', now).act, 'way');
});

test('the name of a person or of the hero does not become the name of the game by itself', () => {
  for (const [t, says] of [['my name is Bob', /^Hello Bob!/], ['call me Bob', /^Hello Bob!/], ['hi, my name is Bob', /^Hello Bob!/], ["my hero's name is Bob", /Bob/], ['his name is Bob', /Bob/], ['the hero is called Bob', /Bob/], ['he is called Bob', /Bob/], ['call him Bob', /Bob/]]) { const a = wish(t, now); same(t); assert.match(a.says, says, t); assert.strictEqual(a.order, undefined, t); assert.strictEqual(after(a.offers[0].say).name, 'Bob', t); }
  for (const t of ['the name is Moss Bell', "my game's name is Moss Bell", 'call it Moss Bell', 'name: Moss Bell', 'the game is called Moss Bell']) assert.strictEqual(after(t).name, 'Moss Bell', t);
  assert.match(wish('what is your name', now).says, /^I'm Remi/);
});

test('who asks for the builders gets them, with the wish already written down', () => {
  for (const t of ['let ghost code build it', 'let the builders do it', 'ghost code', 'send it to ghost code', 'build my game', 'let ghost code do it', 'ask the builders', 'open ghost code']) { const a = wish(t, now); assert.deepStrictEqual([a.act, a.tool, a.order], ['open', 'build', undefined], t + ' -> ' + a.says); same(t); }
  for (const [t, order] of [['let ghost code build a shop', 'build a shop'], ['ask ghost code to build a shop', 'build a shop'], ['ask the builders for a shop', 'a shop'], ['tell Gamer to add a dragon', 'add a dragon']]) { const a = wish(t, now); assert.strictEqual(a.order, order, t); assert.match(a.says, /write/, t); }
  assert.strictEqual(after('ask ghost code to make it night').world.time, 'night');
  for (const t of ['kill the music', 'mute the music']) assert.strictEqual(after(t).sound.tune, 'none', t);
});

test('copy, delete and bring back a game by saying so', () => {
  const acts = { copy: ['copy this game', 'copy my game', 'duplicate the game', 'make a copy', 'make a copy of this game', 'kopieer mijn spel', 'kopiere das spiel'], drop: ['delete this game', 'delete my game', 'remove the game', 'throw this game away', 'please delete this game', 'verwijder dit spel', 'lösche das spiel'], back: ['bring it back', 'bring back my game', 'bring my game back', 'restore my game', 'undelete', 'get my game back'] };
  for (const act of Object.keys(acts)) for (const t of acts[act]) { const a = wish(t, now); assert.strictEqual(a.act, act, t + ' -> ' + a.says); assert.deepStrictEqual([a.order, a.says], [undefined, ''], t); same(t); }
  for (const t of ['copy the text', 'delete the floor', 'bring back the frog', 'delete the foes', 'back', 'save the game', 'make a game like mario']) assert.ok(!['copy', 'drop', 'back'].includes(wish(t, now).act), t);
});

test('what the workshop can do is done, and not sent to the builders', () => {
  for (const t of ['start a new game', 'make a new game', 'i want a new game', 'a new game', 'new game please', 'neues Spiel', 'nieuw spel', 'nuevo juego', 'nouveau jeu', 'begin a new game']) { const a = wish(t, now); assert.deepStrictEqual([a.act, a.order], ['new', undefined], t + ' -> ' + a.says); same(t); }
  for (const t of ['ongedaan maken', 'rückgängig', 'rueckgaengig machen', 'undo that']) assert.strictEqual(wish(t, now).act, 'undo', t);
  for (const t of ['change the name', 'rename the game', 'another name', 'change the title']) { const a = wish(t, now); assert.deepStrictEqual([a.act, a.tool, a.order], ['open', 'name', undefined], t + ' -> ' + a.says); same(t); }
  for (const t of ['load the climb', 'open the climb', 'start the climb']) assert.deepStrictEqual([wish(t, now).act, wish(t, now).start], ['begin', 'climb'], t);
  const quiet = after('no sound'); assert.strictEqual(quiet.sound.loud, 0); for (const t of ['turn the sound back on', 'unmute', 'sound on', 'turn the sounds on']) assert.strictEqual(after(t, quiet).sound.loud, now.sound.loud, t);
  const still = after('no music'); for (const t of ['turn the music on', 'bring the music back', 'music on', 'unmute the music']) assert.strictEqual(after(t, still).sound.tune, now.sound.tune, t); assert.match(wish('sound on', now).says, /already/);
});

test('a name stays as it was written, a complaint is no name, and a name ends where the next wish begins', () => {
  for (const [t, name] of [['noem het spel Nacht Kikker', 'Nacht Kikker'], ['nenne es Nacht Frosch', 'Nacht Frosch'], ['appelle le jeu Nuit Bleue', 'Nuit Bleue'], ['llamalo Rana Azul', 'Rana Azul'], ['call it Salt and Pepper', 'Salt and Pepper'], ['call it Jump and Run', 'Jump and Run'], ['call it Run and Jump Higher', 'Run and Jump Higher'], ['call it Rock, Paper', 'Rock, Paper']]) assert.strictEqual(after(t).name, C.word(C.plain(name)), t + ' -> ' + wish(t, now).says);
  for (const t of ['the title is boring', 'the name is bad', 'the title is ugly', 'the name should be better', 'the name is too long', 'change the name to something better']) { const a = wish(t, now); same(t); assert.deepStrictEqual([a.act, a.tool, a.order], ['open', 'name', undefined], t + ' -> ' + a.says); }
  for (const [t, name, ok] of [['call it Night Frog and make it night', 'Night Frog', (g) => g.world.time === 'night'], ['call it Moss Bell, then make it night', 'Moss Bell', (g) => g.world.time === 'night'], ['name it Zoe and jump higher', 'Zoe', (g) => g.feel.jump > 50], ['call it Night Frog but no foes', 'Night Frog', (g) => !count(g, 'f')], ['maak het nacht en noem het Kikkerland', 'Kikkerland', (g) => g.world.time === 'night']]) { const g = after(t); assert.strictEqual(g.name, name, t); assert.ok(ok(g), t + ' -> ' + wish(t, now).says); }
});

test('one sound by itself is not all of them, and other words about music start no new tune', () => {
  for (const t of ['remove the jump sound', 'turn off the coin sound', 'no jump sound', 'no coin sound', 'make the jump quieter', 'the jump is too loud']) { const a = wish(t, now); same(t); assert.match(a.says, /by itself/, t + ' -> ' + a.says); assert.ok(a.offers.some((o) => o.act === 'noise'), t); }
  assert.ok(after('sube la música').sound.music > now.sound.music); assert.ok(after('baja la música').sound.music < now.sound.music); for (const t of ['coupe la musique', 'apaga la música', 'cut the music']) assert.strictEqual(after(t).sound.tune, 'none', t);
  for (const t of ['sube la música', 'baja la música']) assert.strictEqual(after(t).sound.tune, now.sound.tune, t); for (const t of ['another tune', 'change the music', 'music', 'play other music', 'the music is boring']) assert.notStrictEqual(after(t).sound.tune, now.sound.tune, t);
});

test('nothing new is praised as new, and what is asked for beside a mood is not swallowed', () => {
  assert.match(wish('make it misty', now).says, /^It is Mist already/); assert.match(wish('make the background blue', now).says, /already/); assert.match(wish('make it morning', now).says, /already/); for (const t of ['make it rain', 'it should rain']) { same(t); assert.match(wish(t, now).says, /No weather/, t); }
  for (const t of ['I want a dragon that breathes fire', 'add a dragon that breathes fire', 'add a fire sword', 'give him a fire sword', 'I want a car in the rain', 'I want a magic wand', 'add a magic door', 'I want a hot air balloon', 'a dog that glows in the dark', 'a fire monster', 'a snow monster', 'more fire monsters']) { const a = wish(t, now); same(t); assert.ok(a.order, t + ' -> ' + a.says); }
  assert.strictEqual(after('a magic world').world.mood, 'lilac'); assert.strictEqual(after('make the forest dark').world.time, 'night'); assert.strictEqual(after('rainy night').world.time, 'night'); assert.match(wish('rainy night', now).says, /[Rr]ain/); assert.strictEqual(after('i want a dark forest').world.mood, 'meadow'); assert.strictEqual(after('add some magic').world.mood, 'lilac');
});
test('what he asks back about is not refused in the same breath', () => {
  for (const [t, ask] of [['call it emma, pink', /Pink, gladly/], ['more coins and pink', /Pink, gladly/], ['make it night and turn it down', /Louder or quieter/]]) { const a = wish(t, now); assert.match(a.says, ask, t); assert.doesNotMatch(a.says, /can't do here/, t); assert.ok(a.order && a.offers.length, t); }
  assert.match(wish('more coins and a dragon', now).says, /"[^"]*dragon" I can't do here\./, 'what he can not do he still says');
});
