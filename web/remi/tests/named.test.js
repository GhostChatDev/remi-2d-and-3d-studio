// What somebody names in a wish is found again in what changed, or the wish is not understood whole (page/named.js). Every line: the wish, which way the box "Build" sends it, and exactly what the line below the game changes with it.
//   free: Remi does it for nothing, and all of it. answer: he says something, nothing changes, nobody is paid. big: Ghost Code. ask: not all of it was understood, so somebody may be asked.
// REMI_PAGE=<folder of a page> runs the same lines against another page, to see what it did before.
'use strict';
const test = require('node:test'), assert = require('node:assert'), path = require('node:path');
const P = process.env.REMI_PAGE || path.join(__dirname, '../page'), page = (f) => require(path.join(P, f)), C = page('choices.js'), X = page('exact.js'), wish = page('wish.js'), H = page('helper.js');
const first = C.first(), run = C.change(first, { kind: 'endless-run' }), gun = C.change(first, { kind: 'run-shoot' }), game = (k) => ({ run: run, gun: gun })[k] || first;
H.begin({ now: () => first, change: C.change });
const lines = (was, now) => X.lines(was, now).join('; ');

const SAID = {
  // the room of the first game
  room: [
    ['more jump less speed', 'free', 'Jump 50 to 70; Speed 50 to 30'], ['less jump, more speed', 'free', 'Jump 50 to 30; Speed 50 to 70'],
    ['moar jump less speeed', 'free', 'Jump 50 to 70; Speed 50 to 30'], ['higher jumps lower speed', 'free', 'Jump 50 to 70; Speed 50 to 30'],
    ['jump higher run faster', 'free', 'Jump 50 to 70; Speed 50 to 70'], ['run slower jump higher', 'free', 'Jump 50 to 70; Speed 50 to 30'],
    ['shake less hit harder', 'free', 'Weight of a blow 50 to 70; Shake 50 to 30'], ['less music more sounds', 'free', 'Music 6 to 4; Sounds 8 to 10'],
    ['music louder, everything else quieter', 'free', 'Music 6 to 8; Sounds 8 to 6'], ['no sounds but music', 'free', 'Sounds 8 to 0'], ['jump 80 speed 20', 'free', 'Jump 50 to 80; Speed 50 to 20'],
    ['jump 80 speed 20 shake 0', 'free', 'Jump 50 to 80; Speed 50 to 20; Shake 50 to 0'], ['speed 40 60', 'ask', 'Speed 50 to 40'], ['night 5', 'ask', 'Morning to Night'],
    ['3 foes 5 coins', 'free', 'Foes 1 to 3; Coins 10 to 5'], ['five coins two foes', 'free', 'Foes 1 to 2; Coins 10 to 5'],
    ['3 foes 3 coins 3 spikes', 'free', 'Foes 1 to 3; Coins 10 to 3; Spikes 0 to 3'], ['foes=0;coins=20', 'free', 'Foes 1 to 0; Coins 10 to 20'], ['speed*2', 'free', 'Speed 50 to 100'],
    ['no foes no coins', 'free', 'Foes 1 to 0; Coins 10 to 0'], ['no foes and spikes', 'free', 'Foes 1 to 0'], ['no coins and foes', 'free', 'Foes 1 to 0; Coins 10 to 0'],
    ['less foes and coins', 'free', 'Foes 1 to 0; Coins 10 to 4'], ['more foes and coins', 'free', 'Foes 1 to 3; Coins 10 to 16'],
    ['remove the foes and the coins', 'free', 'Foes 1 to 0; Coins 10 to 0'], ['double the foes and coins', 'free', 'Foes 1 to 2; Coins 10 to 20'],
    ['one more foe and coin', 'free', 'Foes 1 to 2; Coins 10 to 11'], ['2 more foes and 3 more coins', 'free', 'Foes 1 to 3; Coins 10 to 13'],
    ['no foes or coins', 'free', 'Foes 1 to 0; Coins 10 to 0'], ['less coins but more foes', 'free', 'Foes 1 to 3; Coins 10 to 4'], ['too few coins', 'free', 'Coins 10 to 16'],
    ['to few coins', 'free', 'Coins 10 to 16'], ['not enough foes', 'free', 'Foes 1 to 3'], ['too many foes', 'free', 'Foes 1 to 0'], ['way too many coins', 'free', 'Coins 10 to 4'],
    ['few coins', 'ask', ''], ['only coins', 'ask', ''], ['only 3 coins', 'free', 'Coins 10 to 3'], ['coins at the start', 'ask', ''], ['five foes at the light', 'ask', 'Foes 1 to 5'],
    ['delete the foe by the light', 'ask', 'Foes 1 to 0'], ['more coins near the start', 'ask', 'Coins 10 to 16'], ['more foes on the left', 'ask', 'Foes 1 to 3'],
    ['3 coins on the bridge', 'ask', ''], ['foes behind the light', 'ask', ''], ['coins that run away', 'ask', ''], ['a foe that shoots', 'big', ''], ['more foes than coins', 'ask', 'Foes 1 to 3'],
    ['as many coins as foes', 'ask', ''], ['red frog blue apron', 'free', 'Skin: red now; Apron and pencil: sky blue now'],
    ['red coat blue scarf', 'free', 'Skin: red now; Apron and pencil: sky blue now'], ['frog red apron blue', 'free', 'Skin: red now; Apron and pencil: sky blue now'],
    ['blue froggy red skarf', 'free', 'Skin: sky blue now; Apron and pencil: red now'], ['green frog green apron', 'free', 'Skin: leaf green now; Apron and pencil: leaf green now'],
    ['a red and blue frog', 'ask', 'Skin: sky blue now'], ['make him red and blue', 'ask', 'Skin: red now'], ['a red light and a green frog', 'ask', 'Skin: leaf green now'],
    ['blue light at night', 'ask', 'Morning to Night'], ['make it darker but not night', 'free', 'Morning to Evening'], ['dark but not night', 'free', 'Morning to Evening'],
    ['brighter but not noon', 'answer', ''], ['night but no mist', 'ask', 'Morning to Night'], ['make it night and make it day', 'ask', 'Morning to Noon'], ['night and day', 'ask', 'Morning to Noon'],
    ['not night but evening', 'free', 'Morning to Evening'], ['make it night then day', 'ask', 'Morning to Noon'], ['the foes should hit harder', 'big', ''],
    ['the hero should hit harder and the foes less', 'ask', 'Weight of a blow 50 to 70'], ['hit the foes harder', 'free', 'Weight of a blow 50 to 70'], ['slower foes', 'big', ''],
    ['slow jump', 'ask', ''], ['box jump', 'ask', ''], ['jump on foes', 'ask', ''], ['i want to kill foes', 'answer', ''], ['kill the foes', 'free', 'Foes 1 to 0'],
    ['no jump', 'free', 'Jump 50 to 0'], ['stop jumping', 'free', 'Jump 50 to 0'], ['stop jumping so high', 'free', 'Jump 50 to 30'], ['he shouldn\'t jump', 'answer', ''],
    ['he shouldnt run so fast', 'free', 'Speed 50 to 30'], ['SUPER FAST pls', 'free', 'Speed 50 to 85'], ['super high jump', 'free', 'Jump 50 to 85'], ['mega jump', 'free', 'Jump 50 to 85'],
    ['super easy', 'free', 'Foes 1 to 0'], ['stop shaking', 'free', 'Shake 50 to 0'], ['stop the music', 'free', 'Tune: No tune'], ['mute', 'free', 'Tune: No tune; Sounds 8 to 0'],
    ['mute the sounds', 'free', 'Sounds 8 to 0'], ['music only', 'free', 'Sounds 8 to 0'], ['silence', 'free', 'Tune: No tune; Sounds 8 to 0'], ['i hate this musik', 'free', 'Tune: Moonlit pond'],
    ['no noise', 'free', 'Sounds 8 to 0'], ['coin sound like a bell and louder', 'ask', 'Sound: Coin'], ['hello', 'answer', ''], ['hi remi', 'answer', ''], ['thanks!', 'answer', ''],
    ['thx remi', 'answer', ''], ['ok', 'answer', ''], ['lol', 'answer', ''], ['yes please', 'answer', ''], ['you are great', 'answer', ''], ['...', 'answer', ''], ['help', 'answer', ''],
    ['reset', 'answer', ''], ['start over', 'answer', ''], ['good night', 'answer', ''], ['hello can you make it night', 'free', 'Morning to Night'],
    ['hey remi make it night please thank you so much', 'free', 'Morning to Night'], ['make it night thx', 'free', 'Morning to Night'], ['thanks, make it night', 'free', 'Morning to Night'],
    ['nice, now faster', 'free', 'Speed 50 to 70'], ['make it easier for a 4 year old', 'free', 'Foes 1 to 0'], ['easy for my little brother', 'free', 'Foes 1 to 0'],
    ['for my 6 year old son: no foes', 'free', 'Foes 1 to 0'], ['she is 4, make it slower', 'free', 'Speed 50 to 30'], ['call it Emma and make it pink', 'ask', 'Name: Emma'],
    ['call it Emma and make it night', 'free', 'Name: Emma; Morning to Night'], ['call it Zoe and make it glitter', 'ask', 'Name: Zoe'],
    ['call it Emma make it night', 'free', 'Name: Emma; Morning to Night'], ['call it Zoe please', 'free', 'Name: Zoe'], ['call it Zoe thanks', 'free', 'Name: Zoe'],
    ['call it Thanks', 'free', 'Name: Thanks'], ['call it Night and Day', 'free', 'Name: Night and Day'],
    ['call it "Max and Moritz" and make it night', 'free', 'Name: Max and Moritz; Morning to Night'], ['make him green and call him Bob', 'free', 'Skin: leaf green now'],
    ['call him Bob and remove the foes', 'free', 'Foes 1 to 0'], ['from night to day', 'free', 'Morning to Noon'], ['half the coins', 'free', 'Coins 10 to 5'], ['dig a hole here', 'ask', ''],
    ['put 3 coins at the start', 'ask', 'Coins 10 to 13'], ['super fast and super high jump', 'free', 'Jump 50 to 85; Speed 50 to 85'],
    ['please make it night and take away all the spikes', 'free', 'Morning to Night'], ['no spikes less coins and call it Moss', 'free', 'Name: Moss; Coins 10 to 4'],
    ['hte wrold purple', 'ask', 'Mist to Lilac'], ['coins coins coins', 'free', 'Coins 10 to 16'],
    ['silver armour', 'ask', 'Skin: snow now'], ['make his feather gold', 'ask', 'Apron and pencil: gold now'], ['a knight in red armour', 'free', 'Remi to Tin; Armour: red now'],
    ['foes and coins less', 'free', 'Foes 1 to 0; Coins 10 to 4'], ['coins more foes less', 'free', 'Foes 1 to 0; Coins 10 to 16'], ['faster music slower hero', 'free', 'Speed 50 to 30'],
    ['music without sounds', 'free', 'Sounds 8 to 0'], ['foes every 10 blocks', 'ask', ''], ['2 jumps', 'ask', ''], ['20 jump', 'free', 'Jump 50 to 20'], ['jump twice', 'ask', ''], ['jump twice as high', 'free', 'Jump 50 to 100'], ['slower hero and foes', 'free', 'Speed 50 to 30'],
    ['remove 3 coins and a foe', 'free', 'Foes 1 to 0; Coins 10 to 7'], ['music quieter and slower', 'free', 'Tune: Moonlit pond; Music 6 to 4'], ['more foes less often', 'ask', ''], ['dark hero', 'ask', ''], ['hard jump', 'ask', ''],
    ['20% more coins', 'ask', 'Coins 10 to 16'], ['apron skin red', 'ask', ''], ['remove the foes add 5 coins', 'free', 'Foes 1 to 0; Coins 10 to 15'], ['it is too dark and too hard', 'free', 'Morning to Noon; Foes 1 to 0']
  ],
  // the same room in Dutch
  nl: [
    ['meer springen minder snelheid', 'free', 'Jump 50 to 70; Speed 50 to 30'], ['minder vijanden en munten', 'free', 'Foes 1 to 0; Coins 10 to 4'], ['te weinig munten', 'free', 'Coins 10 to 16'],
    ['rode kikker blauwe schort', 'free', 'Skin: red now; Apron and pencil: sky blue now'], ['makkelijker voor mijn broertje', 'free', 'Foes 1 to 0'],
    ['3 vijanden bij het licht', 'ask', 'Foes 1 to 3'], ['geef hem een rode sjaal en maak het nacht', 'free', 'Apron and pencil: red now; Morning to Night'], ['bedankt', 'answer', '']
  ],
  // in German
  de: [
    ['schneller laufen höher springen', 'free', 'Jump 50 to 70; Speed 50 to 70'], ['weniger Gegner mehr Münzen', 'free', 'Foes 1 to 0; Coins 10 to 16'],
    ['keine Gegner und Münzen', 'free', 'Foes 1 to 0; Coins 10 to 0'], ['zu wenige Münzen', 'free', 'Coins 10 to 16'], ['einen roten Schal bitte', 'free', 'Apron and pencil: red now'],
    ['danke schön', 'answer', ''], ['Musik aus', 'free', 'Tune: No tune'], ['einfacher für meinen Bruder', 'free', 'Foes 1 to 0']
  ],
  // in Spanish
  es: [
    ['más enemigos y monedas', 'free', 'Foes 1 to 3; Coins 10 to 16'], ['sin enemigos ni monedas', 'free', 'Foes 1 to 0; Coins 10 to 0'], ['que salte más alto', 'free', 'Jump 50 to 70'],
    ['una rana roja', 'free', 'Skin: red now'], ['quiero una bufanda azul', 'free', 'Apron and pencil: sky blue now'], ['gracias', 'answer', ''], ['más fácil para mi hermano', 'free', 'Foes 1 to 0']
  ],
  // in French
  fr: [
    ['plus de pièces moins d\'ennemis', 'free', 'Foes 1 to 0; Coins 10 to 16'], ['moins de bruit', 'free', 'Sounds 8 to 6'], ['arrête la musique', 'free', 'Tune: No tune'],
    ['une écharpe bleue', 'free', 'Apron and pencil: sky blue now'], ['fais la nuit s\'il te plaît', 'free', 'Morning to Night'], ['merci beaucoup', 'answer', ''],
    ['saute plus haut', 'free', 'Jump 50 to 70'], ['plus facile pour mon frère', 'free', 'Foes 1 to 0']
  ],
  // the road of the endless run
  run: [
    ['easier', 'free', 'Foes 50 to 25; Spikes 50 to 25; Holes 50 to 25'], ['harder', 'free', 'Foes 50 to 75; Spikes 50 to 75; Holes 50 to 75'],
    ['too hard', 'free', 'Foes 50 to 25; Spikes 50 to 25; Holes 50 to 25'], ['too easy', 'free', 'Foes 50 to 75; Spikes 50 to 75; Holes 50 to 75'], ['too few boxes', 'free', 'Boxes 50 to 75'],
    ['too many holes', 'free', 'Holes 50 to 25'], ['not enough coins', 'free', 'Coins 50 to 75'], ['no holes and spikes', 'free', 'Spikes 50 to 0; Holes 50 to 0'],
    ['less foes and boxes', 'free', 'Foes 50 to 25; Boxes 50 to 25'], ['less holes more boxes', 'free', 'Boxes 50 to 75; Holes 50 to 25'], ['half the foes', 'free', 'Foes 50 to 25'],
    ['coins 80 foes 20', 'free', 'Foes 50 to 20; Coins 50 to 80'], ['20 foes', 'answer', ''], ['3 foes', 'answer', ''], ['faster and 3 coins', 'ask', 'Speed 50 to 70'],
    ['slower and easier', 'free', 'Foes 50 to 25; Spikes 50 to 25; Holes 50 to 25; Speed 50 to 30'], ['back to a room and 3 foes', 'free', 'Kind of game: Find the light'],
    ['more jump less speed', 'free', 'Jump 50 to 70; Speed 50 to 30'], ['coins on the boxes', 'ask', ''], ['bigger holes', 'ask', ''],
    ['foes and holes less', 'free', 'Foes 50 to 25; Holes 50 to 25'], ['no more than 3 foes', 'answer', ''], ['10 coins', 'answer', ''], ['holes 0', 'free', 'Holes 50 to 0']
  ],
  // the roofs of Run and shoot
  gun: [
    ['boss shoots slower', 'free', 'Speed of their sparks 50 to 30'], ['foes shoot faster', 'free', 'Speed of their sparks 50 to 70'],
    ['the foes should shoot slower', 'free', 'Speed of their sparks 50 to 30'], ['slower bullets from the enemies', 'free', 'Speed of their sparks 50 to 30'], ['foes shoot less', 'big', ''],
    ['less bullets from foes', 'ask', ''], ['foes shoot less and i shoot more', 'free', 'How fast he shoots 50 to 70'], ['the big one should shoot less', 'ask', ''],
    ['shoot less', 'free', 'How fast he shoots 50 to 30'], ['shoot more', 'free', 'How fast he shoots 50 to 70'], ['shoot the foes faster', 'free', 'How fast he shoots 50 to 70'],
    ['shoot faster than the foes', 'free', 'How fast he shoots 50 to 70'], ['rapid fire', 'free', 'How fast he shoots 50 to 70'], ['machine gun', 'free', 'How fast he shoots 50 to 70'],
    ['fire rate 100', 'free', 'How fast he shoots 50 to 100'], ['rate 80', 'free', 'How fast he shoots 50 to 80'], ['recoil 0', 'free', 'Kick of the gun 50 to 0'],
    ['recoil 20 rate 80', 'free', 'How fast he shoots 50 to 80; Kick of the gun 50 to 20'], ['sparks speed 20', 'free', 'Speed of their sparks 50 to 20'],
    ['no recoil and sparks', 'ask', 'Kick of the gun 50 to 0'], ['more jump less recoil', 'free', 'Kick of the gun 50 to 30; Jump 50 to 70'],
    ['no foes', 'free', 'Foes 3 to 0; Flyers 2 to 0; Stoves 1 to 0'], ['kill all enemies', 'free', 'Foes 3 to 0; Flyers 2 to 0; Stoves 1 to 0'],
    ['no enemies only boss', 'free', 'Foes 3 to 0; Flyers 2 to 0; Stoves 1 to 0'], ['only the boss', 'free', 'Foes 3 to 0; Flyers 2 to 0; Stoves 1 to 0'], ['only foes', 'ask', ''],
    ['no flyers and stoves', 'free', 'Flyers 2 to 0; Stoves 1 to 0'], ['less foes and flyers', 'free', 'Foes 3 to 1; Flyers 2 to 1'], ['3 flyers 2 stoves', 'free', 'Flyers 2 to 3; Stoves 1 to 2'],
    ['boss before the light', 'ask', ''], ['no boss', 'free', 'The big one: gone'], ['louder gun', 'answer', ''], ['quieter shots', 'answer', ''], ['red gun', 'ask', ''],
    ['their sparks slower', 'ask', 'Speed of their sparks 50 to 30'], ['speed of the sparks 80', 'free', 'Speed of their sparks 50 to 80'], ['boss power 20', 'ask', 'The big one 50 to 20'],
    ['all foes gone', 'ask', ''],
    ['they shoot too fast', 'free', 'Speed of their sparks 50 to 30'], ['shoot higher', 'ask', ''], ['foes 3 flyers 0 stoves 0', 'free', 'Flyers 2 to 0; Stoves 1 to 0'], ['no foes and no boss', 'free', 'Foes 3 to 0; Flyers 2 to 0; Stoves 1 to 0; The big one: gone'],
    ['stronger gun less recoil', 'free', 'Weight of a shot 50 to 70; Kick of the gun 50 to 30'], ['only 2 flyers', 'answer', ''], ['no kick', 'free', 'Kick of the gun 50 to 0'], ['shoot less often', 'free', 'How fast he shoots 50 to 30']
  ]
};

for (const [kind, list] of Object.entries(SAID)) test('what is named is done, or it is not called whole: ' + kind, () => {
  const now = game(kind), bad = [];
  for (const [text, way, line] of list) {
    const how = { gun: kind === 'gun' }, s = H.sort(text, now, how), a = wish(text, now, how), did = lines(now, C.change(now, a.changes));
    if (s.way !== way) bad.push(text + ': goes to ' + s.way + ', not ' + way);
    if (did !== line) bad.push(text + ': ' + (did || 'nothing') + ', not ' + (line || 'nothing'));
    if (s.way === 'free' && lines(now, s.game) !== line) bad.push(text + ': the box and the line below the game do not do the same');
    if (!a.says) bad.push(text + ': no word');
    if (/undefined|null|[\u2013\u2014]/.test(a.says)) bad.push(text + ': ' + a.says);
  }
  assert.deepStrictEqual(bad, []);
});

test('there are enough of them', () => { const all = Object.values(SAID).flat(); assert.ok(new Set(all.map((l) => l[0])).size >= 120, String(all.length)); });

test('he says nothing about what did not change', () => {
  const says = (t, now = first) => wish(t, now, {}).says;
  assert.doesNotMatch(says('make it night and make it day'), /Night it is/); assert.match(says('make it night and make it day'), /High noon it is\. Both at once I can not\./);
  for (const t of ['20 foes', '3 foes', 'faster and 3 coins']) assert.doesNotMatch(says(t, run), /That (makes|leaves)|where there was room/, t);
  assert.doesNotMatch(says('coins that run away'), /Quick feet/); assert.doesNotMatch(says('jump on foes'), /jumps higher/); assert.doesNotMatch(says('the hero should hit harder and the foes less'), /foes are gone/);
  assert.match(says('five foes at the light'), /That makes 5 foes\. "at the light" I can not choose\. In Room you put things where you like\./);
  assert.match(says('no foes', gun), /All foes are gone\. Only the big one still sleeps/); assert.match(says('no noise'), /The tune plays on/);
  assert.match(says('10 coins', run), /no room to draw/); assert.match(says('only 2 flyers', gun), /There are 2 flyers already/); assert.doesNotMatch(says('no foes and no boss', gun), /still sleeps/);
  assert.match(says('"more of coins"'), /coins/); assert.match(says('plus de pi\u00e8ces'), /^"more coins": /);
});

test('back in a room the foes that were asked for stand there', () => {
  const g = C.change(run, wish('back to a room and 3 foes', run, {}).changes); assert.strictEqual(g.kind, undefined); assert.strictEqual(page('room.js').count(g.room, 'f'), 3);
});

test('two lines in the box: the same rule over both of them', () => {
  const sort = (t) => H.sort(t, first, {});
  assert.strictEqual(sort('make it night\nmake it day').way, 'ask'); assert.strictEqual(sort('faster\nslower').way, 'ask');
  assert.strictEqual(sort('faster\nmuch faster').way, 'free'); assert.strictEqual(sort('thanks!\nok').way, 'answer');
  const s = sort('make it night\njump higher\nthanks!'); assert.ok(s.way === 'free' && lines(first, s.game) === 'Morning to Night; Jump 50 to 70', JSON.stringify(s.way));
});

test('a new thing or dial that nobody has a line for is never hidden: every place in the game shows up in changed()', () => {
  const N = page('named.js'), to = C.change(first, { feel: { jump: 80 }, world: { time: 'night' }, hero: { main: 'red' }, sound: { loud: 2 }, name: 'Moss' });
  assert.deepStrictEqual(N.changed(first, to), { 'feel.jump': 1, 'world.time': 1, 'hero.main': 1, 'sound.loud': -1, name: 1 }); assert.deepStrictEqual(N.changed(first, first), {});
  assert.deepStrictEqual(Object.keys(N.changed(first, C.change(first, wish('2 more foes', first).changes))), ['count.f']);
  assert.deepStrictEqual(N.changed({ foes: { speed: 50 } }, { foes: { speed: 20 } }), { 'foes.speed': -1 });                      // settings that this page does not have yet
});
