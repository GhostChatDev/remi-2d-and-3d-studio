// What somebody says exactly: a number is that number, "the foes" are not the hero, and what came of it stands below his words.
const { test } = require('node:test');
const assert = require('node:assert');
const C = require('../page/choices.js'), X = require('../page/exact.js'), W = require('../page/words.js'), R = require('../page/room.js'), wish = require('../page/wish.js');
const now = C.first(), after = (t, from = now) => C.change(from, wish(t, from).changes), same = (t, from = now) => assert.deepStrictEqual(after(t, from), from, t + ' -> ' + wish(t, from).says);
const count = (g, sign) => R.count(g.room, sign), px = (g) => C.numbers(g.feel), near = (a, b, by, t) => assert.ok(Math.abs(a - b) <= by, `${t}: ${a}, wanted ${b}`);

test('a number behind a dial is that number, and nothing else moves', () => {
  const all = { jump: { 20: ['jump 20', 'jump to 20', 'set the jump to 20', 'jump = 20', 'Jump: 20', 'make the jump 20', 'jump height 20', '20 jump', 'I want jump 20 please', 'jump 20%'], 100: ['maximum jump', 'jump as high as possible', 'jump 100'], 0: ['jump 0', 'minimum jump'] },
    speed: { 70: ['speed 70%', 'speed 70', 'set the speed to 70', 'speed at 70', 'run speed 70', 'put the speed on 70'], 100: ['max speed', 'full speed', 'as fast as possible'], 0: ['slowest speed'] },
    air: { 30: ['air 30', 'gravity 30', 'in the air 30'] }, blow: { 90: ['blow 90', 'weight of a blow 90', 'hit strength 90', 'blows: 90'] }, shake: { 0: ['shake 0', 'screen shake 0%'], 30: ['shake 30', 'screen shake at 30'] } };
  for (const [key, to] of Object.entries(all)) for (const [n, words] of Object.entries(to)) for (const t of words) assert.deepStrictEqual(after(t), C.change(now, { feel: { [key]: +n } }), t + ' -> ' + wish(t, now).says);
  for (const [t, sound] of [['music 3', { music: 3 }], ['set the music to 3', { music: 3 }], ['music 30%', { music: 3 }], ['volume 20%', { music: 2, loud: 2 }], ['volume 5', { music: 5, loud: 5 }], ['sounds 4', { loud: 4 }], ['sound effects 50%', { loud: 5 }], ['music 0', { music: 0 }], ['full volume', { music: 10, loud: 10 }], ['music to the maximum', { music: 10 }]])
    assert.deepStrictEqual(after(t), C.change(now, { sound }), t + ' -> ' + wish(t, now).says);
  assert.match(wish('jump 20', now).says, /^20 now, 4\.4 blocks high/); assert.match(wish('jump 50', now).says, /50 already/);
});

test('blocks and pixels are heard too, and he says where the end is', () => {
  for (const [t, high] of [['jump 4 blocks', 96], ['jump 7 tiles high', 168], ['he should jump 5 blocks high', 120], ['jump 150 px', 150]]) near(px(after(t)).jump_height, high, 1.1, t);
  assert.strictEqual(after('jump 20 blocks').feel.jump, 100); assert.match(wish('jump 20 blocks', now).says, /8 blocks/); assert.strictEqual(after('jump 1 block').feel.jump, 0); assert.match(wish('jump 1 block', now).says, /3\.5 blocks/);
  assert.strictEqual(after('speed 1000').feel.speed, 100); assert.match(wish('speed 1000', now).says, /100 is the most/); assert.strictEqual(after('music 50').sound.music, 10); assert.match(wish('music 50', now).says, /10 is the most/);
});

test('more or less by a number: points without a percent sign, real height and speed with one', () => {
  for (const [t, key, to] of [['speed +10', 'speed', 60], ['speed -10', 'speed', 40], ['increase speed by 10', 'speed', 60], ['reduce the jump by 10', 'jump', 40], ['jump 10 higher', 'jump', 60], ['10 faster', 'speed', 60], ['10 more speed', 'speed', 60], ['add 10 to the speed', 'speed', 60], ['5 less shake', 'shake', 45], ['twice as fast', 'speed', 100], ['half as fast', 'speed', 0]]) assert.deepStrictEqual(after(t), C.change(now, { feel: { [key]: to } }), t + ' -> ' + wish(t, now).says);
  for (const [t, name, by] of [['10% higher', 'jump_height', 1.1], ['jump 10% higher', 'jump_height', 1.1], ['20 percent faster', 'run_speed', 1.2], ['20% slower', 'run_speed', 0.8], ['lower the jump by 15%', 'jump_height', 0.85], ['hit 50% harder', 'BLOW', 1.5], ['30% less shake', 'SHAKE', 0.7]]) near(px(after(t))[name] / px(now)[name], by, 0.012, t);
  for (const [t, sound] of [['turn the music down by 2', { music: 4 }], ['music 2 louder', { music: 8 }], ['20% louder', { music: 7, loud: 10 }], ['music 50% quieter', { music: 3 }], ['music +1', { music: 7 }]]) assert.deepStrictEqual(after(t), C.change(now, { sound }), t + ' -> ' + wish(t, now).says);
  assert.deepStrictEqual(after('normal speed', after('speed 80')), now); assert.deepStrictEqual(after('reset the jump', after('jump 80')), now);
});

test('so many foes, coins and spikes as were said: "only" sets, "more" adds, "less" takes', () => {
  const hall = R.more(R.empty(), 'o', 10), five = C.change(now, { room: R.more(hall, 'f', 5) }); assert.strictEqual(count(five, 'f'), 5); assert.strictEqual(count(five, 'o'), 10);
  const foes = (n, from, ...words) => words.forEach((t) => assert.strictEqual(count(after(t, from), 'f'), n, t + ' -> ' + wish(t, from).says)), coins = (n, ...words) => words.forEach((t) => assert.strictEqual(count(after(t, five), 'o'), n, t + ' -> ' + wish(t, five).says));
  foes(3, five, 'only 3 foes', '3 foes', 'three enemies', 'I want 3 foes', 'foes 3', 'foes: 3', 'set the foes to 3', 'just three foes', 'at most 3 foes', 'no more than 3 foes', 'max 3 foes', 'remove 2 foes', 'two foes less', '2 fewer foes', 'take away 2 of the foes');
  foes(8, five, '3 more foes', 'add 3 foes', 'add three foes', 'give me 3 more enemies', 'three extra foes', 'at least 8 foes'); foes(6, five, 'one more foe', 'add a foe', 'another foe', 'another enemy please'); foes(4, five, 'one foe less', 'remove a foe', 'one less foe'); foes(5, five, 'at most 7 foes', 'at least 2 foes'); foes(3, five, 'half the foes'); foes(10, five, 'twice as many foes', 'double the foes');
  foes(0, five, 'no foes', 'remove all foes', 'remove the foes', '0 foes'); foes(12, five, '50 foes'); assert.match(wish('50 foes', five).says, /12/); coins(20, '20 coins', 'only 20 coins', '10 more coins', 'twice as many coins'); coins(5, '5 coins', 'only five coins', 'half the coins', '5 fewer coins');
  assert.ok(count(after('add 3 spikes'), '^') === 3 && count(after('more foes'), 'f') > 1 && count(after('too many foes', five), 'f') < 5); assert.match(wish('only 5 foes', five).says, /already/);
});

test('a foe, a coin or a spike that shall be different: nothing changes, he says so and has something near', () => {
  const foes = ['make the foes slower', 'slower foes', 'foes slower', 'slow down the enemies', 'slow the foes down', 'speed up the enemies', 'enemies hit harder', 'stronger enemies', 'less heavy foes', 'the foes are too fast', 'the foes are too strong', 'the foes are too hard', 'make the monsters bigger', 'weaker foes', 'foes should be faster', 'make the bad guys run faster', 'give the foes more health',
    'foes with more health', 'red foes', 'make the foes blue', 'foe speed 20', 'the speed of the foes', 'foes jump higher', 'foes 20% slower', 'foes 50% stronger', 'the enemies move too slow', 'add a big foe', 'foes with 5 health', 'easier foes', 'let the foes hit less hard', 'the monsters should look scary'], things = ['bigger coins', 'make the coins bigger', 'smaller spikes', 'spikes less dangerous', 'the coins should be red', 'make the spikes sharper'];
  for (const t of [...foes, ...things]) { same(t); const a = wish(t, now); assert.match(a.says, foes.includes(t) ? /foes?\b/i : /coins?|spikes?/i, t); assert.match(a.says, /can't/, t + ' -> ' + a.says); assert.ok(a.offers.length > 0, t); assert.ok(a.order, t + ': a builder can do it'); }
  assert.deepStrictEqual(wish('make the foes slower', now).offers.map((o) => o.label), ['One foe less', 'A faster hero']);
  const both = wish('make the foes slower and the hero faster', now); assert.ok(after('make the foes slower and the hero faster').feel.speed > 50); assert.match(both.says, /can't/);
});

test('numbers in four other languages and beside typing mistakes', () => {
  for (const [t, part] of [['nur 3 Gegner', 3], ['alleen drie vijanden', 3], ['solo 3 enemigos', 3], ['seulement trois ennemis', 3]]) assert.strictEqual(count(after(t), 'f'), part, t + ' -> ' + wish(t, now).says);
  for (const t of ['snelheid 70', 'Geschwindigkeit 70', 'velocidad 70', 'vitesse 70', 'speeed 70%', 'speeeeed 70']) assert.strictEqual(after(t).feel.speed, 70, t + ' -> ' + wish(t, now).says);
  for (const [t, jump] of [['spring 20', 20], ['jumpp 20', 20], ['20% hihger', after('20% higher').feel.jump], ['jumpp +10', 60], ['jumpp -10', 40]]) assert.strictEqual(after(t).feel.jump, jump, t + ' -> ' + wish(t, now).says);
  assert.strictEqual(after('spring').world.mood, 'meadow'); assert.strictEqual(wish('Make it night, and call it Nine Bells', now).says.indexOf('"make'), -1);      // nothing was mended there, so nothing is read back
});

test('a question about a number gets the number', () => {
  for (const [t, says] of [['how high does he jump?', /^Jump is 50, 5\.8 blocks high/], ['how fast is he', /^Speed is 50, 14\.4 blocks a second/], ['what is the speed?', /^Speed is 50/], ["what's the jump height", /5\.8 blocks/], ['how loud is the music?', /^Music 6, sounds 8 of 10/], ['how many coins are there?', /^10 coins/], ['how many foes', /^1 foe in/], ['how hard are the blows', /^Weight of a blow is 50/]]) { const a = wish(t, now); assert.match(a.says, says, t); assert.strictEqual(a.order, undefined, t); assert.ok(a.offers.length, t); same(t); }
  for (const t of ['how do I jump', 'what is the jump button']) assert.match(wish(t, now).says, /space bar/, t);
});

test('the hero who does something to a foe is still the hero', () => {
  for (const t of ['hit the foes harder', 'he should hit the enemies harder', 'kill foes with harder blows']) assert.ok(after(t).feel.blow > 50, t + ' -> ' + wish(t, now).says);
  for (const t of ['make the hero faster than the foes', 'run faster than the enemies']) assert.ok(after(t).feel.speed > 50, t + ' -> ' + wish(t, now).says); assert.ok(after('jump higher over the spikes').feel.jump > 50); assert.ok(after('jump higher than the foes').feel.jump > 50);
  for (const t of ['add 3 spikes', 'more foes', 'more coins', 'too many foes']) assert.notDeepStrictEqual(after(t, after('4 foes')), after('4 foes'), t);
});

test('a number that he cannot use is named, never swallowed', () => {
  for (const t of ['make it night at 10', 'red hero 5']) { const a = wish(t, now); assert.ok(Object.keys(a.changes).length, t); assert.match(a.says, /\b(10|5)\b/, t); }
  for (const t of ['jump 20', 'only 3 foes', 'call it Level 7', '10% higher', 'music 3']) assert.doesNotMatch(wish(t, now).says, /don't know what/, t); same('collect 10 coins to win'); same('coins are worth 10 points'); same('kill 3 foes to open the light');
});

test('share is no shake, down is no dawn: everyday words are never bent into others', () => {
  assert.strictEqual(wish('share my game', now).tool, 'keep'); same('share my game');
  const words = `able account actor add after age agree ahead aim album alike allow almost amazing among angle angry ankle anyway apart appear april area arena arm army arrive art aside asleep attic august aunt auto autumn awake award aware awful axe bake band bank bare bark basic basket battle beach beam beat become begin begins bend best beyond bill bind birth bishop bitter blame blast blaze bleed bless blind blink block blocks blood bloom blow board boil bold bolt bonus border bored borrow bounce bounces bouncy bound brain brave
    breeze bright broke broken bronze brush bubble bubbles bucket buddy bump bumps bumpy burn burst busy buzz cabin cable calm candy captain careful cargo carpet carry catch cause ceiling cell center chalk chance change channel charge charm cheap check cheer cherry chief chill chimney chip chop chunk cider claim clap class claw clay clear clever click cliff climate close closer cloth clue coach coast collect combo comic common control copper copy core corner cost cotton cough course cousin cowboy crack craft crane crash crawl creature crisp crumb crush cry cut
    dairy dance danger dare dart date dawn dead deal death debt decide deck deep delay den dented desert detail dice diet different dig dim dinner dive divide dodge door dose double doubt dove down dozen draft drain drama draw dressed drift drill drip drown drum dry dull dumb dune during dusk dusty eager ear earn ease east easy echo edge effort elbow elf end ends enemy energy enjoy enter entire equal escape event evil exact exam exit expert extra fade fail faint fair faith false fame fancy fang far fast fate fault fear feast feather female fever few fiber fifteen fifty fight file fill film final fine
    fist fit fix flash flesh flight flip float flood flow fluid foam focus fog fold folk follow fool force forest forget forgive form forty found frame freedom freeze friendly frost frown frozen fuel fun fur fuse gain gallery gap garage gas gather gentle germ gesture giants glad glance glide glow glue goal gold golden goodbye gorgeous grace grade grain grand grave gravel gray greedy greet grey grid grill grin grip groan groom growl growth guest guide guilty gum gust habit hail hallway halt hammer handle hang happy harbor harm harvest hat hatch haunt hawk hay haze heal
    healthy heap heat hedge heel height helmet hero hero's hidden high higher hint hip hire history hit hobby hollow holy hood hop horror host hug human humble hurry hurt husband hut ideal idle image inch index inner insect instead iron item ivory jam jaw jealous jet jewel job jog journey judge jump jumps junior junk keen kettle key kick kidney kingdom knee kneel knife knight knock knot label lace ladder lamb lane lantern lap lash latch launch lava lawn layer lazy lead league lean leap leather ledge lend less lesson level levels lever library lid light lights limb lime limit limp link lip liquid liver lizard
    load loaf lobby local lock lodge log lonely loop loose lord loud lower loyal lumber lump lung magic maiden mail mammal manage maple march marble margin marine market marry marsh master match material maze meadow meal mean means measure medal medium melody member memory mercy mermaid mess message metal meter method mild mile mill mind miner minute mist mistake mix moat model modern moment monster mood moss moth motion mouse mud mug muscle museum mushroom mystery myth nail naked nap narrow nasty nature neat needle nephew nerve nest net news nickel night nod noodle noon normal north
    notice novel nurse nut oak obey object odd offer office oil older olive onion opal orbit orchard order organ other otter ounce outer oven owl oxygen pace pack paddle pain palace pale palm panic parade parent parrot partner passage paste patch path patient pattern paw pay peach peak pearl pedal peel peg pencil penny perfect pet petal pilgrim pill pillar pillow pin pinch pine pink pint pit pitch pity plain planet plank plastic platform platforms plenty plot plow plug plum pocket poem poet pole polish polite pond pony popular porch porridge port pose post pot pound pour
    powder practice prank prayer prefer pride priest print private proud prove public puddle pulse pump punch pupil pure purple purse quack quality quarrel quarter quest quilt quit quite quiz radar radio raft rag rail raw ray reach react rear reason rebel recipe record reef refuse region regret relax remain remember remote rent repair repeat reply report rescue respect restart result return reward rhyme rhythm rib ribbon riddle rifle rim rinse ripe rise risk rival rob robe rod roll root rough route row royal rub rubber ruby rude rug ruin ruler rumble rural rush rust sack sacred
    sad saddle safe safety saint sake sale salmon salt salute sample sandal sandwich satin saucer scale scar scare scarf scene scent scold scoop scout scrap scratch scream script sea seal search season secret sell sense sentence serious serve settle sew shade shadow shadows shaft shake shall shallow shame share shave shed sheet shelf shelter sherpa shift shiver shock shoot shore shout shove shovel shower shrimp shrink shut shy sick sight signal silence silk silver similar sink sip six sixty skill skip sky slam slap slave sled sleepy sleeve slice slide slight slim sling slope slot slow
    smash smooth snap sneak sneeze sniff snore soak soar sober soda sofa soil soldier solid solve sore sorry sort soul source south spare spark sparkle sparrow spear special spell spend sphere spice spike spill spin spiral spirit spit splash split spoil spot spray spread spring spy stable stack staff stage stain stake stalk stamp starve state statue steak steam steel steep steer stem stew stiff sting stir stitch stock stomach stool storage stove straw stream stretch strict strike strip stripe stripes stroke stroll student study stuff stump style submarine sudden suffer suit suitcase supper support
    surf surface swallow swan swap swarm sway swear sweat sweep swell swept swift swing switch sword symbol syrup system tag tale tame tangle tap tape target task taxi tea tear tease temple ten tennis tent terrible test text thanks thick thief thin third thirsty thorn thorns thousand thread threat thrill throat thumb thunder tide tidy tie tight tile timber tin tip tissue title toad toe tone tongue tool top torch torn tornado total tough tour towel trade trail trailer tramp trash travel tray tread treat tremble trial tribe trot trouble trousers trumpet trunk truth try tube tulip tune tunnel
    turkey turnip twelve twenty twist type ugly umbrella uncle understand unhappy unit unite universe update upper upset urge useful usual vacation valley value vampire van vanish vase vast vegetable vehicle veil vein velvet venom verse vest victory view vine violin viper virus visible vital vivid volcano volume vote vow voyage wade wagon waist wake wallet walnut wander war warn warrior wasp waste watcher wax weak wealth weapon weary weather weave wedding weed weigh weight weird welcome whip whisper whistle wicked width wig win wipe wire wisdom wise witness wizard wonder wool worm worry worse worth wound wrap wreck wrist yawn yell yolk zone
    blame blaze block blocks blank blur blown brow creak whine sliver violent dare dart darn dork down drawn ease east essay feast fist fever file fare firm friendly fiend gray greet greed greek grasp gross grabs guide glade harbor harm hare herb herd heron hooked jingle juggle larva lover loser loner loader
    mint mast moist midst minty musty modes moles moved movies neon noun pinch pine ping pint punk plum plumb played players prayer remote removed ransom root ruining sake scar scare scars shade shame share shares shared sharing shaping shave shaving shower slot slop slowly spice spices spine spire spite spoke spokes spied sped sprint
    stake stamp stare stays stow stranger strangers stride stripe stroke strive strung swap sworn tease tens trams trays trips tramps unto weigh attach dagger dancer dessert dreams fasten fatter foster foxes coil coils heaven`.split(/\s+/);
  const bent = [...new Set(words)].filter((w) => { const h = W.hear(w, true); return h && h !== w; }); assert.deepStrictEqual(bent.map((w) => w + ' became ' + W.hear(w, true)), [], bent.join(' '));
});

test('what came of it, in a few words', () => {
  for (const [t, line] of [['jump 20', 'Jump 50 to 20'], ['make it night', 'Morning to Night'], ['only 3 foes', 'Foes 1 to 3'], ['20 coins', 'Coins 10 to 20'], ['music 3', 'Music 6 to 3'], ['call it Moss Bell', 'Name: Moss Bell'], ['play as tin', 'Remi to Tin'], ['volume 5', 'Music 6 to 5, Sounds 8 to 5'], ['speed 30 and jump 70', 'Jump 50 to 70, Speed 50 to 30']]) assert.strictEqual(X.receipt(now, after(t)), line, t);
  assert.strictEqual(X.receipt(now, now), ''); assert.strictEqual(X.receipt(now, after('red hero')), 'Skin: red now'); assert.strictEqual(X.receipt(after('red hero'), now), 'Skin: as painted again'); assert.strictEqual(X.receipt(after('red hero'), after('green hero')), 'Skin red to leaf green'); assert.match(X.receipt(now, C.change(now, { room: R.empty() })), /^Room/); assert.strictEqual(X.receipt(now, C.change(now, { noises: { coin: { kind: 'bell' } } })), 'Sound: Coin');
  const much = X.receipt(now, C.change(now, C.all.starts.hall.game)); assert.ok(much.length < 90, much); assert.match(much, /and \d+ more$/);
});

// --- what a bug scan before the merge into Ghost Chat found: he praised the opposite, dropped a half, or sent people to the builders for what he has himself ---

const fields = (g) => ({ jump: g.feel.jump - 50, speed: g.feel.speed - 50, air: g.feel.air - 50, blow: g.feel.blow - 50, foes: count(g, 'f') - 1, coins: count(g, 'o') - 10, spikes: count(g, '^'), music: g.sound.music - 6, loud: g.sound.loud - 8 });
/** Only these dials moved, each in this direction. */
const only = (t, want, from = now) => { const f = fields(after(t, from)), b = fields(from); for (const k of Object.keys(f)) assert.strictEqual(Math.sign(f[k] - b[k]), want[k] || 0, `${t}: ${k} ${b[k]} -> ${f[k]}, he says ${wish(t, from).says}`); };

test('low, small, short, decrease: less is less in every word for it', () => {
  for (const t of ['make him jump low', 'low jumps', 'small jumps', 'tiny jumps', 'make him jump really low', 'jump very low', 'make jumps shorter', 'make the jump small', 'short hops', 'salta muy bajo', 'decrease the jump']) only(t, { jump: -1 });
  for (const t of ['decrease speed', 'zero speed', 'halve the speed', 'low speed', 'decrease the speed a little']) only(t, { speed: -1 });
  for (const t of ['he falls too fast', 'make him fall slower', 'low gravity', 'less gravity', 'no gravity', 'zero gravity', 'he should fall slowly']) only(t, { air: -1 });
  for (const t of ['more gravity', 'high gravity', 'he falls too slow', 'make him fall faster']) only(t, { air: 1 });
  for (const t of ['decrease the volume', 'low volume', 'lower the volume']) { only(t, { music: -1, loud: -1 }); assert.strictEqual(after(t).sound.tune, now.sound.tune, t); }
  only('decrease the coins', { coins: -1 }); only('high jumps', { jump: 1 }); only('jump a little higher', { jump: 1 }); only('his jumps are too small', { jump: 1 }); only('the jump is tiny', { jump: 1 });
});

test('from A to B, A to B, B instead of A: it becomes B', () => {
  const night = C.change(now, { world: { time: 'night' } }), green = C.change(now, { hero: { main: 'leaf' } });
  for (const t of ['change night to day', 'make it day instead of night', 'turn the night into day', 'make it bright instead of dark', 'instead of night make it day', 'from night to day', 'switch from night to noon', 'day not night']) assert.strictEqual(after(t, night).world.time, 'noon', t + ' -> ' + wish(t, night).says);
  assert.strictEqual(after('change the night to morning', night).world.time, 'morning'); assert.strictEqual(after('change the forest to lava', after('forest')).world.mood, 'ember'); assert.strictEqual(after('make it night time instead of morning').world.time, 'night');
  for (const t of ['change his skin from green to red', 'make him red instead of green', 'turn the green skin into red', 'make him red not green']) assert.strictEqual(after(t, green).hero.main, 'red', t + ' -> ' + wish(t, green).says);
  for (const t of ['turn the frog into a knight', 'turn him into a knight', 'use the knight instead of the frog', 'switch from remi to tin', 'change the frog to a knight', 'make the frog a knight', 'i want the knight not the frog']) assert.strictEqual(after(t).hero.look, 'tin', t + ' -> ' + wish(t, now).says);
  const both = after('turn the blue frog into a red knight'); assert.deepStrictEqual([both.hero.look, both.hero.main], ['tin', 'red']); const knight = after('change the knight to blue', after('play as the knight')); assert.deepStrictEqual([knight.hero.look, knight.hero.main], ['tin', 'sky']);
  only('change jump from 50 to 20', { jump: -1 }); only('jump lower instead of higher', { jump: -1 });
});

test('too easy, very easy, is easy: harder, in every language', () => {
  for (const t of ['es muy fácil', "c'est très facile", 'het is te makkelijk', 'es ist zu leicht', 'es ist zu einfach', 'het is heel makkelijk']) only(t, { foes: 1 });
  for (const t of ['más fácil', 'plus facile', 'makkelijker', 'leichter']) only(t, { foes: -1 });
});

test('one thing for another, and what only shall go elsewhere is not more of it', () => {
  for (const t of ['replace the foes with coins', 'turn the foes into coins', 'i want coins instead of foes', 'change the foes to coins']) only(t, { foes: -1, coins: 1 });
  only('turn the coins into foes', { foes: 1, coins: -1 });
  for (const t of ['move the coins', 'hide the coins', 'swap foes and coins', 'move the foes', 'i hate coins', 'protect the coins']) { same(t); assert.doesNotMatch(wish(t, now).says, /more|gone/, t); }
  for (const t of ['coins', 'coins please', 'i want coins', 'more coins', 'increase the coins']) only(t, { coins: 1 });
});

test('but, without, and two wishes with nothing between them: both are done, each in its own direction', () => {
  const both = (t, want) => { only(t, want); assert.doesNotMatch(wish(t, now).says, /can't/, t); }, night = (t) => assert.strictEqual(after(t).world.time, 'night', t);
  both('make it faster but jump lower', { speed: 1, jump: -1 }); both('jump higher but slower', { jump: 1, speed: -1 }); both('higher jumps but slower', { jump: 1, speed: -1 }); both('more coins but no foes', { coins: 1, foes: -1 }); both('more coins without foes', { coins: 1, foes: -1 }); both('no foes but more coins', { coins: 1, foes: -1 });
  both('less foes more coins', { coins: 1, foes: -1 }); both('more coins no foes', { coins: 1, foes: -1 }); both('more foes less coins', { coins: -1, foes: 1 }); both('i want more coins not foes', { coins: 1, foes: -1 }); both('louder music but quieter sounds', { music: 1, loud: -1 }); both('keep the foes but remove the coins', { coins: -1 }); only('keep the foes', {});
  only('more foes but no spikes', { foes: 1 }); night('make it night but no music'); assert.strictEqual(after('make it night but no music').sound.tune, 'none'); night('make it night but keep the foes'); night('make it night but not too dark'); only('jump higher but not too high', { jump: 1 }); only('make it faster but not too fast', { speed: 1 });
  const g = after('no sounds only music'); assert.deepStrictEqual([g.sound.loud, g.sound.tune, g.sound.music], [0, now.sound.tune, now.sound.music]); assert.deepStrictEqual(after('only music').sound, { ...now.sound, loud: 0 }); assert.strictEqual(wish('keep my game', now).act, 'keep');
  const run = C.change(now, { kind: 'endless-run' }), road = (t) => { const r = after(t, run).road, o = {}; for (const k of Object.keys(r)) if (r[k] !== run.road[k]) o[k] = Math.sign(r[k] - run.road[k]); return o; };
  assert.deepStrictEqual(road('more foes but no spikes'), { foes: 1, spikes: -1 }); assert.deepStrictEqual(road('less foes more coins'), { foes: -1, coins: 1 }); assert.deepStrictEqual(road('more foes and no spikes'), { foes: 1, spikes: -1 }); assert.deepStrictEqual(road('decrease the foes'), { foes: -1 });
  assert.deepStrictEqual(road('geen gaten'), { holes: -1 }); assert.deepStrictEqual(road('mehr kisten'), { boxes: 1 }); assert.deepStrictEqual(road('keine Löcher'), { holes: -1 }); assert.deepStrictEqual(road('replace the foes with coins'), { foes: -1, coins: 1 });
});
test('a drawn room says what was drawn and where, never only that it is another one', () => {
  const first = C.first(), line = (g, room) => X.lines(g, C.change(g, { room })), box = (g, sign, x, y, wide, high) => g.room.map((l, j) => (j >= y && j < y + high ? l.slice(0, x) + sign.repeat(wide) + l.slice(x + wide) : l));
  assert.deepStrictEqual(line(first, box(first, '#', 28, 18, 3, 4)), ['Room: 12 new blocks in the middle']); assert.deepStrictEqual(line(first, box(first, '-', 48, 14, 5, 1)), ['Room: 5 new planks near the light']); assert.deepStrictEqual(line(first, box(first, '#', 8, 19, 1, 1)), ['Room: 1 new block near the start']); assert.deepStrictEqual(line(first, box(first, '#', 20, 4, 40, 1)), ['Room: 39 new blocks']);
  assert.match(line(first, box(first, '.', 51, 19, 2, 1))[0], /^Room: 2 blocks gone near the light$/); assert.deepStrictEqual(line(first, R.empty()), ['Room: all empty now']); assert.deepStrictEqual(line(first, C.all.starts.climb.game.room).slice(0, 1), ['Room: a whole new one']);
  const both = line(first, box({ room: box(first, '#', 28, 18, 3, 4) }, 'o', 28, 15, 3, 1)); assert.deepStrictEqual(both, ['Room: 12 new blocks in the middle', 'Coins 10 to 13'], 'the coins are told beside it');
  const roof = C.change(first, { kind: 'run-shoot', ...C.all.games['run-shoot'].starts.roofs.game }), gap = box(roof, '.', 60, 22, 4, 2); assert.deepStrictEqual(line(roof, gap), ['Room: 1 new gap in the middle']); assert.deepStrictEqual(X.lines(C.change(roof, { room: gap }), roof), ['Room: 1 gap closed in the middle']);
  assert.ok(!X.lines(first, roof).some((l) => /^Room/.test(l)), 'another kind of game has another room: that is said already');
});
