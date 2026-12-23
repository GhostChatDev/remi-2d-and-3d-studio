/* "Tell Remi what to change". One seam: wish(text, now, how) -> {says, changes, act, tool, pose, offers, order}. how: {touch: true} on a phone.
     changes   a part of remi.json, for example {feel: {jump: 70}}. Whoever uses it sends it through Remi.choices.change(), which checks and clamps it.
     act       a thing to do instead of a change: undo, redo, play, way, new, copy, drop, back, great, keep, moves, dance, noise, surprise, open (then `tool` says which)
     offers    buttons under his words, as words.js describes them: the nearest thing he can do
     order     the words that nobody here can do; the page offers them to the builders of Ghost Code, and only a tap puts them on their list
   Today honest word rules fill it, nothing thinks in here. Whatever answers one day has to answer in the same shape. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var choices = node ? require('./choices.js') : Remi.choices, rooms = node ? require('./room.js') : Remi.room, words = node ? require('./words.js') : Remi.words, exact = node ? require('./exact.js') : Remi.exact, all = choices.all;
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
  var NOT = /\b(do not|don'?t|never|not(?! (so|as|that|too|enough|more than|less than|fewer than)\b))\b/, ENOUGH = /\benough\b/, WANTS = /\b(want|need|any|shake|shaking)\b/;
  var TINTS = /\b((dark|light|bright|pale|deep|night|navy) )?(turquoise|teal|aqua|cyan|blue|green|purple|violet|lilac|lavender|pink|rose|magenta|red|crimson|scarlet|orange|gold(en)?|yellow|sand|beige|brown|tan|cream|white|snow|silver|gr[ae]y|black|coal)\b/g;

  var SIZE = /\b(big|bigger|small|smaller|larger|tiny|huge|taller|fat(ter)?|size)\b.*\b(hero|him|he|frog|remi|knight|witch|character|player)\b|\b(hero|him|he|frog|remi|knight|witch|character|player)\b.*\b(bigger|smaller|larger|taller|fatter|tiny|huge)\b(?!.*\bjump)/;
  /** "Too slow" asks for the opposite of slow. */
  var TOO = [[/\btoo (slow|sluggish)\b/, 'faster'], [/\btoo fast\b/, 'slower'], [/\btoo (quiet|silent)\b/, 'louder'], [/\btoo (weak|soft)\b/, 'harder'], [/\btoo (floaty|snappy)\b/, 'less $1'], [/\btoo (low|small|short|little|tiny)\b/, 'higher'],
    [/\btoo (sad|calm|gentle)\b/, 'happier'], [/\btoo (tense|scary)\b/, 'calmer'], [/\btoo (easy|simple)\b/, 'harder'], [/^(it|this|that|the game|the room)?( is|'?s)? ?(way |much |just )?too (hard|difficult)$/, 'easier']];
  /** "He is slow" is no wish for a slow hero. Whoever says that something is so, and not that it shall be so, wants the other. */
  var IS = "(?: is| are| feels?| seems?| sounds?|'?s|'?re)(?: so| very| really| quite| pretty| rather| still| just| always| a bit| a little| way| much| far| too)* ", GAME = '(?:it|this|that|the|everything|(?:the|my|this|that|our) (?:game|room|level|way|climb))', HIM = '(?:he|she|(?:the|my|this) (?:hero|character|player|frog|knight|witch|wanderer))';
  var GRUMBLE = [['(' + GAME + ')' + IS + '(?:hard|difficult)', 'easier'], ['(' + GAME + ')' + IS + '(?:easy|simple)', 'harder'], ['(' + HIM + '|' + GAME + '|(?:the|this) (?:music|tune|song))' + IS + '(?:slow|sluggish)', '$1 faster'],
    ['(?:the|his|her|my) (?:jumps?|hops?|jumping)' + IS + '(?:low|small|short|weak)', 'jump higher'], ['(?:' + HIM + '|(?:the|his|her|my) (?:blows?|hits?|punch(?:es)?|sword|strikes?))' + IS + '(?:weak|soft|light)', 'hits harder'],
    ['(\\w+(?: \\w+)?)' + IS + 'loud', '$1 quieter'], ['(\\w+(?: \\w+)?)' + IS + '(?:quiet|silent)', '$1 louder']].map(function (g) { return [new RegExp('^' + g[0] + '$'), g[1]]; });
  var LEAVE = { says: 'Then I leave that as it is. What would you like instead?', pose: 'think' };
  var step = function (t) { return MUCH.test(t) ? 35 : BIT.test(t) ? 10 : 20; };
  var says = { morning: 'Good morning! First light over the yard.', noon: 'High noon it is.', evening: 'The sun goes down. Nice and warm.', night: 'Night it is. I lit the moon.' };

  var PLAY = /^(?:(?:please|ok|okay|now|again|can (?:i|we)|could i|may i|let'?s|let (?:me|us)|(?:i|we) (?:want|wanna|would like|like)(?: to)?|to|i'?d like to) )*(?:(?:play|start|restart|try|test)(?: (?:it|this|the|my|game|room|level|now|again|out|once|more|please|from|start|beginning))*|(?:run|begin) (?:it|the game|my game|this game)(?: again| now| please)*|(?:try|test) (?:the|his|my) (?:jumps?|blows?|hero|feel)|again|(?:once|one) more(?: time)?)$/;

  var low = function (s) { return choices.plain(s).toLowerCase().replace(/[.!?\s]+$/, '').trim(); };

  // One game of the shelf as a whole. "Das Spiel" comes here as "the play".
  var MINE = '(?:it|(?:this|my|the)(?: whole| last| old| deleted)? GAME)';
  var SHELF = [['(?:copy|duplicate|clone) ' + MINE + '|(?:make|give me|save|i want)(?: me)? (?:a|another) (?:copy|duplicate)(?: (?:of|from) ' + MINE + ')?', 'copy'],
    ['(?:delete|remove|erase|trash|throw away|get rid of) (?:this|my|the)(?: whole| old)? GAME|throw (?:this|my|the) GAME away', 'drop'],
    ['(?:bring|get|give me|i want|take) (?:back ' + MINE + '|' + MINE + ' back)|(?:restore|recover|undelete) ' + MINE + '|undelete', 'back']].map(function (s) { return [new RegExp('^(?:(?:please|can you|could you|now) )*(?:' + s[0].replace(/GAME/g, '(?:game|play)') + ')(?: please| again)?$'), s[1]]; });

  /** Somebody says their own name, or that of the hero. The game keeps its name, unless they want it so. */
  function person(raw) {
    var own = /^(?:(?:hi|hey|hello|i)[, ]+)*(?:my name(?: is|'?s)|(?:please )?call me|(?:i am|i'?m) (?:called|named)) +([^,.!?]+)/i.exec(raw), his = !own && (/\b(?:his|her|he|she|(?:the|my) (?:hero|character|player|frog|knight|witch)(?:'?s)?) (?:name(?: is| should be|'?s)|(?:is|should be) (?:called|named)) +([^,.!?]+)$/i.exec(raw) || /^(?:please )?(?:call|name) (?:him|her|(?:the|my) (?:hero|character|player|frog|knight|witch)) +([^,.!?]+)$/i.exec(raw));
    var m = own || his, called = m && choices.word(choices.plain(m[1]).trim());
    if (!called || called === all.name.first) return null;
    return { says: own ? 'Hello ' + called + '! I am Remi. What shall we change?' : 'Heroes carry no name in the game. Shall the game be called ' + called + '?', offers: [{ label: 'Call the game that', say: 'call it ' + called }], pose: own ? 'wave' : 'think' };
  }

  /** "Let Ghost Code build a shop": the wish is what comes behind. Without one the tool Build opens. */
  var THEM = '(?:ghost ?code|(?:the |your )?(?:builders?|agents?)|gamer|slasher|architect|duo)', HERE = { act: 'open', tool: 'build', says: 'These four build the bigger things. Write down what you wish for.' };
  var ASK = new RegExp('^(?:please |can you |could you )*(?:let|have|ask|tell|get) ' + THEM + '(?: please)?(?: (?:to|for))*(?: (.+))?$', 'i'), ONLY = new RegExp('^(?:please )?(?:(?:open|show(?: me)?|call|go to|(?:send|give) (?:it|this|that|my game) to) )?' + THEM + '$|^(?:please )?build (?:it|this|that|my game|the game|this game)(?: for me)?(?: please)?$', 'i');
  function builders(raw, now) {
    var t = choices.plain(raw).replace(/[.!?\s]+$/, '').trim(), m = ASK.exec(t), what = m && (m[1] || '').replace(/ please$/i, ''), out;
    if (ONLY.test(t) || m && /^(?:(?:do|build|make|finish|create|have|try)(?: (?:it|this|that|the rest|my game|the game|this game|everything))?)?$/i.test(what)) return HERE;
    if (!m) return null;
    out = parse(what, now);
    return out.done && !out.order ? out : { says: 'Shall I write that down for the builders?', order: what, pose: 'think' };
  }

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
    else if (/\b(kill|fight|smash)(s|es)?\b.*\b(harder|stronger|heavier|softer|weaker)\b/.test(t) || /\b(hit(s)?|blow(s)?|punch(es)?|strike(s)?|sword|blade|attack(s)?|weight)\b/.test(t) && /\b(hard(er)?|heav(y|ier)|strong(er)?|soft(er)?|light(er)?|weak(er)?|power(ful)?|more|less)\b/.test(t)) {
      var soft = less || /\b(soft|light|weak)/.test(t); move('blow', soft ? -n : n, soft ? 'Lighter blows.' : 'Now that is a blow.');
    }
    return out;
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
    var none = NONE.test(t) || /\b(kill|mute|silence)\b/.test(t), both = !/\b(music|tune|song|melody|sounds?|noise)\b/.test(t), music = both || /\b(music|tune|song|melody)\b/.test(t), out = {}, up = /\b(loud(er)?|up|more)\b/.test(t) && !LESS.test(t), down = LESS.test(t) || /\b(quiet(er)?)\b/.test(t);
    var tune = pick(t, TUNES);
    if (music && !both && none) return { changes: { sound: { tune: 'none' } }, says: 'No tune. Only steps and blows.' };
    if (!music && none) return { changes: { sound: { loud: 0 } }, says: 'Not a sound.' };
    if ((up || down) && !(music && !both && tune && !/\b(loud|quiet)/.test(t))) {
      if (music) out.music = now.sound.music + (up ? 2 : -2);
      if (!music || both) out.loud = now.sound.loud + (up ? 2 : -2);
      return { changes: { sound: out }, says: up ? 'Louder.' : 'Quieter.' };
    }
    if (!music) return null;
    if (!tune || tune === now.sound.tune) { var ids = Object.keys(all.tunes).filter(function (k) { return k !== 'none'; }); tune = tune || ids[(ids.indexOf(now.sound.tune) + 1) % ids.length]; }
    return { changes: { sound: { tune: tune } }, says: '"' + all.tunes[tune].name + '": ' + all.tunes[tune].says + '.' };
  }

  /** "make it an endless runner", "back to a room": another kind of game. */
  function kind(t, now) {
    var to = /\b(endless|infinite|never ?ending)\b.*\b(run\w*|game|road|way)\b|\b(runner|running) game\b|\bauto ?runner\b|^(make it |make it an? |an? )?endless$/.test(t) ? 'endless-run' : /\b(back to|make it|give me|into) (a|the|my) (normal )?(room|platformer|platform game)( game| again)?$|\bfind the light$|\bnot endless\b/.test(t) ? 'side-action' : '';
    if (!to) return null;
    if (to === choices.kind(now)) return { says: to === 'endless-run' ? 'It is an endless run already. Its Road has five dials.' : 'You are in the room already.', act: 'open', tool: 'room' };
    return { changes: { kind: to }, says: to === 'endless-run' ? 'Endless run! He runs by himself. Jump, jump once more in the air, and cut.' : 'Back in the room. Find the light.' };
  }
  /** More or fewer things on the road. */
  var ON = [['foes', /\b(foes?|enem(y|ies)|monsters?|badd(y|ies))\b/], ['boxes', /\b(box(es)?|crates?)\b/], ['spikes', /\b(spikes?|traps?|thorns?)\b/], ['holes', /\b(holes?|gaps?|pits?)\b/], ['coins', /\b(coins?|gold|money)\b/]];
  function road(t, now) {
    if (!now.road) return null;
    var on = ON.filter(function (k) { return k[1].test(t); }), c = {}, big = /\b(much|many|lots|a lot|way|loads|tons|full)\b/.test(t) ? 50 : 25;
    var by = /\b(no|without|zero|none|remove|delete|0)\b/.test(t) && !/\bno (more|fewer|less)\b/.test(t) || /\bno more\b/.test(t) ? -100 : /\b(fewer|less|few|not so many|too many)\b/.test(t) ? -big : /\b(more|many|lots|a lot|add|full|double|extra)\b/.test(t) ? big : 0;
    if (!on.length || !by || /\b(slow|fast|big|small|strong|weak|smart|colou?r)\w*\b/.test(t)) return null;
    on.forEach(function (k) { c[k[0]] = Math.min(Math.max(now.road[k[0]] + by, 0), 100); });
    if (on.every(function (k) { return c[k[0]] === now.road[k[0]]; })) return { says: by > 0 ? 'More of that does not fit on the road.' : 'There are none already.', pose: 'think' };
    return { changes: { road: c }, n: 0, says: (by === -100 ? 'Gone: ' : by > 0 ? 'More on the road: ' : 'Fewer now: ') + on.map(function (k) { return k[0]; }).join(' and ') + '.' };
  }

  function one(raw, now) {
    var t = choices.plain(raw).toLowerCase().replace(/\bwhy not\b/, '').replace(/\b(?:do not|don'?t|not) ((?:\w+ ){1,2})so\b/, '$1not so').replace(/[.!?\s]+$/, '').trim(), found, look, colour, mood, time;
    if (!t) return null;
    GRUMBLE.forEach(function (g) { t = t.replace(g[0], g[1]); }); TOO.forEach(function (w) { t = t.replace(w[0], w[1]); });
    if (/\b(who|what) are you\b|\byour name\b/.test(t)) return { says: "I'm Remi. This is my workshop, and I change your game when you tell me.", pose: 'wave' };
    if ((found = name(t, raw))) return found;
    if ((found = kind(t, now) || road(t, now))) return found;
    if (/^(undo|go back|take (that|it) back|back)\b/.test(t)) return { act: 'undo', says: 'Taken back.' };
    if (/^redo\b/.test(t)) return { act: 'redo', says: 'There it is again.' };
    if (PLAY.test(t)) return { act: 'play', says: 'Have fun!' };
    if (/\b(show me (the )?way|play it yourself|you play|can (it|this) be won|is it possible)\b/.test(t)) return { act: 'way', says: 'Watch me.' };
    if (/\b(empty|blank|clear|new) (room|level|page)\b|\bclear (the )?(room|level)\b/.test(t)) return { changes: { room: rooms.empty() }, says: 'A clean room. Draw your first block. Undo brings the old one back.' };
    if ((found = SHELF.filter(function (s) { return s[0].test(t); })[0])) return { act: found[1], says: '' };
    if (/^((delete|remove|clear|erase|reset|empty) (everything|it all|all)|(clear|reset|empty) (the|my|this) (whole )?game)$/.test(t)) return { says: 'Shall I clear the room, or begin a new game? This one stays in your list.', offers: [{ label: 'Clear the room', say: 'clear the room' }, { label: 'A new game', act: 'new' }], pose: 'think' };
    var to = /^(?:(?:i|we|please|can|you|want|to|let'?s|give|me|make|it|play|start|begin|with|take|try|do|a|the|room|like|level|now) +)*(?:the +)?(first steps|climb|coin run|hall of hammers|long way)( +(?:room|level|please|one))*$/.exec(t);
    if (to) { to = Object.keys(all.starts).filter(function (k) { return all.starts[k].name.toLowerCase().replace(/^the /, '') === to[1]; })[0]; return { act: 'begin', start: to, says: '' }; }
    if (/^new game\b/.test(t)) return { act: 'new', says: 'A fresh game.' };
    if (/^((start|begin) (all )?over|begin again|start from (scratch|zero|nothing))( again)?$/.test(t)) return { says: 'Play it again from the start, or begin a new game? This one stays in your list.', offers: [{ label: 'Play again', act: 'play' }, { label: 'A new game', act: 'new' }], pose: 'think' };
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
    if (exact.whose(t)) return null;                                      // "slower foes" is no wish for a slower hero
    if ((found = noise(t) || exact.dial(t, now) || sound(t, now))) return found;
    if (words.does.test(t) || SIZE.test(t)) return null;                 // "he should shoot fire" is no wish for a fiery world
    look = pick(t, LOOKS); colour = pick(t, COLOURS);
    var into = /\b(?:change|turn|switch|swap|make)\b.*?\b(?:in)?to (.+)$/.exec(t);
    if (into && look && !colour) look = pick(into[1], LOOKS);             // "the frog to a cat" is no wish for the frog
    if ((look || (colour && HERO.test(t))) && NONE.test(t)) return LEAVE;
    if (/\b(play (as|with)|be|become|change to|switch to|(as|with) (a|the)|want (a|the)|use|choose|pick)\b/.test(t) && look) { found = { changes: { hero: { look: look } }, says: look === 'remi' ? "That's me! I'll bring my pencil." : all.heroes[look].name + ', ' + all.heroes[look].says + '.' }; }
    if (colour && (look || HERO.test(t) || SECOND.test(t))) {
      var second = SECOND.test(t), other = look && look !== now.hero.look, wears = all.heroes[look || now.hero.look], hero = look ? { look: look } : {};
      hero[second ? 'second' : 'main'] = colour;
      found = { changes: { hero: hero }, says: (other ? 'Here comes ' + wears.name + '. ' : '') + wears.zones[second ? 1 : 0][0] + ' in ' + all.colours[colour].name.toLowerCase() + '. Looks good.' };
      t = t.replace(TINTS, ' ');                                       // a lilac hero makes no lilac world
    }
    if (found) return world(t, found) || found;
    if (exact.counts(t) && (found = exact.things(t, now))) return found;
    if ((found = feel(t, now))) return found;
    if ((found = world(t))) return found;
    if (t.split(/\s+/).length < 4 && (found = exact.things(t, now))) return found;
    if (look && t.split(/\s+/).length < 4) return { changes: { hero: { look: look } }, says: all.heroes[look].name + ', ' + all.heroes[look].says + '.' };
    if (/\b(easier|easy|harder|difficult)\b|\bhard (game|level|room|one|mode)\b|\b(it|game|level|room) (very |really |so )?hard$/.test(t)) return exact.things(/easi|easy/.test(t) ? 'fewer foes' : 'more foes', now);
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
    if (!now.road) return heardOf(text, now, how);
    var t = low(text), touch = how && how.touch;                             // a road has no light and no room of one's own
    if (/^(how|what|where|when)\b.*\b(win|won|finish|beat|goal|the end|light|point)\b/.test(t)) return whole({ says: 'It has no end. See how far you come: every 100 metres stands a lamp, and a flag where you were at your best.', offers: [{ label: 'Play', act: 'play' }, { label: 'Show me', act: 'way' }] });
    if (/^(how|what|which)\b.*\b(play|control\w*|jump|keys?|buttons?|hit|cut|run|walk)\b/.test(t) && !/\b(high|fast|far)\b/.test(t)) return whole({ says: touch ? 'Tap Play. Jump jumps, and once more in the air. Hit cuts foes and boxes.' : 'He runs by himself. Z or space jumps, and once more in the air. X cuts foes and boxes.', offers: [{ label: 'Play', act: 'play' }, { label: 'Show me', act: 'way' }] });
    var a = heardOf(text, now, how);
    if (a.changes.room) { delete a.changes.room; if (!Object.keys(a.changes).length) return whole({ says: 'In an endless run there is no room to draw. The road lays itself, and Road has a dial for foes, boxes, spikes, holes and coins.', offers: [{ label: 'Open Road', act: 'open', tool: 'room' }, { label: 'Back to a room', say: 'back to a room' }] }); }
    return a;
  }
  function heardOf(text, now, how) {
    var raw = String(text || '').slice(0, 300).trim(), heard = words.abroad(raw), first, second, out, near, colour;
    if (!raw) return { says: 'Tell me what to change.', changes: {} };
    if (heard) raw = heard; else raw = words.quick(raw);
    if ((out = person(raw) || builders(raw, now) || exact.tell(low(raw), now) || words.answer(raw, how))) return whole(out);
    if (/^(why|who)\b(?! are you)/i.test(raw) && !/^why (not|don'?t (we|you))\b/i.test(raw)) return whole(words.unknown);
    first = parse(raw, now); second = heard ? raw : words.hear(raw, true);     // mistakes mended; what has none stays as it is
    if (!heard && second) { out = parse(second, now); if (out.missed <= first.missed && out.done >= first.done) { first = out; heard = raw = second; } }
    if (first.order && !heard && (second = words.hear(raw))) {               // not all of it was understood: is it half of another language?
      if ((out = words.answer(second, how))) return whole(out);
      out = parse(second, now);
      if (out.missed < first.missed || !first.done && out.done) { first = out; heard = raw = second; }
    }
    if (heard && (out = words.answer(heard, how))) return whole(out);
    if (heard && first.done && first.says) first.says = '"' + heard.slice(0, 60) + '": ' + first.says;
    if (first.act === 'open' || !first.order) return first;
    near = exact.whose(low(first.order)) || words.near(first.order, (colour = TINTS.exec(first.order), TINTS.lastIndex = 0, colour && colour[0])); out = first;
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
      return two.length === 2 && !PLAY.test(low(two[0])) && !exact.whose(low(p)) && !sound(p.toLowerCase(), now) && one(two[0], now) ? two : [p];
    }));
    if (naming) parts.push(raw.slice(naming.index));
    var all1 = parts.length > 1 ? null : one(raw, now), results = all1 ? [all1] : parts.map(function (p) {
      var r = one(p, state);
      if (r && r.changes) state = choices.change(state, r.changes);
      return r;
    }), missed = parts.filter(function (_, i) { return !results[i]; }), lost = [];
    parts.forEach(function (p, i) { var r = results[i], number = /(?:^|\s)\d+%?(?=\s|$)/.exec(p); if (number && r && !r.n && !r.act && r.changes && !r.changes.name) lost.push(number[0].trim()); });   // a number that nobody used is not swallowed
    if (results.some(function (r) { return r && r !== LEAVE; })) results = results.filter(function (r) { return r !== LEAVE; }); else if (results.indexOf(LEAVE) >= 0) results = [LEAVE];
    results.forEach(function (r) {
      if (!r) return;
      done.push(r.says); act = r.act || act; which = r.sound || which; begin = r.start || begin; pose = r.pose || pose; offers = r.offers || offers;
      Object.keys(r.changes || {}).forEach(function (k) {
        if (k === 'name' || k === 'room') changes[k] = r.changes[k]; else if (k === 'kind') changes.kind = r.changes.kind; else changes[k] = Object.assign(changes[k] || {}, r.changes[k]);
      });
    });
    if (!done.length) return { says: "I can't do that one here. The builders at Ghost Code can. Shall I write it down for them?", changes: {}, order: raw, pose: 'think', done: 0, missed: missed.length };
    var out = { says: done.filter(function (s, i) { return done.indexOf(s) === i; }).slice(0, 2).join(' '), changes: changes, done: done.length, missed: missed.length };
    if (offers) out.offers = offers;
    if (act) out.act = act;
    if (which) out.sound = which;
    if (begin) out.start = begin;
    if (pose) out.pose = pose;
    if (missed.length) { if (!exact.whose(low(missed[0]))) out.says += ' "' + missed[0].slice(0, 40) + '" I can\'t do here.'; out.order = missed.join(', '); }
    if (lost.length && !missed.length) out.says += ' With "' + lost[0] + '" I don\'t know what to do.';
    return out;
  }

  Remi.wish = wish;
  if (node) module.exports = wish;
})(typeof globalThis !== 'undefined' ? globalThis : this);
