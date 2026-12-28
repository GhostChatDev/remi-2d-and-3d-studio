/* "Tell Remi what to change". One seam: wish(text, now, how) -> {says, changes, act, tool, pose, offers, order}. how: {touch: true} on a phone.
     changes   a part of remi.json, for example {feel: {jump: 70}}. Whoever uses it sends it through Remi.choices.change(), which checks and clamps it.
     act       a thing to do instead of a change: undo, redo, play, way, new, copy, drop, back, great, keep, moves, dance, noise, surprise, open (then `tool` says which)
     offers    buttons under his words, as words.js describes them: the nearest thing he can do
     order     the words that nobody here can do; the page offers them to the builders of Ghost Code, and only a tap puts them on their list
   Today honest word rules fill it, nothing thinks in here. Whatever answers one day has to answer in the same shape. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var choices = node ? require('./choices.js') : Remi.choices, rooms = node ? require('./room.js') : Remi.room, words = node ? require('./words.js') : Remi.words, exact = node ? require('./exact.js') : Remi.exact, named = node ? require('./named.js') : Remi.named, all = choices.all;
  var pick = function (text, of) { for (var i = 0; i < of.length; i++) if (of[i][0].test(text)) return of[i][1]; return null; };

  var TIMES = [[/\b(too|less|(not|n't) (so|that|as|too)) (dark(er)?|gloomy)\b/, 'noon'], [/\b(too|less|(not|n't) (so|that|as|too)) (bright(er)?|sunny|light)\b/, 'evening'],
    [/\b(night|midnight|dark(er)?|moon(light|lit)?|stars?)\b/, 'night'], [/\b(evening|sunset|dusk|sundown)\b/, 'evening'], [/\b(noon|midday|daytime|day|bright(er)?|sunny|daylight)\b/, 'noon'], [/\b(morning|dawn|sunrise|early)\b/, 'morning']];
  var MOODS = [[/\b(mist(y)?|fog(gy)?|harbou?r|teal)\b/, 'mist'], [/\b(meadow|forest|grass(y)?|spring|jungle|wood(s)?|swamp)\b/, 'meadow'], [/\b(ember|lava|fire|fiery|autumn|desert|volcano|warm(er)?|hot)\b/, 'ember'], [/\b(lilac|dream(y)?|magic(al)?|fairy|candy)\b/, 'lilac']];
  var WORLDCOLOURS = [[/\b(teal|blue|cold)\b/, 'mist'], [/\bgreen\b/, 'meadow'], [/\b(red|orange|brown|rust)\b/, 'ember'], [/\b(purple|violet|pink|lilac)\b/, 'lilac']];
  var COLOURS = [[/\b(night|dark|navy) blue\b/, 'night'], [/\b(turquoise|teal|aqua|cyan|sea)\b/, 'sea'], [/\bblue\b/, 'sky'], [/\bgreen\b/, 'leaf'], [/\b(purple|violet|lilac|lavender)\b/, 'lilac'], [/\b(pink|rose|magenta)\b/, 'rose'],
    [/\b(red|crimson|scarlet)\b/, 'red'], [/\borange\b/, 'orange'], [/\b(gold(en)?|yellow)\b/, 'gold'], [/\b(sand|beige|brown|tan|cream)\b/, 'sand'], [/\b(white|snow|silver|gr[ae]y)\b/, 'snow'], [/\b(black|coal)\b/, 'coal']];
  var LOOKS = [[/\b(remi|frog)\b/, 'remi'], [/\b(wanderer|traveller|traveler|swordsman)\b/, 'wanderer'], [/\b(tin|knight|robot|armou?r man)\b/, 'tin'], [/\b(nettle|rogue|thief|assassin|ranger)\b/, 'nettle'], [/\b(mira|duell?ist|swordswoman)\b/, 'mira'], [/\b(bram|(?:black)?smith|viking|dwarf|barbarian)\b/, 'bram'], [/\b(ysa|witch|wizard|mage|sorceress)\b/, 'ysa'], [/\b(rook|lightning boy|storm boy)\b/, 'rook'], [/\b(vesper|ninja|shadow)\b/, 'vesper']];
  var UNDO = /^(?:undo|go back|take (?:that|it) back|back)(?:,? (?:(?:the )?(?:last|changes?|last change)|to (?:before|normal|how it (?:was|used to be)|the way it was)|bro|dude|man|ok|okay|no|remi|lol|i (?:do not|don'?t) (?:like|want) (?:it|that|this)|i hate (?:it|that|this)|it was (?:better|nicer|good)(?: before)?|(?:it|that|this) (?:was|is|looks?|looked) .*|i liked .*|thanks?|thank you|sorry|it|that|this|please|again|make|now|all|everything|one step|a step|(?:the|my|your|that|this) (?:last|latest|previous)(?: \w+)?|(?:the|that) (?:change|step|thing)|what (?:you|i) .*|i just .*|i did|just))*$/;
  var AROUND = /\b(?:in|into|through|on|under|inside|before|behind) (?:an? |the |his |her |its |my |some )?(?:(?:very|all|dark|light|deep|bright) )*[a-z]+ (?:world|place|sky|room|castle|cave|forest|land|background|air|mist|fog)\b/;
  var SECOND = /\b(apron|pencil|scarf|feather|cape|plume|lining|ribbon|second colou?r)\b/;
  var HERO = /\b(hero|him|he|his|her|she|character|player|skin|coat|jacket|armou?r|hood|cape|knight|frog|remi|tin|nettle|mira|bram|ysa|rook|vesper|wanderer|suit|clothes)\b/;
  var TUNES = [[/\b(pond|moonlit|slow(er)?|calm(er)?|gentle(r)?|sad(der)?)\b/, 'pond'], [/\b(clock(work)?|tick(ing)?|hurr(y|ies)|tense|scary)\b/, 'clock'], [/\b(run|harp|quick(er)?|fast(er)?|first|happ(y|ier))\b/, 'run']];
  // "Low jumps" are lower ones, but "higher over the small wall" is higher: the small words only count where nobody says more.
  var FEWER = /\b(less|fewer|lower|smaller|slower|softer|weaker|lighter|quieter|shorter|down|reduce|decrease|halve|zero|not so|too (much|many|high|fast|loud|hard|strong))\b/, SMALL = /\b(low|small|tiny|short)\b/, RATHER = /\b(more|higher|high|bigger|larger|longer|faster|harder|stronger|louder|increase|raise|up)\b/;
  var LESS = { test: function (t) { return FEWER.test(t) || SMALL.test(t) && !RATHER.test(t); } }, NONE = /\b(no|none|without|remove|delete|off|stop|kill all)\b/, MUCH = /\b(much|way|a lot|far|very|really|lots|super|mega|ultra|extremely|insanely)\b/, BIT = /\b(bit|little|slightly|touch)\b/;
  /** "Do not ...": then nothing is done. "Not enough" and "not so dark" are wishes like any other. */
  /* A wish for an own move: only when every word belongs to it, because "a dancing dragon" is something else. */
  var PLAIN = /^((please|can|could|you|i|we|want|need|would|like|to|let|make|have|give|do|does|change|edit|draw|create|add|new|own|custom|a|an|the|my|his|her|their|its|him|he|she|they|them|it|remi|hero|character|frog|some|more|at|when|wins?|won|end|light|and|then|danc(e|es|ing)|cheers?|celebrat(e|es|ion)|victory|animat(e|es|ion|ions)|moves?|poses?|key ?frames?)( |$))+$/;
  var NOT = /\b(do not|don'?t|never|not(?! (so|as|that|too|enough|more than|less than|fewer than)\b))\b/, ENOUGH = /\benough\b/, WANTS = /\b(want|need|any|shake|shaking)\b/;
  var TINTS = /\b((dark|light|bright|pale|deep|night|navy) )?(turquoise|teal|aqua|cyan|blue|green|purple|violet|lilac|lavender|pink|rose|magenta|red|crimson|scarlet|orange|gold(en)?|yellow|sand|beige|brown|tan|cream|white|snow|silver|gr[ae]y|black|coal)\b/g;

  var SIZE = /\b(big|bigger|small|smaller|larger|tiny|huge|taller|fat(ter)?|size)\b.*\b(hero|him|he|frog|remi|knight|witch|character|player)\b|\b(hero|him|he|frog|remi|knight|witch|character|player)\b.*\b(bigger|smaller|larger|taller|fatter|tiny|huge)\b(?!.*\bjump)/;
  /** "Not many", "not that many", "not so much": one step fewer, as after "too many". */
  var FEW = /\bnot (?:(?:so|that|very|all that) )?(?:many|much|a lot|lots) (?=(?:of )?(?:the )?(?:foes|enemies|monsters|kettles|coins|money|spikes|traps|thorns|boxes|crates|holes|gaps|pits|flyers|stoves|sparks|shak\w+|recoil|noise|music|gravity)\b)/g;
  /** "Too slow" asks for the opposite of slow. */
  var TOO = [[/\b(music|tune|song|volume|sounds?|noise)\b(.*?)\btoo low\b/, '$1$2louder'], [/^(?:(?:it|that|this) ?(?:is|'?s) )?(?:way |much )?too high$/, 'jump lower'], [/\btoo (slow|sluggish)\b/, 'faster'], [/\btoo fast\b/, 'slower'], [/\btoo (quiet|silent)\b/, 'louder'], [/^(?:he|she|it|that|(?:the|my) (?:hero|frog|knight|witch))(?: is|'?s) (?:way |much )?too (?:weak|soft)$/, 'hits harder'], [/^(?:he|she|it|that|(?:the|my) (?:hero|frog|knight|witch))(?: is|'?s) (?:way |much )?too strong$/, 'hits softer'], [/\btoo (weak|soft)\b/, 'harder'], [/\btoo (floaty|snappy)\b/, 'less $1'], [/\btoo (low|small|short|little|tiny)\b/, 'higher'],
    [/\btoo (sad|calm|gentle)\b/, 'happier'], [/\btoo (tense|scary)\b/, 'calmer'], [/\btoo (easy|simple)\b/, 'harder'], [/^(it|this|that|the game|the room)?( is|'?s)? ?(way |much |just )?too (hard|difficult)$/, 'easier']];
  /** "He is slow" is no wish for a slow hero. Whoever says that something is so, and not that it shall be so, wants the other. */
  var IS = "(?: is| are| feels?| seems?| sounds?|'?s|'?re)(?: so| very| really| quite| pretty| rather| still| just| always| a bit| a little| way| much| far| too)* ", GAME = '(?:it|this|that|the|everything|(?:the|my|this|that|our) (?:game|room|level|way|climb))', HIM = '(?:he|she|(?:the|my|this) (?:hero|character|player|frog|knight|witch|wanderer))';
  var GRUMBLE = [['(' + GAME + ')' + IS + '(?:hard|difficult)', 'easier'], ['(' + GAME + ')' + IS + '(?:easy|simple)', 'harder'], ['(' + HIM + '|' + GAME + '|(?:the|this) (?:music|tune|song))' + IS + '(?:slow|sluggish)', '$1 faster'],
    ['(?:the|his|her|my) (?:jumps?|hops?|jumping)' + IS + '(?:low|small|short|tiny|weak)', 'jump higher'], ['(?:' + HIM + '|(?:the|his|her|my) (?:blows?|hits?|punch(?:es)?|sword|strikes?))' + IS + '(?:weak|soft|light)', 'hits harder'],
    ['((?:the |my )?(?:music|tune|song|sounds?|volume))' + IS + 'low', '$1 louder'], ['((?:the |my )?(?:music|tune|song|sounds?|volume))' + IS + 'high', '$1 quieter'], ['(\\w+(?: \\w+)?)' + IS + 'loud', '$1 quieter'], ['(\\w+(?: \\w+)?)' + IS + '(?:quiet|silent)', '$1 louder']].map(function (g) { return [new RegExp('^' + g[0] + '$'), g[1]]; });
  /** "It is so dark" is a complaint too. "Make it very dark" is none. */
  var SODARK = /^(?:it|this|that|everything|the (?:game|room|world|screen|place))(?: is|'?s) (?:so|very|really|much) (dark|gloomy|bright)$/;
  /* A complaint with nobody in it ("so slow", "very shaky", "a bit dark"), said as what is wished instead. Only as a whole line: as half of one ("make it night, so dark") these words say how much is wished. */
  var OTHERWAY = { slow: 'faster', fast: 'slower', loud: 'quieter', quiet: 'louder' }, ITIS = "(?:it'?s|it is|everything is|the (?:screen|game|room|world) is)";
  var MOAN = [[new RegExp('^(?:' + ITIS + ' )?(so|a bit|a little|kinda|kind of) (slow|fast|loud|quiet)$'), function (all, how, what) { return how === 'so' && what === 'fast' ? all : (how === 'so' ? '' : 'a bit ') + OTHERWAY[what]; }],   // "so fast" is cheered: he shall be
    [new RegExp('^(?:(?:' + ITIS + ' )?(?:so|very|really|too|way too|much too|a bit|a little) shaky|' + ITIS + ' shaky)$'), 'less shake'],
    [/^(?:(?:it|everything|the (?:screen|game|room)) )?(?:is )?(?:shakes|shaking) (?:so|very|really) much$/, 'less shake'],
    [new RegExp('^(?:' + ITIS + ' (?:(?:a bit|a little|kinda|kind of) )?|(?:a bit|a little|so|kinda|kind of) )(dark|gloomy|bright)$'), 'too $1']];
  var SOMANY = /^(?:(?:there are|there'?s|that'?s|it'?s) )?so many (holes|gaps|pits|spikes|traps|thorns|foes|enemies|monsters|boxes|crates)$/;
  /* "I don't want flyers" asks for them to go, unlike any other "don't ...". */
  var GONE = /^(?:no,? )?(?:i|we) (?:really )?(?:don'?t|do not) (?:want|need) (?:to have )?(?:any(?! ?more) |the |a |an |no )?(?:flyers?|stoves?|boss|big one|foes?|enem(?:y|ies)|monsters?|kettles?|coins?|spikes?|traps?|holes?|gaps?|pits?|box(?:es)?|crates?|music|tune|sounds?)(?: at all| please| in (?:my|the) game)*$/;
  /* "don't call it Bob" refuses the name, "i don't know, call it Moss" does not: the "don't" must stand right before the naming word. */
  var UNNAMED = /\b(?:do not|don'?t|never)\s+(?:(?:you|we|ever|want|it|to|my|the|game|be)\s+)*$/i, NOTNAMED = { says: 'Then the name stays.', pose: 'think', stays: true };
  // "add a boss called Grog": that names the boss, not the game.
  var ELSES = /\b(?:boss|dog|cat|pet|bird|friend|level|stage|foe|enemy|monster|sword|blade|town|village|castle|map|song|character|villain|king|queen|horse|dragon|weapon|item|shop|wizard|witch|knight|frog|wanderer|hero|unicorn|robot|ghost|fish|rabbit|bunny|princess|prince|sister|brother)(?: that is| who is| that'?s)? called\b/i;
  /* It becomes B and no longer is A: "from night to day", "turn the green skin red", "the knight instead of the frog", "day, not night". Then A is left out, so that nobody takes it for the wish. */
  var OLD = [TIMES, MOODS, COLOURS, LOOKS], both = function (a, b) { return OLD.some(function (f) { return pick(a, f) && pick(b, f); }); };
  var strip = function (t, of) { of.forEach(function (r) { t = t.replace(new RegExp(r[0].source, 'g'), ' '); }); return t; };
  function became(t) {
    var m;
    t = t.replace(/^instead of (?:the |an? )?\S+(?: \S+)?? (?=(?:make|use|play|give|put|have|turn|let|i want)\b)/, '').replace(/,? (?:instead of|rather than) .+$/, '').replace(/\bfrom (?:the |an? )?\S+(?: \S+)? (?=(?:in)?to )/, '');
    if ((m = /^(.*\b(?:change|turn|switch|swap|make|transform)\b)( .+?) ((?:in)?to .+)$/.exec(t) || /^(.*\b(?:replace|swap|exchange|switch)\b)( .+?) ((?:with|for|by) .+)$/.exec(t))) { OLD.forEach(function (f) { if (pick(m[3], f)) m[2] = strip(m[2], f); }); t = m[1] + m[2] + ' ' + m[3]; }
    if ((m = /^(.*\bmake )(?:the |my )?\w+ (an? .+)$/.exec(t)) && both(t.slice(0, -m[2].length), m[2])) t = m[1] + 'him ' + m[2];
    if ((m = /^(.+?),? (?:and )?not (.+)$/.exec(t)) && both(m[1], m[2])) t = m[1];
    return t.replace(/\s+/g, ' ').trim();
  }
  /* A thing asked for by name ("a fire sword", "a dog that glows in the dark") is not the air of the place. What is left when these words are gone is that thing. */
  var ASKED = /\b(?:add|put|give (?:him|her|me|us|it)|(?:i|we) (?:want|need|have)(?: to have)? an?|like an?|there (?:is|should be) an?)\b|^(?:an?|some) /, AIR = /\b(?:please|can|could|you|i|we|want|need|would|like|to|have|be|is|it|there|should|add|put|give|make|me|us|him|her|my|his|the|an?|some|more|lots?|full|of|in|on|at|by|with|and|for|all|very|really|so|bit|little|nice|beautiful|cool|calm|quiet|peaceful|cosy|cozy|romantic|clear|late|big|deep|kind|sort|world|place|sky|room|game|level|background|mood|air|colou?rs?|time|look|feeling|feel|light|scene|theme|style|one|rain(?:y)?|here|everywhere|now)\b/g;
  var athing = function (t) { return ASKED.test(t) && /[a-z]/.test([TIMES, MOODS, COLOURS].reduce(strip, t).replace(AIR, ' ').replace(/[^a-z]/g, '')); };
  /** "Knight at night", "night witch", "witch in the mist": who, and when or where, and not a word more. "Dark knight" may be a black one, so that stays open. */
  var atnight = function (t) { return /\b(?:frog|froggy|wanderer|swordsman|knight|witch|wizard)\b/.test(t) && (/\b(?:night|midnight|evening|sunset|dusk|noon|midday|morning|dawn|sunrise)\b/.test(t) || /\b(?:at|in)\b/.test(t)) && (pick(t, TIMES) || pick(t, MOODS)) && !/[a-z]/.test([TIMES, MOODS, LOOKS].reduce(strip, t).replace(AIR, ' ').replace(/[^a-z]/g, '')); };
  var OTHER = /\b(fire|fiery|lava|ice|icy|snow|frost|water|magic(al)?|shadow|stone|dream|fairy|forest|jungle|desert) (foes?|enem(y|ies)|monsters?|coins?|spikes?|traps?)\b/, THINGS = '(?:foes?|enem(?:y|ies)|monsters?|coins?|money|spikes?|traps?|thorns?|box(?:es)?|crates?|holes?|gaps?|pits?)', LISTED = '(?:' + THINGS + '|music|sounds?|shak(?:e|ing))';
  var ELSEWHERE = new RegExp('^(?:(?:please|can you|could you|i want to) )*(?:move|shift|hide|swap|exchange|switch|bring(?! back)|push)\\b.*\\b' + THINGS + '\\b(?! back)'), KEPT = new RegExp('^(?:keep|leave) (?:(?:the|my|his|her|all|these|this) )*(?:' + LISTED + '|tune|song|hero|frog|knight|witch|wanderer|colou?rs?|world|night|day|morning|evening|sky|room|jumps?|speed|feel)(?: (?:please|there|in|the same|(?:as|like|the way) .*))?$');
  var WHYNOT = /(^|[,.;!?] *)((?:(?:hey|hi|ok|okay|so|and|but|please|remi)[,!]? +)*)why (?:don'?t|do not) (?:you|we) /gi;          // "why don't you add coins" is a wish for coins. Only where a sentence begins: "call it Why Don't We Jump" is a name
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
    var own = /^(?:(?:hi|hey|hello|i)[, ]+)*(?:my name(?: is|'?s)|(?:please )?call me|(?:i am|i'?m) (?:called|named)) +([^,.!?]+)/i.exec(raw), his = !own && (/\b(?:his|her|he|she|(?:the|my) (?:hero|character|player|frog|knight|witch)(?:'?s)?) (?:name(?: is| should be|'?s)|(?:is|should be) (?:called|named)) +([^,.!?]+)$/i.exec(raw) || /^(?:please )?(?:call|name) (?:him|her|(?:the|my) (?:hero|character|player|frog|knight|witch)) +([^,.!?]+)$/i.exec(raw)), more = his && /^(.+?) and (?=(?:make|give|let|put|add|remove|turn|change) )/i.exec(his[1]);
    if (more) return null;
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

  var RENAME = /^(?:(?:please|can you|could you|i want(?: to)?|i need|give (?:it|me)|change|edit|pick|choose|new|another|other|different|better|a|the|my|its|game(?:'?s)?) )*(?:(?:name|title)(?: of (?:the|my|this) game)?|rename(?: (?:it|this|(?:the|my|this) game))?)(?: please)?$/;
  var NONAME = /^(?:(?:a|an|a bit|not|too|so|very|really|just|quite|something|completely) )*(?:boring|bad|ugly|stupid|silly|dumb|lame|terrible|awful|horrible|wrong|weird|good|nice|cool|great|funny|long|short|small|big|better|cooler|nicer|funnier|shorter|longer|bigger|smaller|different|else|new|gone)(?: (?:one|name|title))?$/;
  function name(t, raw) {
    if (RENAME.test(t)) return { act: 'open', tool: 'name', says: 'Here. Type a new one, or take one of mine.' };
    if (ELSES.test(raw) && !/\b(?:call|name|rename) (?:it|this|that|my game|the game|the title)\b/i.test(raw)) return null;
    var m = /\b(?:call|name)\s+(?:it|this|that|my game|the game|the title)\s+(.+)$/i.exec(raw) || /\b(?:title|name)(?:\s*:|\s+(?:is|to|should be)\s)\s*(.+)$/i.exec(raw) || /\bcalled\s+(.+)$/i.exec(raw) || /\brename\s+(?:it|this|my game|the game)?\s*(?:to\s+)?(.+)$/i.exec(raw);
    if (!m) return null;
    if (/^(can|could|would|will)\b/i.test(t)) m[1] = m[1].replace(/\?+\s*$/, '');
    var wanted = choices.plain(m[1]).replace(/^["'\u201c]+|["'\u201d.!,]+$/g, '').trim(), got = choices.word(wanted);
    if (!wanted) return null;
    if (/^[a-z]/.test(wanted) && NONAME.test(low(wanted))) return { act: 'open', tool: 'name', says: 'Then we find a better one. Type it, or take one of mine.' };
    if (/^(too|not|so|very)\b/i.test(wanted) && !/\b(call|name) (it|this|that|my|the)\b|\bcalled\b/i.test(raw)) return null;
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
    if (/\b(shak(e|es|ing|y)|earthquake|trembl\w*)\b/.test(t)) { if (NONE.test(t) || named.fedup.test(t) && !/\bmore\b/.test(t)) move('shake', -100, 'Not a tremble left.'); else move('shake', less ? -n : n, less ? 'Calmer now.' : 'Hold on tight!'); }
    else if (/\b(double|triple|second|wall|air) (jump|hop)/.test(t)) return null;
    else if (/\bgravity\b/.test(t)) { if (!less && !/\b(more|higher|high|strong(er)?|heav(y|ier)|increase|up)\b/.test(t)) return /\b(flip|reverse|invert|upside|turn|switch)\b/.test(t) ? null : { act: 'open', tool: 'feel', says: 'In the air: floaty to the left, snappy to the right.' }; if (NONE.test(t)) move('air', -100, 'As floaty as he goes.'); else move('air', less ? -n : n, less ? 'Floaty, like a leaf.' : 'Snappy! Up and down like a spring.'); }
    else if (/\bfall(s|ing)?\b/.test(t) && /\b(slow(er|ly)?|soft(er|ly)?|gentl[ey]|less fast)\b/.test(t)) move('air', -n, 'Floaty, like a leaf.');
    else if (/\b(jump(s|ing)?|hop(s)?|leap(s)?)\b|^(much |a bit |a little |not so |less |very )*(high|low)(er)?$/.test(t) && !/\b(float|snap)/.test(t)) { if (NONE.test(t) && !/\b(high|much|far|often|low|so|too|more|less)\w*\b/.test(t)) { move('jump', -100, 'As low as he can. Without any jump he would not get to the light.'); return out; } move('jump', less ? -n : n, less ? 'Lower jumps now. Try one.' : 'He jumps higher now. Try it!'); }
    else if (/\b(float(y|ier)?|moon jump|feather|glide)\b/.test(t)) move('air', less ? n : -n, less ? 'Less floating.' : 'Floaty, like a leaf.');
    else if (/\b(snap(py|pier)|crisp(er)?|heavy jump|falls? faster)\b/.test(t)) move('air', less ? -n : n, less ? 'Softer in the air.' : 'Snappy! Up and down like a spring.');
    else if (/\b(fast(er)?|quick(er)?|speed(y)?|speed up|slow(er)?|slow down|run(s|ning)?)\b/.test(t) && !/\b(music|tune|song)\b/.test(t)) { if (/\b(no|stop|without) (the )?(run|runs|running|speed)\b(?!.*\b(fast|quick|much|so)\b)/.test(t)) return null; var slow = less || /\bslow/.test(t); move('speed', slow ? -n : n, slow ? 'A bit of a stroll.' : 'Quick feet!'); }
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
    var alone = /\b(sounds?|noises?|loud(er)?|quiet(er)?|mute|silent)\b/.test(t) && (NONE.test(t) || /\b(mute|silent|loud(er)?|quiet(er)?)\b/.test(t)) && !/\b(music|tune|song|volume)\b/.test(t) && pick(t, HEARD);
    if (alone && alone !== 'step') return { says: 'How loud one sound is by itself I can\'t change. I can make all of them quieter, or give this one another ring.', offers: [{ label: 'All sounds quieter', say: 'sounds quieter' }, { label: all.noises[alone], act: 'noise', sound: alone }], pose: 'think' };
    if (/\b(gun|shots?|shoot\w*|bullets?|sparks?|boss|flyers?|stoves?)\b/.test(t) && /\b(loud(er)?|quiet(er)?|mute|silent)\b/.test(t) && !/\b(music|tune|song|volume)\b/.test(t)) return { says: 'How loud that one is by itself I can\'t change. I can make all sounds louder or quieter.', offers: [{ label: 'All sounds quieter', say: 'sounds quieter' }, { label: 'All sounds louder', say: 'sounds louder' }], pose: 'think' };
    var id = /\b(sounds?|noise)\b/.test(t) && !/\b(music|tune|song|loud(er)?|quiet(er)?|volume)\b/.test(t) && !NONE.test(t) && pick(t, HEARD), kind = id && pick(t.replace(/^.*?\b(sounds?|noise)\b/, ''), LIKE), n = {};
    if (!id) return null;
    if (!kind) return { act: 'noise', sound: id, says: all.noises[id] + ': take a kind, turn the dials, or let the dice choose.' };
    n[id] = { kind: kind, high: 50, long: 50, slide: 50, rough: 50 };
    return { changes: { noises: n }, act: 'noise', sound: id, says: all.noises[id] + ' sounds new. Listen.', pose: 'cheer' };
  }

  function sound(t, now) {
    if (!/\b(music|tune|song|sounds?|loud(er)?|quiet(er)?|volume|noises?|melody|unmute|mute|silence|silent)\b/.test(t)) return null;
    var none = NONE.test(t) && !/\bno (more|less) than\b/.test(t) || /\b(kill|mute|silence|silent|cut)\b/.test(t), both = !/\b(music|tune|song|melody|sounds?|noises?)\b/.test(t), music = both || /\b(music|tune|song|melody)\b/.test(t), out = {}, up = /\b(loud(er)?|up|more|increase|raise)\b/.test(t) && !LESS.test(t), down = LESS.test(t) || /\b(quiet(er)?)\b/.test(t);
    var tune = pick(t, TUNES), first = all.first.sound;
    if (/\bunmute\b|\b(turn|switch|put) on\b|\b(on|back|on again)$/.test(t) && !none && !tune) {
      if (music && now.sound.tune === 'none') out.tune = first.tune; if (music && !now.sound.music) out.music = first.music; if ((!music || both) && !now.sound.loud) out.loud = first.loud;
      return Object.keys(out).length ? { changes: { sound: out }, says: 'There it is again.' } : { says: (music && !both ? 'The music is' : 'The sound is') + ' on already.', offers: [{ label: 'Louder', say: 'louder' }], pose: 'think' };
    }
    if (/^(just |only )+(the )?(music|tune|song)$|^(the )?(music|tune|song) only$/.test(t)) return { changes: { sound: { loud: 0 } }, says: now.sound.loud ? 'Only the tune. No steps, no blows.' : 'Only the tune, that is all.' };
    if (/^(just |only )+(the )?sounds?$/.test(t)) return { changes: { sound: { tune: 'none' } }, says: 'No tune. Only steps and blows.' };
    if (both && none) return { changes: { sound: { tune: 'none', loud: 0 } }, says: 'Not a sound any more.' };
    if (music && !both && none) return { changes: { sound: { tune: 'none' } }, says: 'No tune. Only steps and blows.' };
    if (!music && none) return { changes: { sound: { loud: 0 } }, says: now.sound.tune === 'none' || !now.sound.music ? 'Not a sound.' : 'No steps and no blows any more. The tune plays on.' };
    if ((up || down) && !(music && !both && tune && !/\b(loud|quiet)/.test(t))) {
      if (music) out.music = now.sound.music + (up ? 2 : -2);
      if (!music || both) out.loud = now.sound.loud + (up ? 2 : -2);
      return { changes: { sound: out }, says: up ? 'Louder.' : 'Quieter.' };
    }
    if (!music || !tune && !/\b(other|another|new|next|change|different|boring|swap|switch|bad|ugly|annoying|hate)\b|^(play |some |the |a |please )*(music|tune|song|melody)( please)?$/.test(t)) return null;
    if (!tune || tune === now.sound.tune) { var ids = Object.keys(all.tunes).filter(function (k) { return k !== 'none'; }); tune = tune || ids[(ids.indexOf(now.sound.tune) + 1) % ids.length]; }
    return { changes: { sound: { tune: tune } }, says: '"' + all.tunes[tune].name + '": ' + all.tunes[tune].says + '.' };
  }

  /** "make it an endless runner", "back to a room": another kind of game. */
  var BOTH = /\brun(?:ning)?(?: and |-and-| ?'?n'? | ?& ?)(?:shoot|gun)(?:ing|ner|s)?\b/gi, HELLO = { 'endless-run': 'Endless run! He runs by himself. Jump, jump once more in the air, and cut.', 'run-shoot': 'Run and shoot! Point where you like and shoot. Hold the button longer for a big shot.', 'side-action': 'Back in the room. Find the light.', castle: 'A castle! You will see the light soon. Find the wings and the claws, then come back for it.', duel: 'A duel! Walk away from him and you guard. When he is done, strike. Two rounds win.' };
  var FIGHT = /^(?:(?:please|can|could|you|i|we|want|wanna|would|like|love|to|make|play|build|try|it|this|be|turn|into|give|me|let|have|now|small|real|2d|an?|the) )*(?:duels?(?: game)?|fight(?:ing|er)? game|fighter|(?:sword ?fight|1 ?v ?1|1 ?vs ?1|one (?:on|against|versus|vs) one|versus)(?: game| fight| duel)?)(?: please| now| instead)*$/;
  var KEEP = /^(?:(?:please|can|could|you|i|we|want|wanna|would|like|love|to|make|play|build|try|it|this|be|turn|into|give|me|let|have|now|small|big|dark|spooky|real|joined|an?|the) )*(?:castle(?: game| to explore| with (?:many |joined |more )?rooms)?|metroidvanias?(?: game)?|(?:castle |exploring |exploration )game)(?: please| now| instead)*$/;
  function pickKind(t) { return FIGHT.test(t) ? 'duel' : KEEP.test(t) ? 'castle' : /\brunandshoot\b|\bshooters?\b|\bshooting game\b|\bshoot ?'?em ?up\b|\bgame (where|in which|with) .*\bshoots?\b/.test(t) && !NONE.test(t) ? 'run-shoot' : /\b(endless|infinite|never ?ending)\b.*\b(run\w*|game|road|way)\b|\b(runner|running) game\b|\bauto ?runner\b|^(make it |make it an? |an? )?endless$/.test(t) ? 'endless-run' : /\b(back to|make it|give me|into) (a|the|my) (normal )?(room|platformer|platform game)( game| again)?$|\bfind the light$|\bnot endless\b/.test(t) ? 'side-action' : ''; }
  var THREE = /^(?:(?:please|can|could|you|i|we|want|wanna|would|like|love|to|make|play|build|try|do|it|this|my|be|turn|into|give|me|let|have|now|see|open|show|a|an|the|in|small|real|full|new) )*(?:3 ?-?d|three ?-?d(?:imensional)?|3 ?-?dimensional)(?: (?:game|page|world|please|now|instead|adventure|version|one))*$/;
  function kind(t, now) {
    if (THREE.test(t) && root.Remi && root.Remi.sizes && root.Remi.sizes.three && !root.Remi.packed) return { says: 'I have a page for games in 3D: four heroes, three lands, day or night. This game here stays 2D, and stays yours.', offers: [{ label: 'Open the 3D page', act: 'three' }], pose: 'happy' };
    var to = pickKind(t);
    if (!to) return null;
    var neg = /\b(?:no|not)(?: an?| the)? (endless|infinite|shooters?|shooting game|run ?and ?shoot|runandshoot)\b/.exec(t);
    if (neg && choices.kind(now) !== (/endless|infinite/.test(neg[1]) ? 'endless-run' : 'run-shoot')) t = t.replace(neg[0], ' ').trim(), to = pickKind(t);       // "a shooter, not an endless runner" asks for the first
    if (!to) return LEAVE;
    if (to === choices.kind(now)) return { says: to === 'endless-run' ? 'It is an endless run already. Its Road has five dials.' : to === 'run-shoot' ? 'He runs and shoots already. Feel has dials for his gun.' : to === 'castle' ? 'This is a castle already. Three stand ready in Name, or draw your own.' : to === 'duel' ? 'It is a duel already. Its Stage has five dials, and three duels stand ready in Name.' : 'You are in the room already.', act: 'open', tool: to === 'run-shoot' ? 'feel' : to === 'castle' ? 'name' : 'room' };
    return { changes: { kind: to }, says: HELLO[to] };
  }
  /** Run and shoot: his gun, and who else is there beside the kettles. */
  var THEM = "(?:their|(?:the )?(?:foes?|enem(?:y|ies)|monsters?|kettles?|flyers?|bad guys?)(?:'s?)?)", FLIES = '(?:sparks?|shots?|bullets?|fire|projectiles?)', THEIRS = new RegExp('\\b(?:sparks?|' + THEM + ' (?:' + FLIES + '|shoot\\w*|spit\\w*|fires?)|' + FLIES + ' (?:of|from) (?:all )?' + THEM + ')\\b');
  var DIALS = [['boss', /\b(boss|big one|boiler)\b/, /\b(hard|tough|strong|heav|mor|long|bigg)\w*\b/, /\b(eas|weak|soft|less|short|small|light)\w*\b/, ['It holds out longer now.', 'It gives up sooner now.']],
    ['sparks', THEIRS, /\b(fast|quick|speed|hard)\w*\b/, /\b(slow|eas|calm)\w*\b/, ['Their sparks whistle now.', 'Their sparks take their time.']],
    ['kick', /\b(recoil|kick ?back|kicks?( of the gun)?|push ?back)\b/, /\b(more|strong|hard|big|heav|much)\w*\b/, /\b(less|weak|soft|small|light)\w*\b/, ['The gun kicks harder now.', 'The gun kicks less now.']],
    ['rate', /\b(shoot\w*|fir(e|es|ing) rate|rapid fire|fires|gun|shots|bullets)\b/, /\b(fast|quick|rapid|often)\w*\b|\b(more|extra|many) (shots|bullets)\b/, /\b(slow|rare)\w*\b|\b(fewer|less) (shots|bullets)\b/, ['A hailstorm!', 'One shot, then a breath.']],
    ['power', /\b(shoot\w*|shots?|bullets?|gun)\b/, /\b(hard|heav|strong|power|big|high|more|damage)\w*\b/, /\b(weak|soft|light|less|small)\w*\b/, ['Heavier shots.', 'Lighter shots.']]];
  var SHOOTS = /\bthey (shoot|fire|spit)\w*\b|\b(foes?|enem(y|ies)|monsters?|kettles?|flyers?|stoves?|bad guys?|boss|big one)\b.*\b(shoot\w*|shots?|bullets?|fires?|spits?|guns?|projectiles?)\b|\b(shots?|bullets?|fire|projectiles?)\b.*\b(of|from|by) (all |the )*(foes?|enem(y|ies)|monsters?|kettles?|flyers?|stoves?|boss|big one)\b/;
  var AIMED = /\b(shoot|shoots|shooting|hit|hits|kill|kills|against|fire|fires|shots?|bullets?)( \w+)? (at |on |against |down )?(the |all |these |those )*(foes?|enem(y|ies)|monsters?|kettles?|flyers?|stoves?|boss|big one)\b(?!.*\b(shoot|shots|bullets)\b)/;
  // A number behind the name of a dial. Only names that can mean nothing else: "boss 10" may be ten of them.
  var GUNS = [['kick', /\b(recoil|kick ?back|kick of the gun)\b/, 1], ['rate', /\b((fire|firing|shooting|shoot) (rate|speed)|rate)\b/, 1], ['power', /\b(weight of (a|the|his) shots?|(shot|bullet|gun|shooting) (weight|power|strength))\b/, 1], ['sparks', /\bsparks? speed\b|\bspeed of (the|their) sparks\b/, 1], ['boss', /\bboss (strength|health|power)\b|\b(strength|health|power) of the boss\b/, 1]];
  var OTHERS = [['y', 'flyer', /\b(flyers?|fliers?|flying (ones?|foes?|enem(y|ies)|things?|kettles?)|bats?)\b/], ['r', 'stove', /\b(stoves?|chargers?)\b/]], COUNT = { a: 1, an: 1, one: 1, another: 1, two: 2, three: 3, four: 4, five: 5, six: 6 };
  /** How many of somebody who has a sign of his own: "one more flyer", "no stoves", "3 seats". others: [sign, name, pattern]. */
  function several(t, now, others, none) {
    var room = now.room, who = others.filter(function (o) { return o[2].test(t); })[0], n, had, has, to;
    if (who && !/\b(fast|slow|big|small|strong|weak|hard|easi|colou?r)\w*\b/.test(t)) {
      n = /([+-] ?)?\b(\d+)\b/.exec(t); var sign = n && n[1] ? n[1][0] : ''; n = n && [n[0], n[2]]; if (n && !+n[1]) { none = true; n = null; } n = n ? +n[1] : (n = /\b(one|two|three|four|five|six|another|an?)\b/.exec(t)) ? COUNT[n[1]] : 0; had = rooms.count(room, who[0]);
      if (/\b(keep|leave|let|stay|stays|swap|replace|instead|into|same)\b/.test(t) || !none && !n && !/\b(more|less|fewer|another|add|an?|extra|double|enough|few|give|want|need|put|bring|some|lots?|many|loads|tons|with|and|swarm|please|like|love|only|just|help|send)\b/.test(t) && !/^(the )?\w+$/.test(t)) return /^(?:(?:please|just) )*(?:keep|leave|let)\b/.test(t) && !/\bbut|and\b/.test(t) ? { says: 'Then they stay.' } : { says: 'More ' + who[1] + 's, or none of them?', offers: [{ label: 'More ' + who[1] + 's', say: 'more ' + who[1] + 's' }, { label: 'No ' + who[1] + 's', say: 'no ' + who[1] + 's' }], pose: 'think' };
      to = none ? n ? had - n : 0 : sign === '+' ? had + n : sign || /\b(less|fewer)\b/.test(t) ? had - (n || 1) : /\b(more|another|add|an?|extra)\b/.test(t) ? had + (n || 2) : n || had + 2;
      room = to < had ? rooms.fewer(room, who[0], had - Math.max(to, 0)) : rooms.more(room, who[0], to - had, now.kind); has = rooms.count(room, who[0]);
      if (to === had) return { n: 1, says: 'There ' + (had === 1 ? 'is 1 ' : 'are ' + had + ' ') + who[1] + (had === 1 ? '' : 's') + ' already.', pose: 'think' };
      if (has === had) return { says: to < had ? 'There is no ' + who[1] + ' left to take away.' : 'More ' + who[1] + 's do not fit.', pose: 'think' };
      return { changes: { room: room }, n: 1, says: !has ? 'All ' + who[1] + 's are gone.' : has + ' ' + who[1] + (has > 1 ? 's' : '') + ' now.' };
    }
    return null;
  }
  function shooting(t, now) {
    if (/\b(poses?|stance|animat\w*)\b/.test(t) && /\b(shoot\w*|aim\w*|gun|point\w*|duck\w*)\b/.test(t) || /\bhow (he|she|it|the hero) (shoots?|points?|aims?|holds?|stands?|ducks?)\b/.test(t)) return { act: 'aim', says: 'Take his hand and pull. The moves with the gun stand together in the list.', pose: 'cheer' };
    t = t.replace(/\b(the|a) light\b/g, '');                                // "boss before the light" is no lighter boss
    var d, c = {}, by, to, room = now.room, who, n, had, has, none = /\b(no|without|remove|delete|kill|zero|take away|take them away)\b/.test(t) && !/\bno (more|less) than\b/.test(t), off = LESS.test(t) && !/\b(low|small|short)\b/.test(t);
    if (/^(just |only )+(the |a |one )?(boss|big one)$/.test(t) && rooms.count(room, 'B')) return 'fyr'.split('').some(function (s) { return rooms.count(room, s); }) ? gone(now, 'Only the big one is left.') : { changes: {}, says: 'The big one stays.' };
    if (NOFOES.test(t)) return gone(now, 'All foes are gone.' + (rooms.count(room, 'B') ? ' Only the big one still sleeps at the end.' : ''));
    if (/\b(boss|big one|boiler)\b/.test(t) && !/\b(eas|hard|weak|strong|tough|soft|health|heav|light|long|short|fast|slow|bigg|small|colou?r)\w*\b/.test(t)) {
      had = rooms.count(room, 'B');
      if (none) return had ? { changes: { room: rooms.fewer(room, 'B', 1) }, says: 'It sleeps somewhere else tonight. The light burns from the beginning.' } : { says: 'There is no big one here already.', pose: 'think' };
      if (/\b(more|two|second|another|three)\b/.test(t) && had) return { says: 'One big one is enough for one roof. Stronger I can make it.', offers: [{ label: 'A stronger boss', say: 'a stronger boss' }], pose: 'think' };
      if (/\b(add|want|put|give|need|with|a|bring)\b/.test(t)) { if (had) return { says: 'It waits at the end already. Come near and it wakes.', offers: [{ label: 'Play', act: 'play' }], pose: 'think' }; room = big(room, now.kind); return room ? { changes: { room: room }, says: 'It sleeps before the light now. Do not go too near.' } : { says: 'There is no flat place for it before the light. Draw it where you like.', offers: [{ label: 'Draw the room', act: 'open', tool: 'room' }], pose: 'think' }; }
    }
    if ((who = several(t, now, OTHERS, none))) return who;
    // Whose shots? "Boss shoots slower" and "less bullets from the foes" are about theirs, and theirs have one dial: how fast they fly.
    if (/\b(shoot|aim|fire)\w* (higher|lower|up|down|further|farther|far)\b/.test(t)) return null;            // where to, and not how hard
    var theirs = THEIRS.test(t) || SHOOTS.test(t) && !AIMED.test(t);
    if (theirs && !/\bsparks?\b/.test(t) && (/\b(less|fewer|more|many|much|hard|strong|weak|heav|soft|often|rare|big|small)\w*\b/.test(t) && !/\b(less|not so|much|too|more) (fast|slow|quick)\w*\b|\bmuch (faster|slower|quicker)\b/.test(t) || !DIALS[1][2].test(t) && !DIALS[1][3].test(t))) return null;
    if (/\bsparks?\b/.test(t) && /\b(less|fewer|more|many|no|without|remove)\b/.test(t) && !/\b(fast|slow|quick|speed|eas|calm)\w*\b/.test(t)) return null;
    if ((!theirs || /\bsparks?\b/.test(t)) && !/\bsounds?\b/.test(t) && (n = GUNS.filter(function (g) { return g[1].test(t); })[0]) && (to = n[2] ? /(?:^|[\s:=])(\d+)(?!\S)/.exec(t.replace(/%/g, '')) : null)) {
      by = /\b(more|less|fewer|higher|lower|faster|slower|harder|softer|by|up|down)\b/.test(t) ? null : Math.min(+to[1], 100); if (by === null) return null;
      if (by === now.gun[n[0]]) return { n: 1, says: all.games[now.kind].gun[n[0]][0] + ' is ' + by + ' already.', pose: 'think' };
      c[n[0]] = by; return { changes: { gun: c }, n: 1, says: (+to[1] > 100 ? '100 is the most. ' : '') + all.games[now.kind].gun[n[0]][0] + ': ' + by + ' now.' };
    }
    if (!theirs && /\b(shoot|shoots|shooting|fire) (much |a bit |a little |way )*(more|less)( often)?$|\b(more|less) (shooting|firing)\b|\b(machine gun|rapid fire)\b/.test(t) && !none) { by = (/\bless\b/.test(t) ? -1 : 1) * step(t); to = Math.min(Math.max(now.gun.rate + by, 0), 100); return to === now.gun.rate ? { says: 'That is as far as it goes.', pose: 'think' } : { changes: { gun: { rate: to } }, says: DIALS[3][4][by > 0 ? 0 : 1] }; }
    d = DIALS.filter(function (k) { return (theirs ? k[0] === 'sparks' : k[1].test(t)) && (k[2].test(t) || k[3].test(t) || k[0] === 'kick' && none || k[0] === 'rate' && /\brapid fire\b/.test(t)); })[0];
    if (!d || /\b(sounds?|loud\w*|quiet\w*|jump\w*|sword|blade)\b/.test(t)) return null;
    by = d[0] === 'kick' && none ? -100 : (d[3].test(t) && !/\b(less|not so) (slow|weak|easy|soft|light)\b/.test(t) || off ? -1 : 1) * (/\b(is|are|feels?|shoots?) (so |very |really |quite |rather )*(weak|slow|soft|light|small|easy)\b/.test(t) ? -1 : 1) * step(t); to = Math.min(Math.max(now.gun[d[0]] + by, 0), 100);
    if (to === now.gun[d[0]]) return { says: 'That is as far as it goes.', pose: 'think' };
    c[d[0]] = to; return { changes: { gun: c }, says: by === -100 ? 'It does not push him any more.' : d[4][by > 0 ? 0 : 1] };
  }
  /** A castle: who and what stands in it, the two skills, and its four dials. Clocks are foes here and save points are seats: named.castled() has said so already. */
  var WHO = "(?:foes?|enem(?:y|ies)|monsters?|bad guys?|baddies|umbrellas?|flyers?|bats?|they)", GUESTS = [['y', 'umbrella', /\b(umbrellas?|flyers?|fliers?|flying (ones?|foes?|enem(y|ies)|things?)|bats?)\b/], ['s', 'seat', /\b(seats?|chairs?|stools?|bench(es)?)\b/]],
    FINDS = [['j', 'wings', /\b(wings?|double jumps?)\b/, 'He jumps once more in the air as soon as he has them.'], ['k', 'claws', /\b(claws?|wall ?(climb|jump)\w*|climb\w* (the |up )?walls?)\b/, 'With them he holds walls and jumps off them.']];
  var KEEPS = [['wings', /\b(?:double jumps?|wings)\b/, /\b(high|strong|hard|bigg|more|better|far)\w*\b/, /\b(low|weak|small|less|short)\w*\b/, ['The wings carry him higher now.', 'The wings carry him less high now.'], /\b(?:double jumps?|wings)\b/],
    ['flyers', /\b(?:umbrellas?|flyers?|bats?|dives?|diving)\b/, /\b(fast|quick|speed)\w*\b/, /\b(slow|calm)\w*\b/, ['The umbrellas dive like hawks now.', 'The umbrellas take their time now.'], /\b(?:umbrellas?|flyers?|dive) speed\b|\bspeed of the (?:umbrellas|flyers)\b/],
    ['harm', new RegExp('\\b' + WHO + '\\b.*\\b(?:hits?|hurts?|damage|blows?|strikes?)\\b|\\b(?:damage|blows|hits) (?:of|from|by) (?:all |the |their )*' + WHO + '\\b|\\bdamage\\b|\\bit hurts?\\b'), /\b(hard|strong|more|heav|much)\w*\b/, /\b(soft|weak|less|light|gentl|easi)\w*\b/, ['It hurts more now.', 'It hurts less now.'], /\b(?:foes?|enem(?:y|ies)|monsters?) damage\b|\bdamage of the (?:foes|enemies|monsters)\b/],
    ['foes', new RegExp('\\b' + WHO + '\\b'), /\b(strong|tough|hard)\w*\b|\bmore (?:health|life|lives)\b/, /\b(weak|eas|soft)\w*\b|\bless (?:health|life)\b/, ['They stand more blows now.', 'A few blows, and they fall.'], /\b(?:foes?|enem(?:y|ies)|monsters?) (?:health|strength|life)\b|\b(?:health|strength|life) of the (?:foes|enemies|monsters)\b/]];
  // Done to them, not by them: "hit the foes harder" is his blow. And "hard to beat" is a complaint.
  var TOTHEM = new RegExp("\\b(?:hit|hits|hitting|kill|kills|beat|beats|fights?|punch|cuts?|strikes?|smash|throws?)\\b (?:at |all |the |these |those |my |every )*" + WHO + '\\b'), HARDTO = /\b(?:hard|difficult|tough|impossible) to (hit|beat|kill|defeat|cut)\b|\b(?:can'?t|cannot|can not|never) (?:ever )?(hit|beat|kill|defeat)\b/;
  function dialled(k, to, now, says) { var c = {}; if (to === now.halls[k]) return { says: 'That is as far as it goes.', pose: 'think' }; c[k] = to; return { changes: { halls: c }, n: 1, says: says[to > now.halls[k] ? 0 : 1] }; }
  function keeping(t, now) {
    var none = /\b(no|without|remove|delete|zero|kill)\b|\btake\b.*\baway\b/.test(t) && !/\bno (more|less) than\b/.test(t), off = LESS.test(t) && !/\b(low|small|short)\b/.test(t), d, m, by, to, find, room = now.room, had, at, within = function (n) { return Math.min(Math.max(n, 0), 100); };
    if (NOFOES.test(t)) return gone(now, 'All foes are gone.');
    if (words.question(t) || /\b(sounds?|loud\w*|quiet\w*|sword|blade|colou?r\w*)\b/.test(t)) return null;
    if (new RegExp('\\b' + WHO + '\\b').test(t) && (m = HARDTO.exec(t))) { d = KEEPS[/^hit$/.test(m[1] || m[2]) && GUESTS[0][2].test(t) ? 1 : 3]; return dialled(d[0], within(now.halls[d[0]] - step(t)), now, d[4]); }
    if (!TOTHEM.test(t)) {
      d = KEEPS.filter(function (k) { return k[5].test(t); })[0]; if (d && (m = /(?:^|\s|to |= ?)(\d+)%?$/.exec(t)) && !d[2].test(t.replace(d[5], ' ')) && !d[3].test(t.replace(d[5], ' ')) && !/\bby \d+%?$/.test(t)) return dialled(d[0], within(+m[1]), now, d[4]);
      if (/\b(?:no|zero|without)(?: \w+)? damage\b|\bdamage off\b/.test(t)) return dialled('harm', 0, now, ['', 'Only a tap now. Less than that they can not.']);
      d = KEEPS.filter(function (k) { return k[1].test(t) && (k[2].test(t) || k[3].test(t)); })[0];
      if (d && (d[0] === 'harm' || !new RegExp('^(?:(?:please|add|i want|we want|give me|make|put|even|a lot|lots|many|much|far|some|way) )*(?:more|less|fewer|many|\\d+)(?: more)? \\w+(?: please)?$').test(t)) && !/\b(?:heal|give|rest)\w* (?:me |him |us )?more\b/.test(t)) {
        by = (d[3].test(t) && !/\b(less|not so|too) (slow|weak|easy|soft|light|low)\b/.test(t) || off) && !/\b(?:too|not) (weak|slow|low|soft|easy)\b/.test(t) ? -1 : 1;
        m = /\bby (\d+)/.exec(t); at = /\bto (\d+)/.exec(t); if (!m && !at && /\d/.test(t)) return null;      // "stronger foes 2": two of them, or a health of 2? He asks
        return dialled(d[0], at ? within(+at[1]) : within(now.halls[d[0]] + by * (m ? +m[1] : step(t))), now, d[4]);
      }
    }
    if (/\b(?:heal|give|rest)\w* (?:me |him |us )?more\b/.test(t) && !/\bgive me more (?:seats|chairs|umbrellas|flyers|bats)\b/.test(t)) return null;
    if ((at = several(t, now, GUESTS, none))) return at;
    find = FINDS.filter(function (f) { return f[2].test(t); })[0]; if (!find || /\bwings? (?:for|on) (?:the )?(foes?|enem)/.test(t)) return null;
    had = rooms.count(room, find[0]);
    if (/\b(at|in|by|near|beside|next to) (the )?(start|beginning)\b|\bright away\b|\bbeside him\b|\bfrom the (start|beginning)\b/.test(t) && !none) {
      room.forEach(function (l, y) { var x = l.indexOf('P'); for (var i = 2; x >= 0 && !to && i < 9; i++) if (rooms.at(room, x + i, y) === '.' && rooms.at(room, x + i, y + 1) === '#') to = [x + i, y]; });
      if (to) return { changes: { room: rooms.put(room, to[0], to[1], find[0], now.kind).room }, n: 1, says: 'The ' + find[1] + ' lie right beside the start now.' };
    }
    if (none) return had ? { changes: { room: rooms.fewer(room, find[0], 1) }, says: 'The ' + find[1] + ' are gone. Mind the light: he may not reach it without them.' } : { says: 'There are no ' + find[1] + ' in this castle already.', pose: 'think' };
    if (!/\b(add|want|give|need|with|put|have|get|bring|more|an?)\b/.test(t) && !/^(the )?[\w ]+$/.test(t)) return null;
    if (had) return { says: 'The ' + find[1] + ' lie in this castle already. ' + find[3], offers: [{ label: 'Play', act: 'play' }, { label: 'At the start', say: find[1] + ' at the start' }] };
    room = rooms.more(room, find[0], 1, now.kind); return rooms.count(room, find[0]) ? { changes: { room: room }, n: 1, says: 'There are ' + find[1] + ' in the castle now. ' + find[3] } : null;
  }
  /** Every way to say that there shall be none: "no foes at all", "0 foes", "foes 0", "kill every foe". */
  var FOES = '(?:foes|enemies|monsters|bad guys|baddies)', NOFOES = new RegExp("^(?:(?:please|i|we|want|make it|play|now|just) )*(?:(?:no|zero|0|without|remove|delete|erase|kill|destroy|clear|get rid of|take away)(?: (?:any|all|of|the|these|those|my))* " + FOES + '|no more ' + FOES + '|no (?:more |single )?(?:foe|enemy|monster)|(?:remove|delete|kill|destroy|get rid of) (?:every|each)(?: single)? (?:foe|enemy|monster|bad guy)|(?:all )?(?:the )?' + FOES + '(?: to|:| =)? ?0)(?: (?:at all|please|any ?more|now|here|in (?:the|this|my) (?:game|room|level)))*$');
  /** Kettles, flyers and stoves: here all of them are foes. */
  function gone(now, says) {
    var room = 'fyr'.split('').reduce(function (r, s) { return rooms.fewer(r, s, rooms.count(r, s)); }, now.room);
    return room.join() === now.room.join() ? { says: 'There is no foe left to take away.', pose: 'think' } : { changes: { room: room }, n: 1, says: says };
  }
  /** The number of kettles is what "3 foes" sets. Are there others still, he does not say that every foe is gone. */
  function kettles(did, now) {
    var room = (did.changes || {}).room, still = room ? OTHERS.filter(function (o) { return rooms.count(room, o[0]); }).map(function (o) { return o[1] + 's'; }).join(' and ') : '';
    return still && /^All foes are gone\./.test(did.says) ? Object.assign({}, did, { says: 'All kettles are gone. ' + still[0].toUpperCase() + still.slice(1) + ' stay.' }) : did;
  }
  /** The big one on the ground where the light is, some steps before it. */
  function big(room, kind) {
    var y = room.findIndex(function (l) { return l.indexOf('G') >= 0; }), x = room[y].indexOf('G'), way = room.findIndex(function (l) { return l.indexOf('P') >= 0; }) >= 0 && room.map(function (l) { return l.indexOf('P'); }).filter(function (i) { return i >= 0; })[0] < x ? -1 : 1;
    for (var far = 11; far > 3; far--) { var at = x + way * far; if ([-1, 0, 1].every(function (i) { return rooms.at(room, at + i, y) === '.' && rooms.at(room, at + i, y + 1) === '#' && rooms.at(room, at + i, y - 3) === '.'; })) return rooms.put(room, at, y, 'B', kind).room; }
    return null;
  }
  /** A duel: five dials. Only what is said with nothing but these words is understood; with one word more he asks, or the other rules look at it. */
  var RING = { rival: 'rival opponent enemy foe computer cpu fighter gatekeeper he him his', health: 'health life lives hp hearts', harm: 'damage hurts hurt hits hit blows cuts', clock: 'round rounds clock time timer seconds', stage: 'stage bridge arena ring plank' },
    BOUTUPS = 'better stronger harder smarter tougher more longer bigger wider larger strong hard good tough long wide big smart much high higher', BOUTDOWNS = 'easier weaker dumber softer worse less shorter smaller narrower lower easy weak soft short small narrow little bad low calmer calm',
    BOUTTALK = 'the a an my is are it its make made give me i want we please can could you now for of with and to be have let get this that very really even bit lot way far too not so enough fight fights fighting duel level on in at them us by each both both ones one other guy',
    BOUTSAYS = { rival: ['He is better now.', 'He goes easier on you now.'], health: ['Both stand more blows now.', 'A few blows, and it is over.'], harm: ['It hurts more now.', 'It hurts less now.'], clock: ['The rounds are longer now.', 'The rounds are shorter now.'], stage: ['A wider stage.', 'A narrower stage: no room to run away.'] };
  var bag = function (s) { var o = {}; s.split(' ').forEach(function (w) { o[w] = true; }); return o; }, BUP = bag(BOUTUPS), BDOWN = bag(BOUTDOWNS), BTALK = bag(BOUTTALK), BTHING = {};
  Object.keys(RING).forEach(function (k) { RING[k].split(' ').forEach(function (w) { BTHING[w] = k; }); });
  function bout(t, now) {
    if (!now.bout || words.question(t)) return null;
    var list = t.replace(/'s\b|[^a-z0-9 ]/g, ' ').split(' ').filter(Boolean), things = [], up = 0, n = null, odd = false, c = {}, k, v;
    list.forEach(function (w) { if (/^\d+$/.test(w)) { odd = odd || n !== null; n = +w; } else if (BTHING[w]) { if (things.indexOf(BTHING[w]) < 0) things.push(BTHING[w]); } else if (BUP[w]) up += up < 0 ? 0 : 1; else if (BDOWN[w]) up = -1; else if (!BTALK[w]) odd = true; });
    if (odd) return null;
    if (things.length > 1) things = things.filter(function (x) { return x !== 'rival'; });                             // "the rival hits too hard" is about his blows, "his health" about health
    if (/\blevel \d\b/.test(t) && (!things.length || things[0] === 'rival')) { if (n < 1 || n > 5) return { says: 'He has five levels, 1 to 5.', pose: 'think' }; k = 'rival'; v = n <= 2 ? (n - 1) * 50 : Math.round(50 + (n - 2) / 3 * 50); }
    else if (things.length === 1 && things[0] === 'clock' && n !== null && /\bseconds?\b/.test(t)) { k = 'clock'; v = Math.round(n <= 60 ? (n - 20) / 40 * 50 : 50 + (n - 60) / 40 * 50); }
    else {
      if (!up && !/\bno\b/.test(t) || things.length > 1) return null;
      k = things[0] || (/\b(easier|harder|easy|hard)\b/.test(t) ? 'rival' : ''); if (!k) return null;
      if (/\btoo\b/.test(t)) up = -up; if (/\bnot (?:so |as |that )?(?!enough)\w+/.test(t) && !/\btoo\b/.test(t)) up = -up;
      if (n !== null) { v = n; } else v = now.bout[k] + (up < 0 ? -1 : 1) * (/\b(much|lot|way|far)\b/.test(t) && !/\btoo much\b/.test(t) ? 40 : 25);
    }
    v = Math.min(Math.max(v, 0), 100); if (v === now.bout[k]) return { says: 'That is as far as it goes.', pose: 'think' };
    c[k] = v; return { changes: { bout: c }, n: 1, says: BOUTSAYS[k][v > now.bout[k] ? 0 : 1] };
  }

  /** More or fewer things on the road. */
  var ON = [['foes', /\b(foes?|enem(y|ies)|monsters?|badd(y|ies))\b/], ['boxes', /\b(box(es)?|crates?)\b/], ['spikes', /\b(spikes?|traps?|thorns?)\b/], ['holes', /\b(holes?|gaps?|pits?)\b/], ['coins', /\b(coins?|gold|money)\b/]];
  function road(t, now) {
    if (!now.road) return null;
    t = t.replace(/\ba few /g, '');
    var on = ON.filter(function (k) { return k[1].test(t); }), c = {}, big = /\b(much|many|lots|a lot|way|loads|tons|full)\b/.test(t) ? 50 : 25;
    var by = /\b(no|without|zero|none|remove|delete|0)\b/.test(t) && !/\bno (more|fewer|less)\b/.test(t) || /\bno more\b/.test(t) ? -100 : /\b(fewer|less|few|not so many|too many|reduce|decrease|halve)\b/.test(t) ? -big : /\b(more|increase|many|lots|a lot|add|full|double|extra)\b/.test(t) ? big : 0;
    if (/\btoo few\b|\bnot enough\b/.test(t)) by = 25; else if (/\btoo many\b/.test(t)) by = /\b(way|far|much) too many\b/.test(t) ? -50 : -25;
    var dial = /^(?:the )?(?:\w+)(?: to| at| =|:)? ?([+-] ?)?(\d+)(?: percent|%)?$/.exec(t);
    if (dial && on.length === 1) { var want = dial[1] ? now.road[on[0][0]] + (dial[1][0] === '-' ? -1 : 1) * dial[2] : +dial[2]; by = Math.min(Math.max(want, 0), 100); if (by === now.road[on[0][0]]) return { n: 1, says: 'That is ' + by + ' already.', pose: 'think' }; c[on[0][0]] = by; return { changes: { road: c }, n: 1, says: (want > 100 ? '100 is the most. ' : '') + 'On the road, ' + on[0][0] + ': ' + by + ' now.' }; }
    if (/\bno more than\b|\bat most\b/.test(t)) return null;
    if (on.length && /^(half|halve) (as many )?(of )?(the |all )?\w+$|^\w+ by half$/.test(t)) { on.forEach(function (k) { c[k[0]] = Math.round(now.road[k[0]] / 2); }); return on.every(function (k) { return !now.road[k[0]]; }) ? { says: 'There are none already.', pose: 'think' } : { changes: { road: c }, says: 'Half of them: ' + on[0][0] + '.' }; }
    if (!on.length || !by || /\b(slow|fast|big|small|strong|weak|smart|colou?r)\w*\b/.test(t)) return null;
    on.forEach(function (k) { c[k[0]] = Math.min(Math.max(now.road[k[0]] + by, 0), 100); });
    if (on.every(function (k) { return c[k[0]] === now.road[k[0]]; })) return { says: by > 0 ? 'More of that does not fit on the road.' : 'There are none already.', pose: 'think' };
    return { changes: { road: c }, n: 0, says: (by === -100 ? 'Gone: ' : by > 0 ? 'More on the road: ' : 'Fewer now: ') + on.map(function (k) { return k[0]; }).join(' and ') + '.' };
  }

  /** Easier or harder: here the road decides it, not a room that nobody sees. */
  function ease(easy, now) {
    var c = {}; ['foes', 'spikes', 'holes'].forEach(function (k) { c[k] = Math.min(Math.max(now.road[k] + (easy ? -25 : 25), 0), 100); });
    if (Object.keys(c).every(function (k) { return c[k] === now.road[k]; })) return easy ? { says: 'Nothing on the road can hurt him any more. Slower I can make him.', offers: [{ label: 'Slower', say: 'slower' }], pose: 'think' } : { says: 'More of that does not fit on the road. Faster I can make him.', offers: [{ label: 'Faster', say: 'faster' }], pose: 'think' };
    return { changes: { road: c }, says: easy ? 'An easier road: fewer foes, spikes and holes.' : 'A harder road: more foes, spikes and holes.' };
  }
  function easier(easy, now) {
    if (now.road) return ease(easy, now);
    if (now.bout) return bout(easy ? 'an easier rival' : 'a harder rival', now);
    return exact.things(!easy ? 'more foes' : rooms.count(now.room, 'f') || !rooms.count(now.room, '^') ? 'fewer foes' : 'fewer spikes', now);
  }

  function one(raw, now) {
    var t = choices.plain(raw).toLowerCase().replace(WHYNOT, '$1$2').replace(/\bwhy not\b/, '').replace(/\b(?:do not|don'?t|not) ((?:\w+ ){1,2})so\b/, '$1not so').replace(FEW, 'less ').replace(/[.!?\s]+$/, '').trim(), found, look, colour, mood, time;
    if (!t) return null;
    if ((found = armed(t, now))) return found;
    t = t.replace(SODARK, 'too $1');
    t = named.hardjump(t);
    GRUMBLE.forEach(function (g) { t = t.replace(g[0], g[1]); }); TOO.forEach(function (w) { t = t.replace(w[0], w[1]); }); t = became(t);
    if (/\b(who|what) are you\b|\byour name\b/.test(t)) return { says: "I'm Remi. This is my workshop, and I change your game when you tell me.", pose: 'wave' };
    /* "Don't ..." does not act on what it names. Not meant by it: what stands behind "call it" (a name says what it likes) or behind "so I" and "because", "a shooter, not a runner", "don't forget",
       "I don't want flyers" (they go) and "I don't want too many". */
    var said = t.replace(/\b(?:call(?:ed)?|named?|rename|title)\b.*$/, '').replace(/(\S) (?:so|because|cause|cuz) (?:i|we|it|he|she|they|that|you|my|the)\b.*$/, '$1').replace(/(\S),? not (?:a|an|the) \S+(?: \S+)?$/, '$1')
      .replace(/\bnever ?ending\b|\bnot endless\b|\b(?:don'?t|do not) forget\b/g, '');
    var namer = /\b(?:call(?:ed)?|named?|rename|title)\b/.exec(t), tooMuch = /\b(?:want|need)\b.*\btoo (?=\w)/.test(low(raw));      // "too" at the end is "also"
    if (namer && UNNAMED.test(t.slice(0, namer.index))) return NOTNAMED;
    if (namer || !(NOT.test(said) && !ENOUGH.test(said) && !GONE.test(t) && !tooMuch)) {
      if ((found = name(t, raw))) return found;
      if ((found = kind(t, now))) return found.changes && world(t, now, found) || found;
      if ((found = bout(t, now) || road(t, now) || now.gun && shooting(t, now) || now.halls && keeping(t, now))) return found;
    }
    if (/^(undo|go back|take (that|it) back|back)\b/.test(t)) return UNDO.test(t) ? { act: 'undo', says: 'Taken back.' } : { says: 'I can take back the last thing that was changed, whatever it was. Shall I?', offers: [{ label: 'Undo', act: 'undo' }], pose: 'think' };
    if (/^redo\b/.test(t)) return { act: 'redo', says: 'There it is again.' };
    if (PLAY.test(t)) return { act: 'play', says: 'Have fun!' };
    if (/\b(show me (the )?way|play it yourself|you play|can (it|this) be won)\b|^is it possible( to (win|do it|do this|get there|make it|finish))?$|^(please )?show me( how)?$/.test(t)) return { act: 'way', says: 'Watch me.' };
    if (/\b(empty|blank|clear|new) (room|level|page)\b|\bclear (the )?(room|level)\b/.test(t) && !/\b(?:don'?t|do not|never) (?:\w+ )?(?:clear|empty|blank)\b/.test(t)) return { changes: { room: rooms.empty(now.kind) }, says: 'A clean room. Draw your first block. Undo brings the old one back.' };
    if ((found = SHELF.filter(function (s) { return s[0].test(t); })[0])) return { act: found[1], says: '' };
    if (/^((delete|remove|clear|erase|reset|empty) (everything|it all|all)|(clear|reset|empty) (the|my|this) (whole )?game|reset)$/.test(t)) return { says: 'Shall I clear the room, or begin a new game? This one stays in your list.', offers: [{ label: 'Clear the room', say: 'clear the room' }, { label: 'A new game', act: 'new' }], pose: 'think' };
    var to = /^(?:(?:i|we|please|can|you|want|to|let'?s|give|me|make|it|play|start|begin|load|open|show|see|go|into|choose|pick|with|take|try|do|a|the|room|like|level|now) +)*(?:the +)?(first steps|climb|coin run|hall of hammers|long way|over the roofs|steam yard|up the chimney|old castle|down the well|well|two towers|moon bridge|two of a kind|on the plank)( +(?:room|level|please|one))*$/.exec(t); if (to && !now.halls && /^(?:old castle|down the well|well|two towers)$/.test(to[1]) && !/^(?:down the well|the old castle|the two towers)$/.test(t)) to = null;      // "make two towers" is something to draw
    if (to) { var begins = Object.assign({}, all.starts, all.games['run-shoot'].starts, all.games.castle.starts, all.games.duel.starts); to = to[1] === 'well' ? 'well' : Object.keys(begins).filter(function (k) { return begins[k].name.toLowerCase().replace(/^the /, '') === to[1]; })[0]; return { act: 'begin', start: to, says: '' }; }
    if (/^(?:(?:please|can|could|you|let'?s|i|we|want|wanna|would|like|to|start|make|begin|create|open|do|have|give|me|now|with|an?|the|whole|completely|brand|all) )*(?:new|another) (?:game|play)(?: (?:please|now))*$|^new game\b/.test(t)) return { act: 'new', says: 'A fresh game.' };
    if (/^((start|begin) (all )?over|begin again|start from (scratch|zero|nothing))( again)?$/.test(t)) return { says: 'Play it again from the start, or begin a new game? This one stays in your list.', offers: [{ label: 'Play again', act: 'play' }, { label: 'A new game', act: 'new' }], pose: 'think' };
    if (KEPT.test(t)) return LEAVE;
    if (/^(keep|leave) (the|my|his|her|him) /.test(t) && !/\b(game|play|file|work|project)\b/.test(t)) t = t.replace(/^\w+ /, '');      // "keep the hero blue"
    if (/^(save|keep|download|share)\b/.test(t)) return { act: 'keep', says: 'Here you can keep it and take it with you.' };
    if (/^(hi|hello|hey|good (morning|evening))( remi)?[!. ]*$/.test(t)) return { says: 'Hi! Tell me what to change, or tap something beside the game.', pose: 'wave' };
    if (/^(thanks?|thank you|thx|tysm|ty)\b/.test(t)) return { says: 'Any time.', pose: 'cheer' };
    if (/^(good ?night|bye+|goodbye|good bye)( remi| everybody| all| now)*$/.test(t)) return { says: 'Bye! Your game stays here, in this browser.', pose: 'wave' };
    if (/^(help|what can (you|i) (do|say))\b/.test(t)) return { says: 'Try: make it night. Jump higher. Call it Moss Bell. More foes. Play as Remi. Blue hero.', offers: [{ label: 'Surprise me', act: 'surprise' }] };
    if (NOT.test(t) && !ENOUGH.test(t)) {
      var no = /\b(foes?|enem(y|ies)|monsters?|coins?|spikes?|traps?|music|tune|sounds?|shak(e|ing))\b/.exec(t);
      var gone = no && (GONE.test(t) || /^shak/.test(no[0]) || !/\b(?:want|need)\b/.test(t));      // "I don't want that many", "... stronger ones" is not "none"
      return gone && WANTS.test(t) && !/\b(more|less|fewer|remove|delete|stop|erase|take|kill|destroy|clear|rid|change|touch|lose)\b/.test(t) ? one('no ' + no[0], now) : LEAVE;
    }
    if (PLAIN.test(t) && /\b(danc|cheer|celebrat|victory)/.test(t)) return { act: 'dance', says: 'He dances when he reaches the light. Pull him and the dance is yours.', pose: 'cheer' };
    if (PLAIN.test(t) && /\b(animat|moves|poses?|key)/.test(t)) return { act: 'moves', says: 'Take his hand and pull. Then press Play.', pose: 'cheer' };
    if (ELSEWHERE.test(t)) return now.road ? { says: 'The road lays itself, each time another way. How many there are you set in Road.', offers: [{ label: 'Open Road', act: 'open', tool: 'room' }], pose: 'think' } : { says: 'Where they stand you draw yourself: take a sign and put it where you like.', offers: [{ label: 'Draw the room', act: 'open', tool: 'room' }], pose: 'think' };
    if (OTHER.test(t)) return null;                                       // a snow monster is no ordinary foe
    if (exact.whose(t)) return null;                                      // "slower foes" is no wish for a slower hero
    if ((found = noise(t) || exact.dial(t, now) || sound(t, now))) return found;
    if (words.does.test(t) || SIZE.test(t)) return null;                 // "he should shoot fire" is no wish for a fiery world
    look = pick(t, LOOKS); colour = pick(t, COLOURS);
    var around = colour && (look || HERO.test(t)) && AROUND.exec(t), air = around && pick(around[0], WORLDCOLOURS);
    if (around) colour = pick(t.replace(around[0], ' '), COLOURS);        // a knight in a red world is not red himself
    if (air && !colour && look && !NONE.test(t)) return world(around[0], now, { changes: { hero: { look: look } }, says: (look !== now.hero.look ? 'Here comes ' + all.heroes[look].name + '.' : '') });
    var into = /\b(?:change|turn|switch|swap|make)\b.*?\b(?:in)?to (.+)$/.exec(t);
    if (into && look && !colour) look = pick(into[1], LOOKS);             // "the frog to a cat" is no wish for the frog
    if ((look || (colour && HERO.test(t))) && NONE.test(t)) return LEAVE;
    if (/\b(play (as|with)|be|become|into|(?:change|switch|turn|make)( \w+)* to|make him an?|(as|with) (a|the)|want (a|the)|use|choose|pick|(?:he|she|it|hero)(?:'s| is| shall be| should be) an?)\b/.test(t) && look) { found = { changes: { hero: { look: look } }, says: look === 'remi' ? "That's me! I'll bring my pencil." : all.heroes[look].name + ', ' + all.heroes[look].says + '.' }; }
    if (colour && (look || HERO.test(t) || SECOND.test(t))) {
      var second = SECOND.test(t), other = look && look !== now.hero.look, wears = all.heroes[look || now.hero.look], hero = look ? { look: look } : {};
      hero[second ? 'second' : 'main'] = colour;
      found = { changes: { hero: hero }, says: (other ? 'Here comes ' + wears.name + '. ' : '') + wears.zones[second ? 1 : 0][0] + ' in ' + all.colours[colour].name.toLowerCase() + '. Looks good.' + (air ? ' The ' + around[0].replace(/^\w+ (?:(?:an?|the|his|her|its|my|some) )?/, '') + ' is not there yet.' : '') };
      t = t.replace(TINTS, ' ');                                       // a lilac hero makes no lilac world
    }
    if (found) return world(t, now, found) || found;
    if (/^(?:i|we) (?:just |really )?(?:want|like|love|need|wanna) (?:to )?(?:kill|fight|hit|smash|beat) (?!(?:all|the|every|these|those)\b)(?:some )?(?:foes|enemies|monsters)$/.test(t)) return { says: 'He can do that already. Press Play and try it.', offers: [{ label: 'Play', act: 'play' }, { label: 'Two more foes', say: 'Two more foes' }] };
    if (exact.counts(t) && (found = exact.things(t, now))) return now.gun ? kettles(found, now) : found;
    if ((found = feel(t, now))) return found;
    if (look && look !== now.hero.look && atnight(t)) return world(t, now, { changes: { hero: { look: look } }, says: all.heroes[look].name + ', ' + all.heroes[look].says + '.' });
    if (athing(t) && (pick(t, TIMES) || pick(t, MOODS))) return null;
    if ((found = world(t, now))) return found;
    if (BARE.test(t) && (found = exact.things(t, now))) return found;
    if (look && t.split(/\s+/).length < 4) return { changes: { hero: { look: look } }, says: all.heroes[look].name + ', ' + all.heroes[look].says + '.' };
    if (/\b(easier|easy|harder|difficult)\b|\bhard (game|level|room|one|mode)\b|\b(it|game|level|room) (very |really |so )?hard$/.test(t)) return easier(/easi|easy/.test(t), now);
    return null;
  }

  /** Only the thing and the words of a wish: "coins please". "I hate coins" is none for more of them. */
  var BARE = /^(?:(?:please|i|we|want|need|like|would|to|have|get|see|give|me|with|some|the|my|and|all|of|in|here|there|are|be|shall|should|let|make|put|just|only|exactly|an?|few|couple|many|much|lots?|tons?|loads?|plenty|heaps?|everywhere|max(?:imum)?|(?:a )?million|thousands?|hundreds?|one|two|three|four|five|six|seven|eight|nine|ten|twelve|twenty|fifty|foes?|enem(?:y|ies)|monsters?|badd(?:y|ies)|bad guys?|coins?|money|gold|pieces?|treasures?|spikes?|traps?|thorns?|\d+)(?: |$))+$/;
  /** Time of day and mood; `more`: what else the same words have already changed. */
  function world(t, now, more) {
    var time = pick(t, TIMES), mood = pick(t, MOODS) || (/\b(world|place|sky|room|everything|background|mood|colou?rs?)\b/.test(t) ? pick(t, WORLDCOLOURS) : null);
    if (time || mood) {
      if (NONE.test(t)) return more ? null : { says: 'What shall it be instead: ' + (time ? 'morning, noon, evening or night?' : 'mist, meadow, ember or lilac?'), pose: 'think' };
      var w = {}; if (time) w.time = time; if (mood) w.mood = mood;
      if ((!time || time === now.world.time) && (!mood || mood === now.world.mood)) return more || { says: 'It is ' + [time && all.times[time].name, mood && all.moods[mood].name].filter(Boolean).join(' and ') + ' already.', offers: [{ label: 'Open World', act: 'open', tool: 'world' }], pose: 'think' };
      return { changes: Object.assign({ world: w }, more && more.changes), says: (time ? says[time] : all.moods[mood].name + '. A whole new air.') + (/\brain/.test(t) ? ' Rain I can\'t make.' : '') + (more ? ' ' + more.says : '') };
    }
    return null;
  }

  var NOROOM = { changes: {}, says: 'In an endless run there is no room to draw. The road lays itself, and Road has a dial for foes, boxes, spikes, holes and coins.', offers: [{ label: 'Open Road', act: 'open', tool: 'room' }, { label: 'Back to a room', say: 'back to a room' }] };
  var NOSTAGE = { changes: {}, says: 'A duel has one rival and a stage, no room to draw. Stage has dials for him, health, damage, time and width.', offers: [{ label: 'Open Stage', act: 'open', tool: 'room' }, { label: 'Back to a room', say: 'back to a room' }] };
  var HOW = { time: function (w) { return pick(w, TIMES); }, ink: function (w) { return pick(w, COLOURS); }, air: function (w) { return pick(w, WORLDCOLOURS); }, inks: TINTS };
  /** One wish, and then a look at what came of it (named.js): when something else has changed than what was named, he has not understood it, and nothing is changed. */
  function sure(p, now) {
    var r = one(p, now), miss;
    if (now.bout && r && (r.changes && r.changes.room && !r.changes.kind || !Object.keys(r.changes || {}).length && /^There (?:is|are) (?:no|\d+) (?:foe|coin|spike)/.test(r.says))) return NOSTAGE;
    if (now.road && r && !Object.keys(r.changes || {}).length && /^There (?:is|are) (?:no|\d+) (?:foe|coin|spike)/.test(r.says)) return NOROOM;            // he would count a room that nobody sees
    if (r && !r.changes && ALREADY.test(r.says)) { miss = named.left(p, now, now, HOW); return miss.words.length ? Object.assign({}, r, { says: r.says + ' With "' + miss.words[0] + '" I don\'t know what to do.', left: miss.words }) : r; }      // "red night" in the night: the red is not there, and that has to be said
    if (r && !r.changes && /^There (?:is|are) \d+ .* already\./.test(r.says) && (miss = named.where(low(p)))) return Object.assign({}, r, { says: r.says + ' "' + miss + '" I can not choose. In Room you put things where you like.', left: [miss] });
    if (!r || !r.changes || r.changes.name) return r;
    if (now.road && r.changes.room && !r.changes.kind) return NOROOM;
    miss = named.left(p, now, choices.change(now, r.changes), HOW, r.n);
    return miss.wrong ? WRONG : miss.words.length ? Object.assign({}, r, { says: r.says + miss.says, left: miss.words, number: miss.number }) : r;
  }
  var ALREADY = /^It is [\w ]+ already\./, WRONG = { wrong: true }, HIS = /^(?:please )?(?:call|name) (?:him|her|(?:the|my) (?:hero|character|player|frog|knight|witch)) +(?=[a-z\u00c0-\u017f' -]{1,20}$)/i;

  /** What may stand before a name without being a wish of its own: "please change the ... name to". */
  var FILL = /(^|[\s,;])(please|can|could|would|will|you|let'?s|i|want|(?:what|how) about|to|change|set|make|give|the|my|its|this|game('s)?|it|is|be|a|an|new|another|other|different)[\s,]*$/i;
  /** Several wishes in one line go one after the other: "make it night and jump higher". */
  function moan(text, now) {
    var t = low(text), m = (now.road ? MOAN.concat([[SOMANY, 'too many $1']]) : MOAN).filter(function (r) { return r[0].test(t); })[0];
    return m ? t.replace(m[0], m[1]) : text;
  }
  function wish(text, now, how) {
    if (!now.halls) return wishes(text, now, how);
    var own = String(text || ''), to = named.castled(own), a = wishes(to, now, how); if (a.order === to) a.order = own; return a;      // a builder gets his own words
  }
  function wishes(text, now, how) {
    text = moan(String(text || '').slice(0, 300).replace(WHYNOT, '$1$2'), now);
    var both = AND.exec(named.clear(String(text || '').slice(0, 300))), a, line, free;
    if (both) return whole({ says: 'Taken back.', act: 'undo', then: both[1] });
    if (UNDO.test(low(String(text || '')).replace(/[\s.!?]+$/, ''))) return whole({ says: /\b(?:all|everything)\b/i.test(text) ? 'One step taken back. Say undo again for the one before.' : 'Taken back.', act: 'undo' });      // "undo, it was better before"
    line = named.clear(String(text || '').slice(0, 300)); line = words.abroad(line) ? named.clear(words.abroad(line)) : line; free = named.spares(line);
    a = plain(free.all ? 'keep it' : free.rest || text, now, how);                // "keep the foes and coins", and nothing else
    if (a.act === 'undo' && Object.keys(a.changes).length) return whole({ says: 'Taken back.', act: 'undo' });   // "too high, undo": the complaint says why
    if (Object.keys(a.changes).length && named.stays(free.rest || line, now, choices.change(now, a.changes), free.kept)) return whole({ says: "I can't do that one here. The builders at Ghost Code can. Shall I write it down for them?", order: named.clear(String(text)), pose: 'think' });
    if (/ stoves stay\..* are gone/.test(a.says || '')) a.says = a.says.replace(' Flyers and stoves stay.', '');
    return a;
  }
  /** "Undo and make it night": first the one, then the other, and that is one tap after the other for whoever does it. */
  var AND = /^(?:undo|take (?:that|it) back|go back)(?: (?:that|it|this))?(?: and then|,? and|,? then|,) (?!undo\b|please\b|pls\b|thanks?\b|thank you|sorry\b|(?:it|that|this) (?:was|is|looks?|looked)\b|i (?:liked?|want(?:ed)? it|don)|my mistake|oops)(\S.+)$/i;
  function plain(text, now, how) {
    var held = armed(low(text).replace(/[\s.!?]+$/, ''), now); if (held) return whole(held);      // before the words that nothing here can do: a sword he can have now
    if (now.gun) how = Object.assign({}, how, { gun: true });
    if (now.halls) how = Object.assign({}, how, { halls: true });
    if (now.bout) {
      var ask = low(text), thumbs = how && how.touch;
      if (/^(how|what|where|when)\b.*\b(win|won|finish|beat|goal|the end|point)\b/.test(ask)) return whole({ says: 'Win two rounds. Guard when he winds up, and strike when he is done.', offers: [{ label: 'Play', act: 'play' }, { label: 'Show me', act: 'way' }] });
      if (/^(how|what|which)\b.*\b(play|control\w*|jump|keys?|buttons?|hit|cut|guard|block|repel|parry|dodge|sway|throw|walk)\b/.test(ask) && !/\b(high|fast|far)\b/.test(ask)) return whole({ says: thumbs ? 'Tap Guard just before he hits: his blow springs back. Tap Cut again and again for a row. A red sign: tap away or up. When he staggers, Cut ends it.' : 'X cuts, C cuts hard, F guards, V throws. Tap F just before he hits: his blow springs back. A red sign: tap away or up. When he staggers, X ends it.', offers: [{ label: 'Play', act: 'play' }, { label: 'Show me', act: 'way' }] });
      ask = heardOf(text, now, how); return ask.says === NOSTAGE.says ? whole(NOSTAGE) : ask;
    }
    if (!now.road) return heardOf(text, now, how);
    var t = low(text), touch = how && how.touch;                             // a road has no light and no room of one's own
    if (/^(how|what|where|when)\b.*\b(win|won|finish|beat|goal|the end|light|point)\b/.test(t)) return whole({ says: 'It has no end. See how far you come: every 100 metres stands a lamp, and a flag where you were at your best.', offers: [{ label: 'Play', act: 'play' }, { label: 'Show me', act: 'way' }] });
    if (/^(how|what|which)\b.*\b(play|control\w*|jump|keys?|buttons?|hit|cut|run|walk)\b/.test(t) && !/\b(high|fast|far)\b/.test(t)) return whole({ says: touch ? 'Tap Play. Jump jumps, and once more in the air. Hit cuts foes and boxes.' : 'He runs by himself. Z or space jumps, and once more in the air. X cuts foes and boxes.', offers: [{ label: 'Play', act: 'play' }, { label: 'Show me', act: 'way' }] });
    var a = heardOf(text, now, how);
    return a.says === NOROOM.says ? whole(NOROOM) : a;
  }
  function heardOf(text, now, how) {
    var raw = named.clear(String(text || '').slice(0, 300)), heard = words.abroad(raw), first, second, out, near, colour;
    if (!raw) return { says: 'Tell me what to change.', changes: {} };
    if (heard) raw = heard = named.clear(heard); else raw = words.quick(raw);
    if ((out = person(raw) || builders(raw, now) || exact.tell(low(raw), now) || words.answer(raw, how))) return whole(out);
    if (named.talk(raw) && /^(danke|merci|gracias|muchas|bedankt|dank)|thank/i.test(raw)) return whole({ says: 'Any time.', changes: {}, pose: 'cheer' });
    if (named.talk(raw)) return whole((out = one(raw, now)) && !Object.keys(out.changes || {}).length ? out : NICE);
    if (/^(why|who)\b(?! are you)/i.test(raw) && !/^why (not|don'?t (we|you))\b/i.test(raw)) return whole(words.unknown);
    first = parse(raw, now); second = heard ? raw : words.hear(raw, true);     // mistakes mended; what has none stays as it is
    if (!heard && second) { out = parse(second, now); if (out.wrong || out.missed <= first.missed && out.done >= first.done) { first = out; heard = raw = second; } }
    if (first.order && !heard && (second = words.hear(raw))) {               // not all of it was understood: is it half of another language?
      if ((out = words.answer(second, how))) return whole(out);
      out = parse(second, now);
      if (out.missed < first.missed || !first.done && out.done) { first = out; heard = raw = second; }
    }
    if (heard && (out = words.answer(heard, how))) return whole(out);
    if (heard && first.done && first.says) first.says = '"' + heard.replace(/\b(more|less|no) of /g, '$1 ').slice(0, 60) + '": ' + first.says;
    if (first.act === 'open' || !first.order) return first;
    near = !(how && how.halls) && exact.whose(low(first.order)) || words.near(first.order, (colour = TINTS.exec(first.order), TINTS.lastIndex = 0, colour && colour[0]), how && how.gun, how && how.halls); out = first;
    if (near && near.act === 'surprise') { if (first.done) { delete out.order; return out; } return whole({ says: '', act: 'surprise' }); }
    if (!first.done && words.question(raw) && (!near || /^(what|who|when|which|where)\b/i.test(raw))) return whole(words.place(raw) || words.unknown);
    if (near) { out.says = first.done ? (/, gladly\.|can be done\.$/.test(near.says) ? first.says.replace(/ "[^"]*" I can't do here\.$/, '') : first.says) + ' ' + near.says : near.says; out.offers = near.offers.filter(function (o) { return !o.say || news(parse(o.say, now), now); }); }
    return out;
  }
  var NICE = { says: 'I am here. What shall we change next?', offers: [{ label: 'Play', act: 'play' }, { label: 'Surprise me', act: 'surprise' }], pose: 'cheer' };
  /** Would it change anything? He offers no mist to a game that lies in the mist. */
  function news(a, now) { return a.act === 'begin' || JSON.stringify(choices.change(now, a.changes)) !== JSON.stringify(now); }
  /** An answer has the same shape as a change that changes nothing. */
  function whole(a) { return Object.assign({ changes: {} }, a); }

  // One thing for another: "replace the foes with coins", "coins instead of foes". Then the first ones go and the others come.
  var A = '(?:(?:all|the|my|these|some) )*(' + THINGS + ')\\b', rule = function (s) { return new RegExp(s, 'i'); };
  var FOR = rule('((?:^|.*\\s))(?:(?:replace|swap|exchange|trade|switch) ' + A + ' (?:with|for|by)|(?:turn|change|make|transform) ' + A + ' (?:in)?to) ' + A + '$');
  var INSTEAD = rule('^(.*\\b' + THINGS + ') (?:instead of|rather than) ' + A + '$'), NOTTHEM = rule('^(.*\\b' + THINGS + '),? not ' + A + '$'), SWAP = rule('^(.*\\b(?:swap|exchange|switch) (?:the )?' + THINGS + ') and ' + A + '$');
  var NEXT = new RegExp('(\\b' + LISTED + ')\\s+(?=(?:more|less|fewer|no|only|without)\\s+(?:the |many )?' + LISTED + '\\b)', 'gi'), CLEAR = /\b(?:more|less|fewer|no|only|\w+er|\d+)\b/;
  function changed(r) { return !!r && r !== LEAVE && !!r.changes; }
  /** A name ends where the next wish begins: "call it Moss Bell and make it night". Only when it is one that he understands: "Salt and Pepper" is one name, and "Run and Jump Higher" too. */
  function after(tail, now) {
    var quoted = /^\w+(?: (?:it|this|that|(?:the|my|this) game|the title))? *["'\u201c]([^"\u201d]+?)["'\u201d](?=[\s,.])[\s,.]*(?:(?:and then|and|then|but|with)\b)?\s*(?=\S)/i.exec(tail);
    if (quoted && (got = parse(tail.slice(quoted[0].length), now))) return { at: quoted[0].replace(/["'\u201d][^"'\u201d]*$/, '').length + 1, parts: got.parts || [tail.slice(quoted[0].length)] };
    var cut = /\s*(?:,(?:\s*(?:and|then|but|und|en|et|y))*|[&+]|\.(?=\s+\S)|\b(?:and then|and|then|but|with|und|en|et|y)\b)\s*/gi, m, next, got, title, make = /\s+(?=make (?:it|him|her) \S)/.exec(tail);
    if (make && (m = cut.exec(tail)) && m.index < make.index) make = null; cut.lastIndex = 0;      // "call it Emma make it pink"
    if (make) { got = parse(tail.slice(make.index + make[0].length), now); return { at: make.index, parts: got.parts || [tail.slice(make.index + make[0].length)] }; }
    while ((m = cut.exec(tail))) {
      next = tail.slice(m.index + m[0].length); title = tail.slice(0, m.index).replace(/^\w+(?: (?:it|this|that|(?:the|my|this) game|the title|is|to|should be))* */i, '');
      if (title && /^[a-z0-9]/.test(next) && (got = ends(title, next, /^,/.test(m[0].trim()), now))) return { at: m.index, parts: got };
      next = words.abroad(next) || next; if (/^[.&+]/.test(m[0].trim())) next = next.charAt(0).toLowerCase() + next.slice(1);
      if (m.index && /^(?:don'?t|do not) (?:add|remove|delete|change|touch|make|erase|kill|give|put|take|turn|move) \S/i.test(next)) return { at: m.index, parts: [next] };      // "call it Rex and don't add coins"
      if (!m.index || !/^(?:make|jump|run|add|remove|delete|turn|play as|set|give|put|change|use|let|have|kill|paint|no|more|less|fewer) \S/.test(next)) continue;
      got = parse(next, now);
      if (!got.order && (Object.keys(got.changes).length || got.act)) return { at: m.index, parts: got.parts };
      // "Emma and make it glitter": he can not do it, and still nobody calls a game so
      if (/^(?:make (?:it|him|her|them|me|the|my|all|everything|some|an?)|(?:add|give|put|remove|delete|turn|change|set|let|paint)) \S/.test(next)) return { at: m.index, parts: got.parts || [next] };
    }
    return null;
  }

  /** Is what stands behind "and", "with" or a comma, in small letters, a wish of its own? "Emma and pink frog", "Luna and faster", "Emma, night". One bare word may as well belong to the name: "night and day",
      "the frog and the witch", "red, white and blue". Only a word that says more or less is a wish by itself, or one behind a comma when the name before it is none that he knows. */
  var ORMORE = /\b(?:more|less|fewer|faster|slower|higher|lower|louder|quieter|easier|harder|darker|brighter|stronger|weaker|softer|jump|jumps|shake|with|without|(?:he|she|it) (?:is|shall|should))\b|\d/, knows = function (t) { return !![TIMES, MOODS, COLOURS, LOOKS].filter(function (f) { return pick(t, f); }).length; };
  function ends(title, next, comma, now) {
    var t = low(words.abroad(next) || next), got = parse(t, now); if ((got.changes || {}).name && !words.abroad(next)) got = parse(next, now);      // another name keeps its capital
    var did = !got.order && !(got.left || []).length && Object.keys(got.changes).length, sure_ = ORMORE.test(t) && /\s|er$/.test(t) || pick(t, COLOURS) && (HERO.test(t) || SECOND.test(t) || /\bworld\b/.test(t));
    if (did && t !== low(title) && (sure_ || comma && !knows(low(title)))) return got.parts || [t];
    return comma && !knows(low(title)) && /^(?:(?:dark|light) )?\w+$/.test(t) && pick(t, COLOURS) ? [t] : null;      // "emma, pink": what shall be pink he does not know, and still it is no name
  }

  /** Has a later wish of the same line taken it back? */
  function undone(changes, was, end) {
    return Object.keys(changes).some(function (g) {
      return g !== 'name' && g !== 'kind' && g !== 'room' && was[g] && end[g] && Object.keys(changes[g]).some(function (k) { var a = was[g][k], b = changes[g][k], z = end[g][k]; return typeof a === 'number' && typeof b === 'number' ? b !== a && (z - a) * (b - a) <= 0 : JSON.stringify(a) !== JSON.stringify(b) && typeof b === 'string' && z !== b; });
    });
  }

  /** A line with many names asks for its own rest again and again: what was read once in this line is remembered, or eighteen names take five seconds. */
  var readings = null;
  function parse(raw, now) {
    var first = !readings, hit = first ? null : readings.filter(function (r) { return r.raw === raw && r.now === now; })[0], got;
    if (hit) return hit.got;
    if (first) readings = [];
    try { got = parses(raw, now); if (!first) readings.push({ raw: raw, now: now, got: got }); } finally { if (first) readings = null; }
    return got;
  }
  function parses(raw, now) {
    var parts, told = [], done = [], changes = {}, state = now, before = [], act = null, which = '', tool = '', begin = '', pose = '', offers, said;
    raw = raw.replace(/^(?:(?:hey|hi|hello|ok|okay|dear) +)?remi *[,:!.] *(?=\S)/i, '').replace(/, *remi *[!.?]*$/i, '');        // he is spoken to, not asked for
    if (!/\b(call|name|rename|called|title)\b/i.test(raw)) raw = raw.replace(BOTH, 'runandshoot');      // one word, or the line is cut in two at the "and"
    raw = raw.replace(FOR, function (all, before, a, b, to) { return before + 'no ' + (a || b) + ' and more ' + to; }).replace(INSTEAD, '$1 and no $2').replace(NOTTHEM, '$1 and no $2').replace(SWAP, '$1 for $2');
    // the first word that names the game: "don't call it Bob" names nothing, and "a dog called Rex" no game
    var naming = null, namer = /\b(call|name|rename|called|title)\b/gi, at;
    while (!/\byour name\b/i.test(raw) && !naming && (at = namer.exec(raw))) {
      var before_ = raw.slice(0, at.index);
      if (!(UNNAMED.test(before_) && !/\bwhy\b/i.test(before_)) && !(/^called$/i.test(at[0]) && ELSES.test(before_ + at[0]))) naming = at;
    }
    var head = naming ? raw.slice(0, naming.index) : raw;
    while (naming && FILL.test(head) && !/\b(new|another) (game|play)\s*$/i.test(head)) head = head.replace(FILL, '');
    parts = named.apart(head).split(/\s*(?:[,;]|\.\s|\band then\b|\bthen\b|\band\b|\balso\b|\bplus\b|\bbut\b)\s*/i).filter(Boolean);
    said = parts.length;
    if (parts.some(function (p) { return /^no (?:other )?sounds?$/i.test(p.trim()); })) parts = parts.map(function (p) { return /^(?:the )?music$/i.test(p) ? 'only music' : p; });
    if (parts.length > 1) parts = parts.filter(function (p, i) { return !i || !/^not (?:too |(?:so|that) (?:dark|bright|gloomy|sunny)\b)/i.test(p); });      // "but not too dark": a limit, no second wish
    parts = [].concat.apply([], parts.map(function (p) { return p.replace(NEXT, '$1\n').split('\n'); }));      // "less foes more coins"
    parts = [].concat.apply([], parts.map(function (p) {                    // "more coins without foes", "night while the music is quieter"
      var m = /^(.+?)\s+(without|while)\s+(.+)$/i.exec(p), no = m && /out/i.test(m[2]), end = m && (no ? 'no ' : '') + m[3];
      return m && (no || CLEAR.test(low(end))) && !/^(?:(?:he|him|let him|make him) )*(?:jump|run|hit|walk|dash|play|start)\w*$/.test(low(m[1])) && changed(one(m[1], now)) && changed(one(end, now)) ? [m[1], end] : [p];
    }));
    parts = [].concat.apply([], parts.map(function (p) {                    // "night with more foes" are two wishes, "a hero with a red scarf" is one
      var two = p.split(/\s+with\s+/i);
      return two.length === 2 && !PLAY.test(low(two[0])) && !exact.whose(low(p)) && !sound(p.toLowerCase(), now) && one(two[0], now) ? two : [p];
    }));
    if (naming) { var tail = raw.slice(naming.index), rest = after(tail, now); parts.push(rest ? tail.slice(0, rest.at) : tail); if (rest) parts = parts.concat(rest.parts); }
    var all1 = parts.length > 1 ? null : sure(!naming && parts.length ? parts[0] : raw, now), results = all1 ? [all1] : parts.map(function (p, i) {
      if (parts.length > 1 && HIS.test(p) && !choices.word(p.replace(HIS, '')).match(/\d/)) return { says: 'Heroes carry no name in the game.', changes: {} };
      var r = i && /^(?:much |a bit |a little )?(?:louder|quieter|softer)$/i.test(p) && /\b(?:sounds?|noise)\b/i.test(parts[i - 1]) && !/^(?:the |all |my )*sounds?$/i.test(parts[i - 1]) ? null : sure(i && /^(?:much |a bit |a little )?(?:slower|faster|sadder|happier|scarier)$/i.test(p) && /^(?:\w+ )?(?:the )?(?:music|tune|song)\b/i.test(parts[i - 1]) ? 'music ' + p : p, state); before.push(state);      // "a coin sound like a bell and louder": only that one
      if (r && r.changes) state = choices.change(state, r.changes);
      return r;
    }), wrong = results.indexOf(WRONG) >= 0, left = [], quiet = [], lost = [], missed; results = results.map(function (r) { return r === WRONG ? null : r; }); missed = parts.filter(function (_, i) { return !results[i]; });
    parts.forEach(function (p, i) { var r = results[i], number = /(?:^|\s)\d+%?(?=\s|$)/.exec(p); if (number && r && !r.n && !r.act && r.changes && !r.changes.name) lost.push(number[0].trim()); });   // a number that nobody used is not swallowed
    if (!all1) results.forEach(function (r, i) {                            // "make it night and make it day": what the second one took back is not told as done
      if (r && r.changes && results.some(function (o, j) { return j > i && o && o.changes; }) && undone(r.changes, before[i], state)) { left.push(parts[i]); quiet.push(r); }
    });
    if (results.some(function (r) { return r && Object.keys(r.changes || {}).length; })) results.forEach(function (r, i) { if (r && r !== LEAVE && !Object.keys(r.changes || {}).length && !r.act && /\?$/.test(r.says)) left.push(parts[i]); });      // he asks back: that part is not done
    results.forEach(function (r) { if (r && r.left) left = left.concat(r.left); if (r && r.number && r.n) lost.push(r.number); });
    if (results.some(function (r) { return r && r !== LEAVE; })) results = results.filter(function (r) { return r !== LEAVE; }); else if (results.indexOf(LEAVE) >= 0) results = [LEAVE];
    results.forEach(function (r) {
      if (!r) return;
      if (quiet.indexOf(r) < 0) { done.push(r.says); if (!Object.keys(r.changes || {}).length) told.push(r.says); } act = r.act || act; which = r.sound || which; tool = r.tool || tool; begin = r.start || begin; pose = r.pose || pose; offers = r.offers || offers;
      Object.keys(r.changes || {}).forEach(function (k) {
        if (k === 'name' || k === 'room') changes[k] = r.changes[k]; else if (k === 'kind') changes.kind = r.changes.kind; else changes[k] = Object.assign(changes[k] || {}, r.changes[k]);
      });
    });
    if (!done.length) return { wrong: wrong, says: "I can't do that one here. The builders at Ghost Code can. Shall I write it down for them?", changes: {}, order: raw, pose: 'think', done: 0, missed: missed.length };
    var out = { says: done.filter(function (s, i) { return done.indexOf(s) === i; }).filter(function (s, i) { return i < 2 || told.indexOf(s) >= 0; }).join(' ') + (quiet.length ? ' Both at once I can not.' : ''), changes: changes, done: done.length, missed: missed.length };
    Object.defineProperties(out, { parts: { value: parts }, left: { value: left }, wrong: { value: wrong }, stays: { value: results.length > 0 && results.every(function (r) { return r && r.stays; }) } });
    if (state.gun && !rooms.count(state.room, 'B')) out.says = out.says.replace(' Only the big one still sleeps at the end.', '');
    if (offers) out.offers = offers;
    if (act) out.act = act;
    if (which) out.sound = which;
    if (tool) out.tool = tool;
    if (begin) out.start = begin;
    if (pose) out.pose = pose;
    if (missed.length) { if (!exact.whose(low(missed[0]))) out.says += ' "' + missed[0].slice(0, 40) + '" I can\'t do here.'; out.order = missed.join(', '); }
    if (lost.length && !missed.length) out.says += ' With "' + lost[0] + '" I don\'t know what to do.';
    return out;
  }

  /** "give him a hammer", "a spear please": what he holds. Only when nothing else is asked for in the same breath. */
  var ARMED = [[/\b(?:great ?swords?|big swords?|huge swords?|bell ?swords?|cleavers?)\b/, 'great'], [/\b(?:daggers?|kni(?:fe|ves)|twin blades?)\b/, 'twins'], [/\b(?:spears?|lances?)\b/, 'spear'], [/\b(?:war ?)?hammers?\b/, 'hammer'], [/\bscythes?\b/, 'scythe'], [/\bgiant pencil\b/, 'pencil'], [/\b(?:swords?|sab(?:er|re)s?|katanas?)\b/, 'saber']],
    GUNNED = [[/\b(?:shot ?guns?|scatter ?guns?)\b/, 'scatter'], [/\b(?:rifles?|snipers?)\b/, 'rifle'], [/\b(?:mini ?guns?|rapid ?guns?)\b/, 'whirl'], [/\bpistols?\b/, 'pistol']];
  var REST = /^(?:(?:please|pls|can|could|you|i|he|she|we|him|her|the|my|a|an|with|to|and|want|wants|needs?|would|like|give|gives|gets?|use|uses|take|takes|have|has|holds?|carry|carries|make|let|play|pick|choose|change|switch|swap|his|weapon|gun|hero|instead|now|as|into|for|me|some|new|it|sword) ?)*$/;
  function armed(t, now) {
    var hit = null; (now.gun ? GUNNED : []).concat(now.bout ? [] : ARMED).some(function (a) { if (!a[0].test(t)) return false; hit = a; return true; });
    if (!hit || !REST.test(t.replace(new RegExp(hit[0].source, 'g'), ' ').replace(/[^a-z ]/g, ' ').replace(/\s+/g, ' ').trim())) return null;
    var gun = !!all.guns[hit[1]], about = (gun ? all.guns : all.arms)[hit[1]], hero = {};
    hero[gun ? 'gun' : 'arm'] = hit[1] === (gun ? 'pistol' : all.heroes[now.hero.look].arm) ? 'own' : hit[1];
    return { changes: { hero: hero }, says: about.name + ': ' + about.says + '.' };
  }

  wish.armed = armed; Remi.wish = wish;
  if (node) module.exports = wish;
})(typeof globalThis !== 'undefined' ? globalThis : this);
