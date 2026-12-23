/* "Tell Remi what to change". One seam: wish(text, now, how) -> {says, changes, act, tool, pose, offers, order}. how: {touch: true} on a phone.
     changes   a part of remi.json, for example {feel: {jump: 70}}. Whoever uses it sends it through Remi.choices.change(), which checks and clamps it.
     act       a thing to do instead of a change: undo, redo, play, way, new, great, keep, moves, dance, noise, surprise, open (then `tool` says which)
     offers    buttons under his words, as words.js describes them: the nearest thing he can do
     order     the words that nobody here can do; the page offers them to the builders of Ghost Code, and only a tap puts them on their list
   Today honest word rules fill it, nothing thinks in here. Whatever answers one day has to answer in the same shape. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var choices = node ? require('./choices.js') : Remi.choices, rooms = node ? require('./room.js') : Remi.room, words = node ? require('./words.js') : Remi.words, all = choices.all;
  var pick = function (text, of) { for (var i = 0; i < of.length; i++) if (of[i][0].test(text)) return of[i][1]; return null; };

  var TIMES = [[/\b(too|less|(not|n't) (so|that|as|too)) (dark(er)?|gloomy)\b/, 'noon'], [/\b(too|less|(not|n't) (so|that|as|too)) (bright(er)?|sunny|light)\b/, 'evening'],
    [/\b(night|midnight|dark(er)?|moon(light|lit)?|stars?)\b/, 'night'], [/\b(evening|sunset|dusk|sundown)\b/, 'evening'], [/\b(noon|midday|daytime|day|bright(er)?|sunny|daylight)\b/, 'noon'], [/\b(morning|dawn|sunrise|early)\b/, 'morning']];
  var MOODS = [[/\b(mist(y)?|fog(gy)?|harbou?r|teal|rain(y)?)\b/, 'mist'], [/\b(meadow|forest|grass(y)?|spring|jungle|wood(s)?|swamp)\b/, 'meadow'], [/\b(ember|lava|fire|fiery|autumn|desert|volcano|warm(er)?|hot)\b/, 'ember'], [/\b(lilac|dream(y)?|magic(al)?|fairy|candy)\b/, 'lilac']];
  var WORLDCOLOURS = [[/\b(teal|blue|cold)\b/, 'mist'], [/\bgreen\b/, 'meadow'], [/\b(red|orange|brown|rust)\b/, 'ember'], [/\b(purple|violet|pink|lilac)\b/, 'lilac']];
  var COLOURS = [[/\b(night|dark|navy) blue\b/, 'night'], [/\b(turquoise|teal|aqua|cyan|sea)\b/, 'sea'], [/\bblue\b/, 'sky'], [/\bgreen\b/, 'leaf'], [/\b(purple|violet|lilac|lavender)\b/, 'lilac'], [/\b(pink|rose|magenta)\b/, 'rose'],
    [/\b(red|crimson|scarlet)\b/, 'red'], [/\borange\b/, 'orange'], [/\b(gold(en)?|yellow)\b/, 'gold'], [/\b(sand|beige|brown|tan|cream)\b/, 'sand'], [/\b(white|snow|silver|gr[ae]y)\b/, 'snow'], [/\b(black|coal)\b/, 'coal']];
  var LOOKS = [[/\b(remi|frog)\b/, 'remi'], [/\b(wanderer|traveller|traveler|swordsman)\b/, 'wanderer'], [/\b(tin|knight|robot|armou?r man)\b/, 'tin'], [/\b(nettle|witch|wizard|mage|hood(ed)?)\b/, 'nettle']];
  var SECOND = /\b(apron|pencil|scarf|feather|cape end|plume|lining|ribbon|second colou?r)\b/;
  var HERO = /\b(hero|him|he|his|her|she|character|player|skin|coat|jacket|armou?r|hood|cape|knight|frog|remi|tin|nettle|wanderer|suit|clothes)\b/;
  var TUNES = [[/\b(pond|moonlit|slow(er)?|calm(er)?|gentle(r)?|sad(der)?)\b/, 'pond'], [/\b(clock(work)?|tick(ing)?|hurr(y|ies)|tense|scary)\b/, 'clock'], [/\b(run|harp|quick(er)?|fast(er)?|first|happ(y|ier))\b/, 'run']];
  var LESS = /\b(less|fewer|lower|smaller|slower|softer|weaker|lighter|quieter|down|reduce|not so|too (much|many|high|fast|loud|hard|strong))\b/, NONE = /\b(no|none|without|remove|delete|off|stop|kill all)\b/, MUCH = /\b(much|way|a lot|far|very|really|lots)\b/, BIT = /\b(bit|little|slightly|touch)\b/;
  /** "Do not ...": then nothing is done. "Not enough" and "not so dark" are wishes like any other. */
  /* A wish for an own move: only when every word belongs to it, because "a dancing dragon" is something else. */
  var PLAIN = /^((please|can|could|you|i|we|want|need|would|like|to|let|make|have|give|do|does|change|edit|draw|create|add|new|own|custom|a|an|the|my|his|her|their|its|him|he|she|they|them|it|remi|hero|character|frog|some|more|at|when|wins?|won|end|light|and|then|danc(e|es|ing)|cheers?|celebrat(e|es|ion)|victory|animat(e|es|ion|ions)|moves?|poses?|key ?frames?)( |$))+$/;
  var NOT = /\b(do not|don'?t|never|not(?! (so|as|that|too|enough)\b))\b/, ENOUGH = /\benough\b/, WANTS = /\b(want|need|any|shake|shaking)\b/;
  var TINTS = /\b((dark|light|bright|pale|deep|night|navy) )?(turquoise|teal|aqua|cyan|blue|green|purple|violet|lilac|lavender|pink|rose|magenta|red|crimson|scarlet|orange|gold(en)?|yellow|sand|beige|brown|tan|cream|white|snow|silver|gr[ae]y|black|coal)\b/g;

  var SIZE = /\b(big|bigger|small|smaller|larger|tiny|huge|taller|fat(ter)?|size)\b.*\b(hero|him|he|frog|remi|knight|witch|character|player)\b|\b(hero|him|he|frog|remi|knight|witch|character|player)\b.*\b(bigger|smaller|larger|taller|fatter|tiny|huge)\b(?!.*\bjump)/;
  /** "Too slow" asks for the opposite of slow. */
  var TOO = [[/\btoo (slow|sluggish)\b/, 'faster'], [/\btoo fast\b/, 'slower'], [/\btoo (quiet|silent)\b/, 'louder'], [/\btoo (weak|soft)\b/, 'harder'], [/\btoo (floaty|snappy)\b/, 'less $1'], [/\btoo (low|small|short|little|tiny)\b/, 'higher'],
    [/\btoo (sad|calm|gentle)\b/, 'happier'], [/\btoo (tense|scary)\b/, 'calmer'], [/\btoo (easy|simple)\b/, 'harder'], [/^(it|this|that|the game|the room)?( is|'?s)? ?(way |much |just )?too (hard|difficult)$/, 'easier']];
  var LEAVE = { says: 'Then I leave that as it is. What would you like instead?', pose: 'think' };
  var step = function (t) { return MUCH.test(t) ? 35 : BIT.test(t) ? 10 : 20; };
  var says = { morning: 'Good morning! First light over the yard.', noon: 'High noon it is.', evening: 'The sun goes down. Nice and warm.', night: 'Night it is. I lit the moon.' };

  function name(t, raw) {
    var m = /\b(?:call|name)\s+(?:it|this|that|my game|the game|the title)\s+(.+)$/i.exec(raw) || /\b(?:title|name)(?:\s*:|\s+(?:is|to|should be)\s)\s*(?!(?:too|not|so|very)\b)(.+)$/i.exec(raw) || /\bcalled\s+(.+)$/i.exec(raw) || /\brename\s+(?:it|this|my game|the game)?\s*(?:to\s+)?(.+)$/i.exec(raw);
    if (!m) return null;
    if (/^(can|could|would|will)\b/i.test(t)) m[1] = m[1].replace(/\?+\s*$/, '');
    var wanted = choices.plain(m[1]).replace(/^["'\u201c]+|["'\u201d.!]+$/g, '').trim(), got = choices.word(wanted);
    if (!wanted) return null;
    if (got === all.name.first && wanted.toLowerCase() !== got.toLowerCase()) return { says: 'My game letters are A to Z and numbers. Can you write that name with them?', pose: 'think' };
    return { changes: { name: got }, says: got.length < wanted.length ? '"' + got + '". That is as much as fits.' : '"' + got + '". I like the sound of that.' };
  }

  function feel(t, now) {
    var out = null, move = function (key, by, words) {
      var to = Math.min(Math.max(now.feel[key] + by, 0), 100), f = {}; f[key] = to;
      out = { changes: { feel: f }, says: to === now.feel[key] ? 'That is as far as it goes.' : words };
    };
    var less = LESS.test(t) || NONE.test(t), n = step(t);
    if (/\b(great ones|tested|reset (the )?feel|normal feel|default feel)\b/.test(t)) return { act: 'great', says: 'The feel of the great ones. Those are the numbers we tested.' };
    if (/\b(shak(e|es|ing|y)|earthquake|trembl\w*)\b/.test(t)) { if (NONE.test(t)) move('shake', -100, 'Not a tremble left.'); else move('shake', less ? -n : n, less ? 'Calmer now.' : 'Hold on tight!'); }
    else if (/\b(double|triple|second|wall|air) (jump|hop)/.test(t)) return null;
    else if (/\b(jump(s|ing)?|hop(s)?|leap(s)?)\b/.test(t) && !/\b(float|snap)/.test(t)) move('jump', less ? -n : n, less ? 'Lower jumps now. Try one.' : 'He jumps higher now. Try it!');
    else if (/\b(float(y|ier)?|moon jump|feather|glide)\b/.test(t)) move('air', less ? n : -n, less ? 'Less floating.' : 'Floaty, like a leaf.');
    else if (/\b(snap(py|pier)|crisp(er)?|heavy jump|falls? faster)\b/.test(t)) move('air', less ? -n : n, less ? 'Softer in the air.' : 'Snappy! Up and down like a spring.');
    else if (/\b(fast(er)?|quick(er)?|speed(y)?|speed up|slow(er)?|slow down|run(s|ning)?)\b/.test(t) && !/\b(music|tune|song)\b/.test(t)) { var slow = less || /\bslow/.test(t); move('speed', slow ? -n : n, slow ? 'A bit of a stroll.' : 'Quick feet!'); }
    else if (/\b(hit(s)?|blow(s)?|punch(es)?|strike(s)?|sword|blade|attack(s)?|weight)\b/.test(t) && /\b(hard(er)?|heav(y|ier)|strong(er)?|soft(er)?|light(er)?|weak(er)?|power(ful)?|more|less)\b/.test(t)) {
      var soft = less || /\b(soft|light|weak)/.test(t); move('blow', soft ? -n : n, soft ? 'Lighter blows.' : 'Now that is a blow.');
    }
    return out;
  }

  function things(t, now) {
    var sign = pick(t, [[/\b(foes?|enem(y|ies)|monsters?|baddies|bad guys|fights?)\b/, 'f'], [/\b(coins?|money|gold pieces|treasures?)\b/, 'o'], [/\b(spikes?|traps?|thorns?|danger(ous)?)\b/, '^']]);
    if (!sign) return null;
    var word = { f: 'foe', o: 'coin', '^': 'spike' }[sign], digits = /\b(\d{1,2})\b/.exec(t), before = rooms.count(now.room, sign), next;
    var n = digits ? +digits[1] : sign === 'f' ? 2 : sign === 'o' ? 6 : 3;
    if (NONE.test(t)) next = rooms.fewer(now.room, sign, 999);
    else if (LESS.test(t)) next = rooms.fewer(now.room, sign, n);
    else next = rooms.more(now.room, sign, n);
    var after = rooms.count(next, sign), d = Math.abs(after - before);
    if (d === 0) return { says: NONE.test(t) || LESS.test(t) ? 'There is no ' + word + ' left to take away.' : 'There is no good place left for another ' + word + '. Draw some ground first.', pose: 'think' };
    return { changes: { room: next }, says: after < before ? (after ? d + ' ' + word + (d > 1 ? 's' : '') + ' less.' : 'All ' + word + 's are gone.') : d + ' more ' + word + (d > 1 ? 's' : '') + ', where there was room.' };
  }

  var HEARD = [[/\bjump(s|ing)?\b/, 'jump'], [/\bland(s|ing)?\b/, 'land'], [/\b((foot)?steps?|feet|walk(s|ing)?)\b/, 'step'], [/\bdash(es|ing)?\b/, 'dash'], [/\b(swings?|swinging|sword|blade|pencil)\b/, 'swing'], [/\b(hits?|blows?|punch(es)?|strikes?)\b/, 'hit'],
    [/\b(hurt|ouch|pain)\b/, 'hurt'], [/\b(foes?|enem(y|ies)|monsters?)\b/, 'fall'], [/\bcoins?\b/, 'coin'], [/\b(light|win(s|ning)?|victory)\b/, 'light'], [/\b(start|beginning)\b/, 'start']];
  var LIKE = [[/\b(chirps?|beeps?|bird|whistle)\b/, 'chirp'], [/\b(round|bubbles?|water|drops?|soft)\b/, 'round'], [/\b(zap|laser|electric(ity)?|lightning)\b/, 'zap'], [/\b(thump|drums?|boom|thud|heavy)\b/, 'thump'], [/\b(puff|air|wind|whoosh|breath)\b/, 'puff'],
    [/\b(bells?|ring(s|ing)?|ding|chime|glass)\b/, 'bell'], [/\b(strings?|guitar|harp|pluck)\b/, 'string'], [/\b(knock|wood(en)?|door)\b/, 'knock'], [/\b(notes?|fanfare|melody|arcade|retro|8.?bit)\b/, 'notes'], [/\b(crunch(y)?|bones?|gravel|crash|break(s|ing)?)\b/, 'crunch']];
  /** "Make the coin sound like a bell": one sound of the game, by its moment and, if somebody says so, its kind. */
  function noise(t) {
    var id = /\b(sounds?|noise)\b/.test(t) && !/\b(music|tune|song|loud(er)?|quiet(er)?|volume)\b/.test(t) && !NONE.test(t) && pick(t, HEARD), kind = id && pick(t.replace(/^.*?\b(sounds?|noise)\b/, ''), LIKE), n = {};
    if (!id) return null;
    if (!kind) return { act: 'noise', sound: id, says: all.noises[id] + ': take a kind, turn the dials, or let the dice choose.' };
    n[id] = { kind: kind, high: 50, long: 50, slide: 50, rough: 50 };
    return { changes: { noises: n }, act: 'noise', sound: id, says: all.noises[id] + ' sounds new. Listen.', pose: 'cheer' };
  }

  function sound(t, now) {
    if (!/\b(music|tune|song|sounds?|loud(er)?|quiet(er)?|volume|noise|melody)\b/.test(t)) return null;
    var both = !/\b(music|tune|song|melody|sounds?|noise)\b/.test(t), music = both || /\b(music|tune|song|melody)\b/.test(t), out = {}, up = /\b(loud(er)?|up|more)\b/.test(t) && !LESS.test(t), down = LESS.test(t) || /\b(quiet(er)?)\b/.test(t);
    var tune = pick(t, TUNES);
    if (music && !both && NONE.test(t)) return { changes: { sound: { tune: 'none' } }, says: 'No tune. Only steps and blows.' };
    if (!music && NONE.test(t)) return { changes: { sound: { loud: 0 } }, says: 'Not a sound.' };
    if ((up || down) && !(music && !both && tune && !/\b(loud|quiet)/.test(t))) {
      if (music) out.music = now.sound.music + (up ? 2 : -2);
      if (!music || both) out.loud = now.sound.loud + (up ? 2 : -2);
      return { changes: { sound: out }, says: up ? 'Louder.' : 'Quieter.' };
    }
    if (!music) return null;
    if (!tune || tune === now.sound.tune) { var ids = Object.keys(all.tunes).filter(function (k) { return k !== 'none'; }); tune = tune || ids[(ids.indexOf(now.sound.tune) + 1) % ids.length]; }
    return { changes: { sound: { tune: tune } }, says: '"' + all.tunes[tune].name + '": ' + all.tunes[tune].says + '.' };
  }

  function one(raw, now) {
    var t = choices.plain(raw).toLowerCase().replace(/\bwhy not\b/, '').replace(/\b(?:do not|don'?t|not) ((?:\w+ ){1,2})so\b/, '$1not so').replace(/[.!?\s]+$/, '').trim(), found, look, colour, mood, time;
    if (!t) return null;
    TOO.forEach(function (w) { t = t.replace(w[0], w[1]); });
    if (/\b(who|what) are you\b|\byour name\b/.test(t)) return { says: "I'm Remi. This is my workshop, and I change your game when you tell me.", pose: 'wave' };
    if ((found = name(t, raw))) return found;
    if (/^(undo|go back|take (that|it) back|back)\b/.test(t)) return { act: 'undo', says: 'Taken back.' };
    if (/^redo\b/.test(t)) return { act: 'redo', says: 'There it is again.' };
    if (/^(play|start|let me play|try it)\b[!. ]*$/.test(t)) return { act: 'play', says: 'Have fun!' };
    if (/\b(show me (the )?way|play it yourself|you play|can (it|this) be won|is it possible)\b/.test(t)) return { act: 'way', says: 'Watch me.' };
    if (/\b(empty|blank|clear|new) (room|level|page)\b|\bclear (the )?(room|level)\b/.test(t)) return { changes: { room: rooms.empty() }, says: 'A clean room. Draw your first block. Undo brings the old one back.' };
    var to = /^(?:(?:i|we|please|can|you|want|to|let'?s|give|me|make|it|play|start|begin|with|take|try|do|a|the|room|like|level|now) +)*(?:the +)?(first steps|climb|coin run|hall of hammers|long way)( +(?:room|level|please|one))*$/.exec(t);
    if (to) { to = Object.keys(all.starts).filter(function (k) { return all.starts[k].name.toLowerCase().replace(/^the /, '') === to[1]; })[0]; return { act: 'begin', start: to, says: '' }; }
    if (/^(new game|start over|begin again)\b/.test(t)) return { act: 'new', says: 'A fresh game.' };
    if (/^(save|keep|download|share)\b/.test(t)) return { act: 'keep', says: 'Here you can keep it and take it with you.' };
    if (/^(hi|hello|hey|good (morning|evening))( remi)?[!. ]*$/.test(t)) return { says: 'Hi! Tell me what to change, or tap something beside the game.', pose: 'wave' };
    if (/^(thanks?|thank you)\b/.test(t)) return { says: 'Any time.', pose: 'cheer' };
    if (/^(help|what can (you|i) (do|say))\b/.test(t)) return { says: 'Try: make it night. Jump higher. Call it Moss Bell. More foes. Play as Remi. Blue hero.', offers: [{ label: 'Surprise me', act: 'surprise' }] };
    if (NOT.test(t) && !ENOUGH.test(t)) {
      var no = /\b(foes?|enem(y|ies)|monsters?|coins?|spikes?|traps?|music|tune|sounds?|shak(e|ing))\b/.exec(t);
      return no && WANTS.test(t) && !/\b(more|less|fewer|remove|delete|stop)\b/.test(t) ? one('no ' + no[0], now) : LEAVE;
    }
    if (PLAIN.test(t) && /\b(danc|cheer|celebrat|victory)/.test(t)) return { act: 'dance', says: 'He dances when he reaches the light. Pull him and the dance is yours.', pose: 'cheer' };
    if (PLAIN.test(t) && /\b(animat|moves|poses?|key)/.test(t)) return { act: 'moves', says: 'Take his hand and pull. Then press Play.', pose: 'cheer' };
    if ((found = noise(t) || sound(t, now))) return found;
    if (words.does.test(t) || SIZE.test(t)) return null;                 // "he should shoot fire" is no wish for a fiery world
    look = pick(t, LOOKS); colour = pick(t, COLOURS);
    var into = /\b(?:change|turn|switch|swap|make)\b.*?\b(?:in)?to (.+)$/.exec(t);
    if (into && look && !colour) look = pick(into[1], LOOKS);             // "the frog to a cat" is no wish for the frog
    if ((look || (colour && HERO.test(t))) && NONE.test(t)) return LEAVE;
    if (/\b(play as|be|become|change to|switch to|as (a|the)|want (a|the))\b/.test(t) && look) { found = { changes: { hero: { look: look } }, says: look === 'remi' ? "That's me! I'll bring my pencil." : all.heroes[look].name + ', ' + all.heroes[look].says + '.' }; }
    if (colour && (look || HERO.test(t) || SECOND.test(t))) {
      var second = SECOND.test(t), other = look && look !== now.hero.look, wears = all.heroes[look || now.hero.look], hero = look ? { look: look } : {};
      hero[second ? 'second' : 'main'] = colour;
      found = { changes: { hero: hero }, says: (other ? 'Here comes ' + wears.name + '. ' : '') + wears.zones[second ? 1 : 0][0] + ' in ' + all.colours[colour].name.toLowerCase() + '. Looks good.' };
      t = t.replace(TINTS, ' ');                                       // a lilac hero makes no lilac world
    }
    if (found) return world(t, found) || found;
    if (/\b(more|add|another|fewer|less|no|remove|without|some|lots|give me|not enough|too few|\d+)\b/.test(t) && (found = things(t, now))) return found;
    if ((found = feel(t, now))) return found;
    if ((found = world(t))) return found;
    if ((found = things(t, now)) && t.split(/\s+/).length < 4) return found;
    if (look && t.split(/\s+/).length < 4) return { changes: { hero: { look: look } }, says: all.heroes[look].name + ', ' + all.heroes[look].says + '.' };
    if (/\b(easier|easy|harder|difficult)\b/.test(t)) return things(/easi|easy/.test(t) ? 'fewer foes' : 'more foes', now);
    return null;
  }

  /** Time of day and mood; `more`: what else the same words have already changed. */
  function world(t, more) {
    var time = pick(t, TIMES), mood = pick(t, MOODS) || (/\b(world|place|sky|room|everything|background|mood|colou?rs?)\b/.test(t) ? pick(t, WORLDCOLOURS) : null);
    if (time || mood) {
      if (NONE.test(t)) return more ? null : { says: 'What shall it be instead: ' + (time ? 'morning, noon, evening or night?' : 'mist, meadow, ember or lilac?'), pose: 'think' };
      var w = {}; if (time) w.time = time; if (mood) w.mood = mood;
      return { changes: Object.assign({ world: w }, more && more.changes), says: (time ? says[time] : all.moods[mood].name + '. A whole new air.') + (more ? ' ' + more.says : '') };
    }
    return null;
  }

  /** What may stand before a name without being a wish of its own: "please change the ... name to". */
  var FILL = /(^|[\s,;])(please|can|could|would|will|you|let'?s|i|want|to|change|set|make|give|the|my|its|this|game('s)?|it|is|be|a|an|new)[\s,]*$/i;
  /** Several wishes in one line go one after the other: "make it night and jump higher". */
  function wish(text, now, how) {
    var raw = String(text || '').slice(0, 300).trim(), heard = words.abroad(raw), first, second, out, near, colour;
    if (!raw) return { says: 'Tell me what to change.', changes: {} };
    if (heard) raw = heard; else raw = words.quick(raw);
    if ((out = words.answer(raw, how))) return whole(out);
    if (/^(why|who)\b(?! are you)/i.test(raw) && !/^why (not|don'?t (we|you))\b/i.test(raw)) return whole(words.unknown);
    first = parse(raw, now); second = heard ? raw : words.hear(raw, true);     // mistakes mended; what has none stays as it is
    if (!heard && second) { out = parse(second, now); if (out.missed <= first.missed && out.done >= first.done) { first = out; heard = raw = second; } }
    if (first.order && !heard && (second = words.hear(raw))) {               // not all of it was understood: is it half of another language?
      if ((out = words.answer(second, how))) return whole(out);
      out = parse(second, now);
      if (out.missed < first.missed || !first.done && out.done) { first = out; heard = raw = second; }
    }
    if (heard && (out = words.answer(heard, how))) return whole(out);
    if (heard && first.done) first.says = '"' + heard.slice(0, 60) + '": ' + first.says;
    if (first.act === 'open' || !first.order) return first;
    near = words.near(first.order, (colour = TINTS.exec(first.order), TINTS.lastIndex = 0, colour && colour[0])); out = first;
    if (near && near.act === 'surprise') { if (first.done) { delete out.order; return out; } return whole({ says: '', act: 'surprise' }); }
    if (!first.done && words.question(raw) && (!near || /^(what|who|when|which|where)\b/i.test(raw))) return whole(words.place(raw) || words.unknown);
    if (near) { out.says = first.done ? first.says + ' ' + near.says : near.says; out.offers = near.offers.filter(function (o) { return !o.say || news(parse(o.say, now), now); }); }
    return out;
  }
  /** Would it change anything? He offers no mist to a game that lies in the mist. */
  function news(a, now) { return a.act === 'begin' || JSON.stringify(choices.change(now, a.changes)) !== JSON.stringify(now); }
  /** An answer has the same shape as a change that changes nothing. */
  function whole(a) { return Object.assign({ changes: {} }, a); }

  function parse(raw, now) {
    var parts, done = [], changes = {}, state = now, act = null, which = '', begin = '', pose = '', offers;
    raw = raw.replace(/^(?:(?:hey|hi|hello|ok|okay|dear) +)?remi *[,:!.] *(?=\S)/i, '').replace(/, *remi *[!.?]*$/i, '');        // he is spoken to, not asked for
    var naming = /\byour name\b/i.test(raw) ? null : /\b(call|name|rename|called|title)\b/i.exec(raw);
    var head = naming ? raw.slice(0, naming.index) : raw;
    while (naming && FILL.test(head)) head = head.replace(FILL, '');
    parts = head.split(/\s*(?:[,;]|\.\s|\band then\b|\bthen\b|\band\b|\balso\b|\bplus\b)\s*/i).filter(Boolean);
    parts = [].concat.apply([], parts.map(function (p) {                    // "night with more foes" are two wishes, "a hero with a red scarf" is one
      var two = p.split(/\s+with\s+/i);
      return two.length === 2 && !sound(p.toLowerCase(), now) && one(two[0], now) ? two : [p];
    }));
    if (naming) parts.push(raw.slice(naming.index));
    var all1 = parts.length > 1 ? null : one(raw, now), results = all1 ? [all1] : parts.map(function (p) {
      var r = one(p, state);
      if (r && r.changes) state = choices.change(state, r.changes);
      return r;
    }), missed = parts.filter(function (_, i) { return !results[i]; });
    if (results.some(function (r) { return r && r !== LEAVE; })) results = results.filter(function (r) { return r !== LEAVE; }); else if (results.indexOf(LEAVE) >= 0) results = [LEAVE];
    results.forEach(function (r) {
      if (!r) return;
      done.push(r.says); act = r.act || act; which = r.sound || which; begin = r.start || begin; pose = r.pose || pose; offers = r.offers || offers;
      Object.keys(r.changes || {}).forEach(function (k) {
        if (k === 'name' || k === 'room') changes[k] = r.changes[k]; else changes[k] = Object.assign(changes[k] || {}, r.changes[k]);
      });
    });
    if (!done.length) return { says: "I can't do that one here. The builders at Ghost Code can. Shall I write it down for them?", changes: {}, order: raw, pose: 'think', done: 0, missed: missed.length };
    var out = { says: done.filter(function (s, i) { return done.indexOf(s) === i; }).slice(0, 2).join(' '), changes: changes, done: done.length, missed: missed.length };
    if (offers) out.offers = offers;
    if (act) out.act = act;
    if (which) out.sound = which;
    if (begin) out.start = begin;
    if (pose) out.pose = pose;
    if (missed.length) { out.says += ' "' + missed[0].slice(0, 40) + '" I can\'t do here.'; out.order = missed.join(', '); }
    return out;
  }

  Remi.wish = wish;
  if (node) module.exports = wish;
})(typeof globalThis !== 'undefined' ? globalThis : this);
