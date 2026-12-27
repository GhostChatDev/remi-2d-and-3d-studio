/* What somebody says exactly: who is meant, which number, and what came of it.
     whose(t)           "make the foes slower": {says, offers} when a foe, a coin or a spike shall be different, not more or fewer; else null
     dial(t, now)       "jump 20", "10% higher", "music 3", "jump 4 blocks": {changes, says, n}; else null
     things(t, now)     "only 3 foes", "one more coin", "no spikes": {changes, says, n}; else null. counts(t): is a number or an amount asked for?
     tell(t, now)       "how high does he jump?": the number behind the dial; else null
     receipt(was, now)  what has changed, in a few words: "Speed 50 to 30". lines(was, now): all of it, one thing in each line
   t is plain and small (Remi.choices.plain). n: the number in it was used. With a percent sign "higher" and "faster" are real: 10% higher is 10% more height. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var choices = node ? require('./choices.js') : Remi.choices, rooms = node ? require('./room.js') : Remi.room, all = choices.all, TILE = all.room.tile;
  var say = function (label, wish) { return { label: label, say: wish || label }; }, re = function (s) { return new RegExp(s); };
  var KIND = [['f', 'foe', '(?:foes?|enem(?:y|ies)|monsters?|baddies|baddy|bad guys?|kettles?)'], ['o', 'coin', '(?:coins?|money|gold pieces|treasures?)'], ['^', 'spike', '(?:spikes?|traps?|thorns?)']];
  var THING = '(?:' + KIND.map(function (k) { return k[2]; }).join('|') + ')';

  // --- who is meant ---------------------------------------------------------------------------------------------------------------------------
  var TINT = 'turquoise|teal|aqua|cyan|blue|green|purple|violet|lilac|lavender|pink|rose|magenta|red|crimson|scarlet|orange|yellow|beige|brown|white|silver|gr[ae]y|black';
  // What a foe, a coin or a spike can be called and I cannot make it: [the words, how it is said, what else would help (softer, harder)].
  var BE = [
    ['fast(?:er|est)?|slow(?:er|ly|est)?|quick(?:er|ly)?|speed(?:y|ier)?', 'How fast the @ are', [say('A faster hero', 'faster')], [say('A slower hero', 'slower')]],
    ['hard(?:er)?|strong(?:er)?|weak(?:er)?|heav(?:y|ier)|soft(?:er)?|lighter|power(?:ful)?|tough(?:er)?|dangerous|deadly|damage|health|hearts?|lives|life|hp|strength|smart(?:er)?|clever(?:er)?|dumb(?:er)?|stupid(?:er)?|mean(?:er)?|angry|angrier|eas(?:y|ier)|difficult|sharp(?:er)?|blunt(?:er)?', 'How strong the @ are', [say('Harder blows', 'hit harder')], [say('Lighter blows', 'hit softer')]],
    ['big(?:ger)?|small(?:er)?|larger?|huge|tiny|giant|tall(?:er)?|fat(?:ter)?|thin(?:ner)?|long(?:er)?|short(?:er)?|wider?|size', 'How big the @ are', [say('Harder blows', 'hit harder')], []],
    [TINT + '|colou?r(?:ed|s|ful)?|looks?|scary|scarier|cute|cuter|pretty|prettier|ugly|uglier|shiny|invisible', 'How the @ look', null, null],
    ['loud(?:er)?|quiet(?:er)?', 'How loud the @ are, one by one,', [say('All sounds quieter', 'sounds quieter')], [say('All sounds louder', 'sounds louder')]],
    ['jump(?:s|ing)?|fly(?:ing)?|flies|swim(?:s|ming)?|chas(?:e|es|ing)|follow(?:s|ing)?|shoot(?:s|ing)?|throw(?:s|ing)?', 'What the @ do', [], []]
  ];
  var ALL = BE.map(function (b) { return b[0]; }).join('|'), THE = '(?: all| the| my| those| these| every| some)*';
  var LINK = '(?: (?:all|are|is|should|shall|must|can|could|will|would|be|been|get|gets|getting|become|to|too|so|that|which|who|much|way|very|really|even|a|an|bit|little|lot|more|less|with|have|has|had|need|needs|deal|do|does|not|move|moves|moving|run|runs|running|walk|walks|hit|hits|attack|attacks|fight|fights|strike|strikes|go|look|looks|of|\\d+%?|percent))*?';
  // Behind these he does something to them: "hit the foes harder" is about his blows.
  var TO = '\\b(?:hit|hits|hitting|kill|kills|killing|strikes?|beats?|fights?|punch|punches|attacks?|cuts?|smash|smashes|knocks?|push|pushes|stuns?|dodge|avoid|reach|over|than|from|on|at|past|against|near|behind|before|onto|between)' + THE + ' ';
  var BEFORE = re('\\b(?:' + ALL + ')(?: and \\w+)? ' + THING + '\\b'), BEHIND = re('\\b' + THING + LINK + ' (?:' + ALL + ')\\b'), OBJECT = re(TO + THING + '\\b');
  var OF = re('\\b(?:speed|strength|size|health|damage|colou?rs?|power|looks?|height|weight) (?:of|for)' + THE + ' ' + THING + '\\b'), DOWN = re('\\b(?:slow|speed|weaken|strengthen|shrink|enlarge|paint)(?: down| up)?' + THE + ' ' + THING + '\\b');
  var SOFTER = /\b(slow\w*|weak\w*|soft\w*|lighter|small\w*|tiny|easy|easier|less|fewer|lower|dumb\w*|stupid\w*|blunt\w*|reduce|shrink|short\w*|thin\w*|quiet\w*)\b|\b(too|not (so|as|that)) (fast|quick|strong|hard|big|large|heavy|tough|dangerous|difficult|smart|clever|powerful|loud|much)\b/, NOT_SOFTER = /\b(too|less) (slow|weak|easy|small|tiny|soft|dumb|stupid|quiet)\b/;
  function kind(t) { return KIND.filter(function (k) { return re('\\b' + k[2] + '\\b').test(t); })[0]; }

  function whose(t) {
    var what = kind(t), be, soft, offers, had;
    if (!what) return null;
    t = t.replace(/\b(gold|golden) (?=(coins?|money|pieces|treasures?)\b)/g, '');                                    // gold is what they are
    if (!(BEFORE.test(t) || OF.test(t) || DOWN.test(t) || BEHIND.test(t) && !OBJECT.test(t))) return null;
    be = BE.filter(function (b) { return re('\\b(?:' + b[0] + ')\\b').test(t); })[0] || BE[1]; soft = SOFTER.test(t) && !NOT_SOFTER.test(t); had = soft ? be[2] : be[3];
    if (what[0] === 'f') offers = be[2] ? [soft ? say('One foe less') : say('One more foe')].concat(had) : [{ label: 'See the heroes', act: 'open', tool: 'hero' }];
    else offers = (what[0] === 'o' ? [say('More coins')] : (soft ? [say('No spikes')] : []).concat(say('More spikes', 'add 3 spikes'))).concat(be[1].indexOf('loud') > 0 ? had : []);
    return { says: be[1].replace('@', what[1] + 's') + " I can't change." + (be[2] ? '' : " The hero's colours I can."), offers: offers };
  }

  // --- numbers --------------------------------------------------------------------------------------------------------------------------------
  var WORDS = { two: 2, three: 3, four: 4, five: 5, six: 6, seven: 7, eight: 8, nine: 9, ten: 10, eleven: 11, twelve: 12, fifteen: 15, twenty: 20, thirty: 30, fifty: 50, hundred: 100 };
  function digits(t) {
    return t.replace(/\b(two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|fifteen|twenty|thirty|fifty|hundred)\b(?! (times|players?|jumps?)\b)/g, function (w) { return WORDS[w]; });
  }
  /** Twice, half, three times: how much of what there is. */
  function times(t) {
    var m = /\b(\d+(?:\.\d+)?|two|three|four|five|ten) times\b|\b(\d+)x\b|\bx(\d+)\b/.exec(t);
    if (/\b(twice|double (the|his|my|as)|double (speed|volume|coins?|foes?|enemies|monsters?|spikes?))\b/.test(t)) return 2;
    if (/\btriple (the|his|my|as)\b|\btriple (speed|volume|coins|foes|enemies|spikes)\b/.test(t)) return 3;
    if (/\bhalf (the|his|my|as|so|of|speed|volume|jumps?|shak\w+)\b|\bhalve\b/.test(t)) return 0.5;
    return m ? +(WORDS[m[1]] || m[1] || m[2] || m[3]) : 0;
  }

  // --- the dials: feel from 0 to 100, music and sounds from 0 to 10 ---------------------------------------------------------------------------
  var DIAL = [['shake', /\b(shak(e|es|ing|y)|earthquake)\b/], ['jump', /\b(jump(s|ing|ed)?|hops?|leaps?)\b/], ['air', /\b(air|gravity|float(y|ier|ing|s)?|snapp(y|ier))\b/],
    ['blow', /\b(blows?|hits?|punch(es)?|strikes?|strength|stronger|weaker|power|weight)\b/], ['speed', /\b(speed|fast(er|est)?|slow(er|est)?|quick(er|est)?|runs?|running)\b/], ['jump', /\b(high(er|est)?|low(er|est)?)\b/]];
  var REAL = { jump: 'jump_height', speed: 'run_speed', blow: 'BLOW', shake: 'SHAKE' };
  var UP = /\b(more|higher|faster|quicker|louder|stronger|harder|heavier|snappier|up|increase|raise|add|plus|bigger|boost)\b/, LOWER = /\b(less|fewer|lower|slower|quieter|softer|weaker|lighter|calmer|smaller|shorter|floatier|down|decrease|reduce|minus|drop)\b/;
  var MOST = /\b(max(imum|imal)?|full|highest|fastest|loudest|strongest|hardest|top)\b|\bas (high|fast|quick|loud|hard|strong|much) as (possible|he can|you can|it goes)\b/, LEAST = /\b(zero|min(imum|imal)?|lowest|slowest|quietest|weakest|softest)\b|\bas (low|slow|quiet|soft|weak|little) as (possible|he can|you can|it goes)\b/;
  var USUAL = /\b(normal|default|standard|reset|usual)\b/;
  var short = function (n) { return String(Math.round(n * 10) / 10); };

  /** {n, unit, by}: the number in a wish. by: 1 or -1 when it says how much more or less, 0 when it says how much. */
  function number(t) {
    var m = /\bto (\d+(?:\.\d+)?) ?(%|percent|blocks?|tiles?|px|pixels?)?/.exec(t), sign = '', by;
    if (!m) { m = /(?:^|[\s:=(])([+-]?)(\d+(?:\.\d+)?)(?![\d.]| ?-?bit|[a-z]*d\b) ?(%|percent|blocks?|tiles?|px|pixels?)?/.exec(t); if (!m) return null; sign = m[1]; m = [m[0], m[2], m[3]]; by = sign ? (sign === '+' ? 1 : -1) : LOWER.test(t) ? -1 : UP.test(t) ? 1 : 0; }
    return { n: +m[1], unit: /^(%|per)/.test(m[2] || '') ? '%' : /^[bt]/.test(m[2] || '') ? 'block' : m[2] ? 'px' : '', by: by || 0 };
  }

  function dial(t, now) {
    var other = kind(t) && !re('\\b(?:than|over|past)' + THE + ' ' + THING + '\\b').test(t), f, num, key, music, loud;
    if (other || /\b(double|triple|second|wall|air) (jump|hop)/.test(t) && !/\b(double|triple) (the|his|my)\b/.test(t)) return null;
    t = digits(t); f = times(t); num = f ? null : number(t);
    if (!f && !num && !MOST.test(t) && !LEAST.test(t) && !USUAL.test(t)) return null;
    music = /\b(music|tune|song|melody)\b/.test(t); loud = /\b(sounds?|sfx|effects?|noises?)\b/.test(t);
    if (music || loud || /\b(volume|loud(er|est)?|quiet(er|est)?)\b/.test(t)) return /\b(fast|slow|quick)/.test(t) ? null : volume(t, now, num, f, music || !loud, loud || !music);
    key = DIAL.filter(function (d) { return d[1].test(t); })[0]; key = key && key[0];
    if (!key || num && (num.unit === 'block' || num.unit === 'px') && key !== 'jump') return null;
    return feel(t, now, key, num, f);
  }

  /** The place on a dial where a real number (height, speed, weight) comes nearest. */
  function nearest(feelNow, key, want) {
    var best = 0, off = Infinity;
    for (var v = 0; v <= 100; v++) { var d = Math.abs(real(feelNow, key, v) - want); if (d < off - 1e-9) { off = d; best = v; } }
    return best;
  }
  function real(feelNow, key, v) { var f = Object.assign({}, feelNow); f[key] = v; return choices.numbers(f)[REAL[key]]; }
  function measure(feelNow, key, v) {
    var n = REAL[key] ? real(feelNow, key, v) : 0;
    return { jump: ', ' + short(n / TILE) + ' blocks high', speed: ', ' + short(n * 60 / TILE) + ' blocks a second', air: v < 50 ? ', floaty' : v > 50 ? ', snappy' : '', blow: v === 50 ? '' : ', ' + short(n) + ' times the tested weight', shake: !v ? ', not a tremble' : v === 50 ? '' : ', ' + short(n) + ' times the tested shake' }[key];
  }

  function feel(t, now, key, num, f) {
    var is = now.feel[key], here = REAL[key] ? real(now.feel, key, is) : 0, want, to, end = '', c = {}, name = all.feel[key].name;
    if (f) { if (f > 1 && LOWER.test(t) || f > 1 && /\b(slow|low|soft|weak)\b/.test(t)) f = 1 / f; if (REAL[key]) want = here * f; else to = is * f; }
    else if (!num) to = USUAL.test(t) ? 50 : MOST.test(t) ? 100 : 0;
    else if (num.unit === 'block' || num.unit === 'px') want = (num.by ? here : 0) + (num.by || 1) * num.n * (num.unit === 'px' ? 1 : TILE);
    else if (num.by && num.unit === '%' && REAL[key]) want = here * (1 + num.by * num.n / 100);
    else to = num.by ? is + num.by * num.n * (key === 'air' && /\bfloat/.test(t) && num.by > 0 ? -1 : 1) : num.n;
    if (want !== undefined) {
      var low = real(now.feel, key, 0), high = real(now.feel, key, 100);
      if (want > high * 1.01 || want < low * 0.99) end = key === 'jump' ? (want > high ? 'Higher than ' + short(high / TILE) : 'Lower than ' + short(low / TILE)) + " blocks he can't jump. " : want > high ? 'That is as far as it goes. ' : 'Less than that is not on the dial. ';
      to = nearest(now.feel, key, want);
    }
    if (to > 100 || to < 0) end = to > 100 ? '100 is the most. ' : '0 is the least. ';
    to = Math.round(Math.min(Math.max(to, 0), 100)); c[key] = to;
    return { changes: { feel: c }, n: 1, says: end + (to === is ? name + ' is ' + to + ' already' : to + ' now') + measure(now.feel, key, to) + '.' };
  }

  function volume(t, now, num, f, music, loud) {
    var out = {}, end = '', one = function (key) {
      var is = now.sound[key], to;
      if (f) to = is * f; else if (!num) to = USUAL.test(t) ? all.first.sound[key] : MOST.test(t) ? 10 : 0;
      else if (num.by) { to = num.unit === '%' ? Math.round(is * (1 + num.by * num.n / 100)) : is + num.by * num.n; if (to === is) to += num.by; }
      else to = num.unit === '%' ? num.n / 10 : num.n;
      if (to > 10) end = '10 is the most. ';
      out[key] = Math.round(Math.min(Math.max(to, 0), 10));
    };
    if (music) one('music'); if (loud) one('loud');
    return { changes: { sound: out }, n: 1, says: end + [music ? 'Music ' + out.music : '', loud ? (music ? 'sounds ' : 'Sounds ') + out.loud : ''].filter(Boolean).join(', ') + ' of 10.' };
  }

  /** "How high does he jump?", "what is the speed?", "how many coins are there?" */
  function tell(t, now) {
    var m, key, what, n, open = function (label, tool) { return [{ label: label, act: 'open', tool: tool }]; };
    if (/^(so |and |ok |okay |hey |remi,? )*(how (high|fast|quick|hard|strong|heavy|loud|floaty|much)|what('s| is| are)?|whats)\b/.test(t) && !/\b(jump|hit|dash) (button|key)\b|\b(like|mean|happens|do|can|could|should|if|about)\b/.test(t)) {
      if (/\b(loud|volume)\b/.test(t)) return { says: 'Music ' + now.sound.music + ', sounds ' + now.sound.loud + ' of 10.', offers: open('Open Sound', 'sound') };
      key = kind(t) ? null : DIAL.filter(function (d) { return d[1].test(t); })[0]; key = key && key[0];
      if (key && /^\D*\b(high|fast|quick|hard|strong|heavy|floaty|much|speed|height|gravity|weight|strength|shake|jump|air|blow)\b/.test(t)) return { says: all.feel[key].name + ' is ' + now.feel[key] + measure(now.feel, key, now.feel[key]) + '.', offers: open('Open Feel', 'feel') };
    }
    if (/\bhow many\b/.test(t) && !/\b(can|could|should|do i)\b/.test(t) && (what = kind(t))) { n = rooms.count(now.room, what[0]); return { says: (n || 'No') + ' ' + what[1] + (n === 1 ? '' : 's') + ' in this room.', offers: open('Open Room', 'room') }; }
    return null;
  }

  // --- how many ---------------------------------------------------------------------------------------------------------------------------------
  var COUNTS = /\b(more|add|another|fewer|less|no|remove|delete|without|some|lots|give me|not enough|too (few|many|much)|half|halve|zero|increase|decrease|reduce|twice|double|triple|\d+)\b/;
  // Fed up with them: "kill all the foes", "take the spikes away". "Kill the foes faster" is about his blows.
  var ASKING = "^(?:(?:please|can you|could you|i want to|i want you to|let'?s|just|now) )*", GONE = '(?: please| (?:from|in|of) (?:the|this|my) (?:room|game|level|map))*$';
  var AWAY = re(ASKING + '(?:(?:kill|destroy|defeat|clear|erase|remove|delete|wipe out|get rid of|throw (?:out|away)|take (?:away|out))(?: off?)?' + THE + ' ' + THING + '|(?:take|throw|put)' + THE + ' ' + THING + ' (?:away|out|off))' + GONE);
  var ONE_LESS = re(ASKING + '(?:kill|destroy|defeat|erase|remove|delete|get rid of|throw (?:out|away)|take(?: away| out)?) (?:just |only )?(?:one|an?|another) (?:of (?:the|those) )?' + THING + '(?: away| out| off)?' + GONE);
  function counts(t) { return COUNTS.test(digits(t)) || AWAY.test(t) || ONE_LESS.test(t); }
  var NONE = /\b(no|none|zero|without|remove|delete|off|stop|kill all|take away)\b/, LESS = /\b(less|fewer|lower|smaller|reduce|decrease|not so|too (much|many|hard|strong))\b/, NO_COUNT = /\b(worth|points?|scores?|value|costs?|price|collect\w*|until|unlock\w*|seconds?|minutes?|to (win|open|finish|get)|when|if)\b/;
  function things(t, now) {
    var what = kind(t), n, f, room = now.room, before, want, next, after, name, many, made;
    if (!what || NO_COUNT.test(t) || /^((make|let|change|set)( the| my| all)?|(take|get|grab|catch|pick( up)?) the) [\w ]+$/.test(t) && !counts(t)) return null;
    t = digits(t); f = times(t); before = rooms.count(room, what[0]); name = function (k) { return k + ' ' + what[1] + (k === 1 ? '' : 's'); };
    n = /(?:^|[\s:=+-])(\d+)\b(?!%)/.exec(t); n = n ? +n[1] : re('\\b(?:one|another|an?)(?: single| new| extra| more| less| fewer| other)* (?:of |the )*' + what[2] + '\\b').test(t) ? 1 : 0;
    var said = n > 0 || /(?:^|\s)0\b/.test(t), takes = /\b(less|fewer|remove|delete|take|minus|without|kill|erase|lose|destroy|defeat|rid|throw)\b|(?:^|\s)- ?\d/.test(t), adds = /\b(more|add|another|extra|plus|additional|give me|put|place|send|new)\b|\+/.test(t) || !/\bone\b/.test(t) && re('\\ban? (?:\\w+ )?' + what[2] + '\\b').test(t);
    many = said || f;
    if (f) want = Math.ceil(before * f - 1e-9);
    else if (said && /\b(at most|no more than|not more than|up to|max(imum)?)\b/.test(t)) want = Math.min(before, n);
    else if (said && /\b(at least|min(imum)?|no (less|fewer) than|not (less|fewer) than)\b/.test(t)) want = Math.max(before, n);
    else if (said && !/\b(only|just|exactly)\b/.test(t) && (takes || adds)) want = before + (takes ? -n : n);
    else if (said) want = n;
    else want = NONE.test(t) || AWAY.test(t) ? 0 : before + (LESS.test(t) ? -1 : 1) * { f: 2, o: 6, '^': 3 }[what[0]];
    want = Math.max(want, 0);
    next = want < before ? rooms.fewer(room, what[0], before - want) : rooms.more(room, what[0], want - before, now.kind); after = rooms.count(next, what[0]); made = Math.abs(after - before);
    if (!made) return { n: 1, says: want === before && many ? 'There ' + (before === 1 ? 'is ' : 'are ') + (before ? name(before) : 'no ' + what[1] + 's') + ' already.' : want < before || !before && !want ? 'There is no ' + what[1] + ' left to take away.' : what[0] === 'f' && before >= all.room.foes ? 'Twelve foes are enough for one room.' : 'There is no good place left for another ' + what[1] + '. Draw some ground first.', pose: 'think' };
    var short_ = after < want ? ' More ' + (after >= all.room.foes && what[0] === 'f' ? 'a room does not hold.' : 'did not fit.') : '';
    return { changes: { room: next }, n: 1, says: !after ? 'All ' + what[1] + 's are gone.' : many && !takes && !adds || short_ ? (after < before ? 'That leaves ' : 'That makes ') + name(after) + '.' + short_ : after < before ? name(made) + ' less.' : made + ' more ' + what[1] + (made > 1 ? 's' : '') + ', where there was room.' };
  }

  // --- what came of it --------------------------------------------------------------------------------------------------------------------------
  var PAINTED = 'as painted';
  function tint(k) { return all.colours[k] ? all.colours[k].name.toLowerCase() : PAINTED; }
  /** What was drawn, in a few words: "Room: 8 new blocks near the light". Only where the signs are other ones than before. */
  function drawn(was, now, kind) {
    var a = was.join(''), b = now.join(''), wide = now[0].length, new_ = { '#': 0, '-': 0 }, gone = 0, solid = 0, xs = [], ys = [], out = [], i, at = function (r, s) { var i = r.join('').indexOf(s); return [i % wide, Math.floor(i / wide)]; }, many = function (n, what) { return n + ' ' + what + (n === 1 ? '' : 's'); };
    for (i = 0; i < b.length; i++) {
      if ('#-'.indexOf(a[i]) >= 0) solid++;
      if (a[i] === b[i] || '#-'.indexOf(a[i]) < 0 && '#-'.indexOf(b[i]) < 0) continue;
      if ('#-'.indexOf(b[i]) >= 0) new_[b[i]]++; else gone++;
      xs.push(i % wide); ys.push(Math.floor(i / wide));
    }
    var holes = function (r) { return (r[r.length - 1].match(/[^#]+/g) || []).length; }, gaps = holes(now) - holes(was), light = at(now, 'G'), start = at(now, 'P'), min = Math.min.apply(null, xs), max = Math.max.apply(null, xs), mid = (min + max) / 2, high = ys.reduce(function (n, y) { return n + y; }, 0) / (ys.length || 1);
    if (now.join() === rooms.empty(kind).join()) return ['Room: all empty now'];
    if (max - min > wide / 2 && (xs.length > solid / 3 || at(was, 'G').join() !== light.join() && at(was, 'P').join() !== start.join())) return ['Room: a whole new one'];
    if (gaps) out.push(gaps > 0 ? many(gaps, 'new gap') : many(-gaps, 'gap') + ' closed');
    else { if (new_['#']) out.push(many(new_['#'], 'new block')); if (new_['-']) out.push(many(new_['-'], 'new plank')); if (gone) out.push((out.length ? gone : many(gone, 'block')) + ' gone'); }
    if (out.length && max - min <= wide / 2) out[out.length - 1] += Math.abs(mid - light[0]) < 8 && Math.abs(high - light[1]) < 9 ? ' near the light' : Math.abs(mid - start[0]) < 8 && Math.abs(high - start[1]) < 9 ? ' near the start' : mid < wide * 0.38 ? ' on the left' : mid > wide * 0.62 ? ' on the right' : ' in the middle';
    if (at(was, 'G').join() !== light.join()) out.push('the light has moved'); if (at(was, 'P').join() !== start.join()) out.push('the start has moved');
    return out.length ? ['Room: ' + out.join(', ')] : [];
  }
  function lines(was, now) {
    var out = [], to = function (a, b, name) { if (a !== b) out.push((name ? name + ' ' : '') + a + ' to ' + b); }, bare = function (r) { return r.join().replace(/[of^yrBjks]/g, '.'); };
    if (was.name !== now.name) out.push('Name: ' + now.name);
    if (choices.kind(was) !== choices.kind(now)) out.push('Kind of game: ' + all.games[choices.kind(now)].name);
    if (was.road && now.road) Object.keys(now.road).forEach(function (k) { to(was.road[k], now.road[k], all.games[now.kind].road[k][0]); });
    if (was.bout && now.bout) Object.keys(now.bout).forEach(function (k) { to(was.bout[k], now.bout[k], all.games[now.kind].bout[k][0]); });
    if (was.halls && now.halls) Object.keys(now.halls).forEach(function (k) { to(was.halls[k], now.halls[k], all.games[now.kind].halls[k][0]); });
    if (was.gun && now.gun) Object.keys(now.gun).forEach(function (k) { to(was.gun[k], now.gun[k], all.games[now.kind].gun[k][0]); });
    to(all.heroes[was.hero.look].name, all.heroes[now.hero.look].name);
    (function (a, b) { if (a !== b && (was.hero.look === now.hero.look || now.hero.arm)) out.push('Weapon: ' + all.arms[b].name); })(armOf(was.hero), armOf(now.hero)); if (was.hero.gun !== now.hero.gun) out.push('Gun: ' + all.guns[now.hero.gun || 'pistol'].name);
    ['main', 'second'].forEach(function (k, i) { if (was.hero[k] !== now.hero[k]) out.push(all.heroes[now.hero.look].zones[i][0] + (tint(was.hero[k]) === PAINTED ? ': ' + tint(now.hero[k]) + ' now' : tint(now.hero[k]) === PAINTED ? ': as painted again' : ' ' + tint(was.hero[k]) + ' to ' + tint(now.hero[k]))); });
    to(all.times[was.world.time].name, all.times[now.world.time].name); to(all.moods[was.world.mood].name, all.moods[now.world.mood].name);
    Object.keys(all.feel).forEach(function (k) { to(was.feel[k], now.feel[k], all.feel[k].name); });
    if (was.sound.tune !== now.sound.tune) out.push('Tune: ' + all.tunes[now.sound.tune].name);
    to(was.sound.music, now.sound.music, 'Music'); to(was.sound.loud, now.sound.loud, 'Sounds');
    if (choices.kind(was) === choices.kind(now) && was.room.join() !== now.room.join()) {      // another kind brings a room of its own: its name says it already
      var n = out.length, own = bare(was.room) === bare(now.room) ? [] : drawn(was.room, now.room, now.kind); out = out.concat(own);
      if (!/whole|empty/.test(own[0])) KIND.concat(now.gun ? [['y', 'flyer'], ['r', 'stove']] : now.halls ? [['y', 'umbrella'], ['s', 'seat'], ['j', 'wing'], ['k', 'claw']] : []).forEach(function (k) { to(rooms.count(was.room, k[0]), rooms.count(now.room, k[0]), k[1][0].toUpperCase() + k[1].slice(1) + 's'); });
      if (now.gun && !/whole|empty/.test(own[0])) (function (a, b) { if (a !== b) out.push('The big one: ' + (!b ? 'gone' : !a ? 'here now' : b + ' of them')); })(rooms.count(was.room, 'B'), rooms.count(now.room, 'B'));
      if (n === out.length) out.push('Room changed');
    }
    (function (a, b) { if (JSON.stringify(a) !== JSON.stringify(b)) out.push(b.length > a.length ? 'Drawing: ' + b[b.length - 1].name : b.length < a.length ? 'A drawing less' : 'Drawing moved'); })(was.things || [], now.things || []);
    ['noises', 'moves'].forEach(function (part) {
      Object.keys(part === 'moves' ? Remi.choices.table() : all[part]).forEach(function (id) { if (JSON.stringify((was[part] || {})[id]) !== JSON.stringify((now[part] || {})[id])) out.push(part === 'noises' ? 'Sound: ' + all.noises[id] : 'Move: ' + Remi.choices.table()[id].name); });
    });
    return out;
  }
  function armOf(h) { return h.arm || all.heroes[h.look].arm; }
  function receipt(was, now) { var out = lines(was, now); return out.length < 4 ? out.join(', ') : out.slice(0, 2).join(', ') + ' and ' + (out.length - 2) + ' more'; }

  Remi.exact = { whose: whose, dial: dial, things: things, counts: counts, tell: tell, lines: lines, receipt: receipt };
  if (node) module.exports = Remi.exact;
})(typeof globalThis !== 'undefined' ? globalThis : this);
