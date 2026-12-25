// Sentences as beginners type them, found by a judge who had not built it: each was done the wrong way round, for nothing. [the wish, what may change: exactly this, or one of these; '' is nothing, and then somebody may be asked]
'use strict';
const test = require('node:test'), assert = require('node:assert'), path = require('node:path');
const P = process.env.REMI_PAGE || path.join(__dirname, '../page'), page = (f) => require(path.join(P, f)), C = page('choices.js'), X = page('exact.js'), wish = page('wish.js'), H = page('helper.js');
const first = C.first(), G = { room: first, run: C.change(first, { kind: 'endless-run' }), gun: C.change(first, { kind: 'run-shoot' }) };
H.begin({ now: () => first, change: C.change });
/** What the line below the game does with it. */
const line = (g, t) => { const a = wish(t, g), kept = H.sure ? H.sure(t, a, g) : a; return X.lines(g, C.change(g, kept.changes)).join('; '); };

const SAID = {
  '"to" typed for "too"': { room: [
    ['to many foes', 'Foes 1 to 0'], ['to many coins', 'Coins 10 to 4'], ['to loud', 'Music 6 to 4; Sounds 8 to 6'], ['he jumps to high', 'Jump 50 to 30'], ['he runs to fast', 'Speed 50 to 30'], ['he runs to slow', 'Speed 50 to 70'],
    ['the screen shakes to much', 'Shake 50 to 30', 'Shake 50 to 15'], ['to dark', 'Morning to Noon'], ['to easy', 'Foes 1 to 3'], ['the music is to loud', 'Music 6 to 4'], ['the frog is to slow make him faster plz', 'Speed 50 to 70'], ['its to fast', 'Speed 50 to 30'], ['its way to fast', 'Speed 50 to 30', 'Speed 50 to 10', 'Speed 50 to 15'],
    ['its to dark', 'Morning to Noon'], ['jump is to low', 'Jump 50 to 70'], ['its to dark i cant see anything', '', 'Morning to Noon'], ['to few coins', 'Coins 10 to 16'], ['set speed to high', '', 'Speed 50 to 70'], ['go back to dark', 'Morning to Night', ''], ['i want to run faster', 'Speed 50 to 70'], ['set the jump to 80', 'Jump 50 to 80']],
    run: [['to many holes', 'Holes 50 to 25']], gun: [['to many foes', 'Foes 3 to 1']] },
  'a "no" that only answers': { room: [
    ['no i want more coins', 'Coins 10 to 16'], ['no make him faster', 'Speed 50 to 70'], ['no, m\u00e1s monedas', 'Coins 10 to 16'], ['no i said more foes', 'Foes 1 to 3'], ['no wait add more foes', 'Foes 1 to 3'], ['nein ich will mehr M\u00fcnzen', 'Coins 10 to 16'], ['nee, meer munten', 'Coins 10 to 16'], ['non, plus de pi\u00e8ces', 'Coins 10 to 16'],
    ['no more foes', 'Foes 1 to 0'], ['no foes', 'Foes 1 to 0'], ['no, no foes', 'Foes 1 to 0'], ['no coins and foes', 'Foes 1 to 0; Coins 10 to 0'], ['no music', 'Tune: No tune'], ['no', '']],
    run: [['no i want more coins', 'Coins 50 to 75']], gun: [['no i want more foes', 'Foes 3 to 5']] },
  'a complaint is never answered with more of it': { room: [
    ['the screen shake makes me sick', 'Shake 50 to 0', 'Shake 50 to 30'], ['get rid of the shaking', 'Shake 50 to 0'], ['nothing should shake', 'Shake 50 to 0'], ['i hate the shaking', 'Shake 50 to 0', 'Shake 50 to 30'], ['the shake is bad', 'Shake 50 to 0', 'Shake 50 to 30'], ['enough shaking', 'Shake 50 to 0', 'Shake 50 to 30'], ['shaking gives me a headache', 'Shake 50 to 0', 'Shake 50 to 30', ''],
    ['get rid of jumping', '', 'Jump 50 to 0'], ['i hate jumping', '', 'Jump 50 to 0'], ['nothing should jump', '', 'Jump 50 to 0'], ['i hate the dark', '', 'Morning to Noon'], ['too much night', ''], ['i hate coins', '', 'Coins 10 to 0'], ['the foes are annoying', '', 'Foes 1 to 0'],
    ['not enough shaking', 'Shake 50 to 70'], ['more shaking', 'Shake 50 to 70'], ['the music is bad', '', 'Tune: Clockwork', 'Tune: Moonlit pond']], run: [['i hate the holes', '', 'Holes 50 to 0', 'Holes 50 to 25']] },
  'half understood is not half done the wrong way': { room: [
    ['i want 3 foes not 1', '', 'Foes 1 to 3'], ['twee keer zo snel', '', 'Speed 50 to 100'], ['halb so schnell', '', 'Speed 50 to 0', 'Speed 50 to 2', 'Speed 50 to 5'], ["l'\u00e9cran tremble trop", '', 'Shake 50 to 30', 'Shake 50 to 15'], ['la musique plus douce', '', 'Music 6 to 4'], ['er schl\u00e4gt zu schwach', '', 'Weight of a blow 50 to 70'], ['fester schlagen', '', 'Weight of a blow 50 to 70'], ['speed-10', '', 'Speed 50 to 40'], ['turn the shaking down like an owl would', 'Shake 50 to 30'], ['jumpp higer', 'Jump 50 to 70'], ['jump higher over the spikes', 'Jump 50 to 70'], ['empty room', 'Room: all empty now'], ['more coins, and put a wooden bridge up high', 'Coins 10 to 16']] },
  'numbers': { room: [
    ['speed x 3', '', 'Speed 50 to 100'], ['half jump', '', 'Jump 50 to 0', 'Jump 50 to 1'], ['raise foes by 2', 'Foes 1 to 3'], ['raise the coins by 5', 'Coins 10 to 15'], ['increase foes by 1', 'Foes 1 to 2'], ['lower coins by 3', 'Coins 10 to 7'], ['coins-3', 'Coins 10 to 7'], ['coins -3', 'Coins 10 to 7'], ['raise jump by 10', 'Jump 50 to 60'], ['coins x 2', '', 'Coins 10 to 20']] },
  'a name ends where the next wish begins': { room: [
    ['call it Tom make it night and jump higher', 'Name: Tom; Morning to Night; Jump 50 to 70'], ['ll\u00e1malo Leo y hazlo de noche', 'Name: Leo; Morning to Night'], ['appelle-le Max et fais la nuit', 'Name: Max; Morning to Night'], ['noem het Leo en maak het donker', 'Name: Leo; Morning to Night'], ['nenne es Tom und mach es Nacht', 'Name: Tom; Morning to Night'],
    ['call it Tom. Make it night.', 'Name: Tom; Morning to Night'], ['call it Ben & make it evening', 'Name: Ben; Morning to Evening'], ['its name is Leo and he is a knight', 'Name: Leo; Remi to Tin'], ['call it Tom and Jerry', 'Name: Tom and Jerry'], ['call it Dr. Frog', 'Name: Dr. Frog'], ['call it Max und Moritz', 'Name: Max und Moritz'], ['call it Fire & Ice', 'Name: Fire & Ice', 'Name: Fire and Ice']] },
  'so very dark is too dark': { room: [
    ['est\u00e1 muy oscuro', 'Morning to Noon'], ['es muy oscuro', 'Morning to Noon'], ['demasiado oscuro', 'Morning to Noon'], ['la m\u00fasica est\u00e1 muy alta', 'Music 6 to 4'], ['es ist sehr dunkel', 'Morning to Noon'], ["c'est tr\u00e8s sombre", 'Morning to Noon'], ['it is so dark', 'Morning to Noon'], ['make it very dark', 'Morning to Night'], ['hazlo muy oscuro', 'Morning to Night', '']] },
  'loud or strong, each in its place': { room: [
    ['harder springen', '', 'Jump 50 to 70'], ['harder slaan', '', 'Weight of a blow 50 to 70'], ['harder rennen', '', 'Speed 50 to 70'], ['muziek harder', 'Music 6 to 8']], gun: [['le boss est trop fort', '', 'Boss 50 to 25', 'Boss 50 to 30', 'The big one 50 to 30']] }
};
for (const what of Object.keys(SAID)) test(what, () => {
  const wrong = [];
  for (const g of Object.keys(SAID[what])) for (const [t, ...may] of SAID[what][g]) { const did = line(G[g], t); if (!may.includes(did)) wrong.push(`${g}: "${t}" gives "${did}", not "${may.join('" or "')}"`); }
  assert.deepStrictEqual(wrong, []);
});
test('"there are too many", in five languages, is free and goes down', () => {
  for (const t of ['there are too many foes', 'es gibt zu viele Gegner', 'hay demasiados enemigos', 'er zijn te veel vijanden', "il y a trop d'ennemis"]) assert.deepStrictEqual([H.sort(t, first).way, line(first, t)], ['free', 'Foes 1 to 0'], t);
  for (const t of ['no the music', 'no the foes']) assert.ok(H.sort(t, first).way !== 'free' || /No tune|Music 6 to 0|Foes 1 to 0/.test(line(first, t)), t + ': ' + line(first, t));
});
test('a knight in a red world is not red himself', () => {
  for (const [t, ...may] of [['black knight in a red world', 'Remi to Tin; Armour: coal now'], ['knight in a red world', 'Remi to Tin; Mist to Ember'], ['blue frog in a green world', 'Skin: sky blue now'], ['red knight', 'Remi to Tin; Armour: red now'], ['black knight and a red world', 'Remi to Tin; Armour: coal now; Mist to Ember'], ['a red world', 'Mist to Ember'], ['frog in a pink castle', '']]) assert.ok(may.includes(line(first, t)), t + ': ' + line(first, t));
  assert.match(wish('black knight in a red world', first).says, /coal.*The red world is not there yet/); assert.strictEqual(H.sort('black knight in a red world', first).way, 'part');
});
test('but, without, except, keep: what somebody wants to stay stays', () => {
  const MAY = { room: [
    ['remove everything but the coins', ''], ['clear all but the coins', ''], ['delete everything but the foes', ''], ['mute everything except the music', '', 'Sounds 8 to 0'], ['make it night except the sky', ''],
    ['harder but no more foes', ''], ['make it harder without more foes', ''], ['make it easier but keep the foes', ''], ['make it easier but keep the foes as they are', ''], ['harder but keep the foes', ''],
    ['music up sounds down', 'Music 6 to 8; Sounds 8 to 6'], ['sounds up music down', 'Music 6 to 4; Sounds 8 to 10'], ['sounds down music up', 'Music 6 to 8; Sounds 8 to 6'], ['louder music quieter steps', '', 'Sounds 8 to 6', 'Music 6 to 8', 'Music 6 to 8; Sounds 8 to 6'],
    ['run faster without jumping higher', '', 'Speed 50 to 70'], ['jump higher without running faster', '', 'Jump 50 to 70'], ['make the frog less green', ''], ['the frog is too green', ''], ['the world is too red', ''],
    ['hit foes twice to kill them', ''], ['the jump is so high', 'Jump 50 to 30', ''], ['the music is so loud', 'Music 6 to 4', ''], ["I can't see anything it's so dark", '', 'Morning to Noon'],
    ['the jump is good but the speed is bad', '', 'Speed 50 to 70', 'Speed 50 to 30'], ['the frog is blue but should be green', 'Skin: leaf green now', ''], ['more coins but keep the foes', 'Coins 10 to 16'], ['make it night but keep the music', 'Morning to Night', ''],
    ['more coins but no foes', 'Foes 1 to 0; Coins 10 to 16'], ['make it night but not too dark', 'Morning to Night'], ['faster but not too fast', 'Speed 50 to 70'], ['no more foes', 'Foes 1 to 0'], ['night without foes', 'Morning to Night; Foes 1 to 0', 'Foes 1 to 0; Morning to Night'], ['less coins but more foes', 'Foes 1 to 3; Coins 10 to 4']],
  gun: [['shoot slower but harder', '', 'How fast he shoots 50 to 30'], ['remove the flyers but keep the stoves', 'Flyers 2 to 0', '']] };
  const wrong = []; for (const g of Object.keys(MAY)) for (const [t, ...may] of MAY[g]) { const did = line(G[g], t), box = H.sort(t, G[g]), free = box.way === 'free' ? X.lines(G[g], C.change(G[g], wish(t, G[g]).changes)).join('; ') : ''; if (!may.includes(did) || free && !may.includes(free)) wrong.push(`${g}: "${t}" gives "${did}", in the box "${free}"`); }
  assert.deepStrictEqual(wrong, []);
});
test('undo with a name behind it asks first, undo with a wish behind it does both', () => {
  for (const t of ['undo', 'undo that', 'undo it please', 'go back', 'take that back', 'undo the last thing', 'undo the last change', 'undo everything i just did']) { const a = wish(t, first); assert.strictEqual(a.act, 'undo', t); assert.deepStrictEqual(a.changes, {}); }
  for (const t of ['go back to the frog', 'undo the night', 'go back to the old music']) { const a = wish(t, first); assert.notStrictEqual(a.act, 'undo', t); assert.ok(a.offers && a.offers.some((o) => o.act === 'undo') || Object.keys(a.changes).length, t + ': ' + a.says); }
  for (const t of ['undo, please', 'undo, it was better before', 'undo that, thanks', 'go back, it was nicer']) { const a = wish(t, first); assert.deepStrictEqual([a.act, a.then, a.says], ['undo', undefined, 'Taken back.'], t); }
  const both = wish('undo and make it night', first); assert.deepStrictEqual([both.act, both.then], ['undo', 'make it night']); assert.deepStrictEqual(both.changes, {});
});
test('Run and shoot: whoever cannot beat the big one gets a weaker one, and more foes stand on his way, not in its hall', () => {
  for (const t of ['i cant beat the boss', "I can't kill the big one", 'we can never beat the boss', 'the big one is too strong', 'the boss is too strong', 'the boss is too hard', 'give the boss less health', 'boss with less health']) assert.deepStrictEqual([H.sort(t, G.gun).way, line(G.gun, t)], ['free', 'The big one 50 to 30'], t);
  assert.strictEqual(line(G.gun, 'boss with more health'), 'The big one 50 to 70'); assert.strictEqual(line(first, 'i cant beat the foes'), 'Foes 1 to 0');
  const at = (g, s) => g.room.flatMap((l) => [...l].map((c, x) => (c === s ? x : -1)).filter((x) => x >= 0)), boss = at(G.gun, 'B')[0]; assert.ok(boss > 0);
  for (const [t, s] of [['one more flyer', 'y'], ['more kettles', 'f'], ['add a stove', 'r'], ['two more flyers', 'y']]) { let g = G.gun; const was = at(g, s); for (let i = 0; i < 2; i++) g = C.change(g, wish(t, g).changes); const fresh = at(g, s).filter((x) => !was.includes(x)); assert.ok(fresh.length > 0 && fresh.every((x) => x < boss - 14), `${t}: at ${fresh}, the big one at ${boss}`); }
  assert.doesNotMatch(wish('make it run and shoot', first).says, /big button/);
});
test('Run and shoot: flying things are flyers, and a hole that shall be closed is not opened', () => {
  for (const t of ['no flying things', 'remove the flying monsters', 'no flyers']) assert.strictEqual(line(G.gun, t), 'Flyers 2 to 0', t); assert.doesNotMatch(wish('close the holes', G.gun).says, /there is a gap/); assert.match(wish('close the holes', G.gun).says, /ground/);
});
test('what he leaves out he says', () => {
  const five = C.change(first, wish('5 foes', first).changes);
  assert.match(wish('20% more coins', first).says, /20%/); assert.match(wish('five foes at the light', five).says, /at the light/); assert.strictEqual(H.sort('five foes at the light', five).way, 'ask');
  assert.notStrictEqual(wish('is it possible to have more foes', first).act, 'way'); assert.strictEqual(wish('is it possible?', first).act, 'way'); assert.strictEqual(wish('is it possible to win', first).act, 'way');
  assert.doesNotMatch(wish('le boss est trop fort', G.gun).says, /How loud/);
});
test('leaving out is no adding, and what turns the wish round is not done by guess', () => {
  const did = (t, g = first) => X.lines(g, C.change(g, H.sure(t, wish(t, g), g).changes)).join('; ');
  for (const [t, l] of [['leave out the coins and foes', 'Foes 1 to 0; Coins 10 to 0'], ['leave the foes out', 'Foes 1 to 0'], ['leave out the spikes and add coins', 'Coins 10 to 16'], ['keep the foes away but add coins', 'Foes 1 to 0; Coins 10 to 16'], ['keep the foes out and make it night', 'Morning to Night; Foes 1 to 0']]) assert.strictEqual(did(t), l, t);
  for (const t of ['make it brighter but not day', 'more spikes but no more foes than now', 'delete the foe by the light', 'remove the coins near the start']) { assert.strictEqual(did(t), '', t); assert.strictEqual(H.sort(t, first, {}).way, 'ask', t); }
  for (const no of ["don't", 'dont', 'do not', 'must not', 'please do not', "you mustn't", 'never']) for (const t of ['leave out the coins', 'leave the foes out', 'keep the foes away', 'leave out the music', 'keep the coins out']) {
    const d = did(no + ' ' + t); assert.strictEqual(d, '', `"${no} ${t}" takes nothing away and brings nothing: ${d}`); }
  for (const t of ["i don't want to leave out the coins", "don't you leave out the foes", 'no need to leave out the foes', 'without leaving out the coins', 'leave no foes out', 'he should not leave out any coins']) assert.strictEqual(did(t), '', t);
  assert.strictEqual(did("don't leave out the coins but add foes"), 'Foes 1 to 3');
  for (const t of ['leave out all but the coins', 'leave out everything but the coins', 'leave out all except the foes', 'leave out everything except the music']) { assert.strictEqual(did(t), '', t); assert.strictEqual(H.sort(t, first, {}).way, 'ask', t); }
  for (const t of ['turn off the sounds and the rest', 'mute the sounds and everything else']) { assert.strictEqual(did(t), '', t + ': all of it is meant, and one half is not'); assert.strictEqual(H.sort(t, first, {}).way, 'ask', t); }
});
