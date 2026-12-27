/* The round: somebody says a wish in the box "Build", the game is changed, looked at and mended, and only then the person sees before and after and keeps it or takes it back.
     Remi.helper.sort(text, game)      who does it: {way: 'free' | 'answer' | 'big' | 'ask', game, says, big}. Nothing is asked and nothing is changed by that
     Remi.helper.go(text, agent, mine, half) the tap: does what sort() says. mine: the lines of the box that are this wish (all, if left out). half: {was, to}, what he has done of it by himself already: app.js takes it out
                                       (host.half) before somebody is asked for the whole, and puts it in again whenever nothing comes of that. force(): the same wish once more, but asked for in any case
     Remi.helper.stop() keep(more) undo() take()      what the buttons do. gone(kept), forget(): app.js says that the change was taken back by the other Undo, or that another game is open
     Remi.helper.leave(drop)           the page goes, or another game comes: {good, cost, open} or null. A try that was good already becomes the card, for it was paid for
     Remi.helper.told(wish, was, to, half) moved(from, to)      what was changed by a word below the game, and that Undo or Redo was pressed: see "what was wished before"
     Remi.helper.state()               {at: 'box' | 'work' | 'card', n, note, work, card}: what builder.js draws. n is another one whenever it has to be drawn anew
     Remi.helper.lay(base, to, mine)   what somebody else made of a game, laid over what a person did with it meanwhile. The person wins: {game, both: [where both were at work]}
   The rules of the round:
   1. What Remi's own words (wish.js) understand whole is done by them, and costs nothing. Whole means: everything that was named is found again in what changed (named.js). So is what plainly is too big for here: it goes to Ghost Code without a question before.
   2. The tries happen beside the person's game (eyes.js looks at a game that nobody sees). Theirs is changed once, in one step for Undo, when code finds nothing wrong any more.
      So a stop, a reload or a try that went wrong can never leave half a change behind: until then there is none.
   3. Every ask costs the person something. A second one comes only if
        a) code found something broken (the light is out of reach, he stands in a wall), or nothing of the answer could be used;
        b) blocks or planks were drawn by hand and there is a picture: code knows that the apron is blue, for it set it itself, but only an eye sees whether a tower looks like one.
           Once for each wish. Bent moves are not asked for: the picture does not show them.
      Whatever did not fit but broke nothing (a coin without a good place) is said to the person, not paid for once more. An answer that has no more ideas ends the round.
      The price that stood there at the tap holds for all tries (ASK.md). If it changes before the first one is asked, nobody is asked: the person taps anew.
   4. What a person does by hand meanwhile stays, always, and is never the fault of the answer: each answer is laid over their game as it is now, and judged beside that one.
      If only both together break something, they get both and are told so: that is nothing to pay a second try for.
   No page in here, so tests/helper.test.js plays whole rounds in node. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports, need = function (name, file) { return node ? require(file) : Remi[name]; };
  var C = need('choices', './choices.js'), wish = need('wish', './wish.js'), words = need('words', './words.js'), exact = need('exact', './exact.js'), named = need('named', './named.js'), rooms = need('room', './room.js'), hands = need('hands', './hands.js'), eyes = need('eyes', './eyes.js'), all = C.all;
  var LOOK = 'Code found nothing wrong. Look at the picture yourself: is it what the wish asks for? If it is, change nothing more: {}. If not, mend it.', LATE = 110000, SLOW = 15000, SOON = 1000;
  var same = function (a, b) { return JSON.stringify(a) === JSON.stringify(b); }, copy = function (v) { return JSON.parse(JSON.stringify(v)); };
  /** The same game, whether its way was found already or not. */
  var alike = function (a, b) { return a === b || same(Object.assign({}, a, { way: 0 }), Object.assign({}, b, { way: 0 })); };
  var set = function (s) { var o = Object.create(null); s.trim().split(/\s+/).forEach(function (w) { o[w] = true; }); return o; };

  // --- what costs nothing -----------------------------------------------------------------------------------------------------------------------
  /* wish.js is made for a box where nothing costs anything: it takes the words that it knows and may leave out the rest. Here a wish counts as understood only when every
     word of it is one that the rules use: "a story with a wizard" is no wish for a witch, and "spikes before the light" says where. */
  var USED = set('leave leaves stays a about all also an and any are as at be bit but can could do does every everywhere everything exactly extra for from get gets getting give go good has have he her hers him his i id im in into instead is isnt it its just lets let like little look looks lot lots make makes ' +
    'many me more most much my new no none not nothing now of off on one only other our out please pls plus put quite really she should so some than that the them then there they this to too turn us very want wanna way we what with without would you your need needs feel feels remi play ' +
    'add another alot change keep use reset delete destroy erase clear kill rid drop increase decrease reduce raise remove set take switch swap replace away again back enough few fewer less least half halve twice double triple times percent max maximum min minimum full zero possible sick dont ' +
    'two three four five six seven eight nine ten eleven twelve fifteen twenty thirty fifty hundred up down by ' +
    'music tune song melody sound sounds bell bells laser glass wooden effects volume loud louder quiet quieter silent mute calm calmer slow slower slowly sad happy happier tense scary harp clock ' +
    'stop super mega ultra extremely extra noise noises silence hate rate normal somebody ' +                // whether each of them did something looks named.js
    'foe foes enemy enemies monster monsters kettle kettles baddies guys bad coin coins money gold spike spikes trap traps thorns flyer flyers stove stoves box boxes crate crates hole holes gap gaps boss sparks shots bullets shoot shoots shooting gun recoil weak weaker strong stronger ' +
    'jump jumps jumping hop hops height block blocks tiles strength small smaller short shorter tiny high higher highest low lower run runs running speed fast faster fastest slowest quick quicker hit hits blow blows punch weight hard harder heavy heavier soft softer light lighter shake shakes shaking screen gravity air float floaty snappy fall falls difficult easy easier game level room road ' +
    'hero frog knight witch wanderer tin nettle character player skin coat armour armor hood cape apron pencil scarf feather suit clothes colour color coloured colored ' +
    'world place sky time night day morning evening noon midday midnight sunset sunrise dawn dusk spring magic dark darker bright brighter sunny mist misty fog foggy forest meadow ember autumn lilac desert moonlight ' +
    'blue green red purple violet pink rose orange yellow golden sand beige brown white silver grey gray black turquoise teal cyan navy pale deep endless runner runandshoot normal tested usual');
  var KEEPS = set('umbrella umbrellas seat seats chair chairs stool stools bench benches wing wings claw claws dive dives castle damage hurt hurts takes save point points health life start beginning'), halls = false, bouts = false,      // what is known only in a castle, and only in a duel
    BOUTS = set('rival rivals opponent computer cpu fighter gatekeeper duel fight fighting health life lives hp hearts damage hurt hurts cuts round rounds clock timer seconds stage bridge arena ring plank smarter tougher dumber wider narrower wide narrow better worse longer shorter larger his level');
  var TINT = /\b(blue|green|red|purple|violet|lilac|pink|rose|orange|gold|golden|yellow|sand|beige|brown|white|silver|gr[ae]y|black|turquoise|teal|cyan)\b/g, NAMED = /\b(call|name|rename|title|called)\b.*$/;
  var UNSURE = /\bbut not\b(?! (too|so)\b)|(?!\bsounds? like\b)\b\w+ like (a|an|the|on|in)\b/;
  /** "to loud" is too loud. */
  var TOO = /\b(is|its|it's|are|was|feels?|goes|looks?|way|much|bit) to (?=(loud|quiet|strong|weak|hard|easy|fast|slow|high|low|dark|bright|big|small|many|much|floaty|snappy|heavy|soft)\b)/gi;
  /* What nothing here can do, said as plainly as this: no need to pay for the answer that it is big. */
  var BIG = /\b(second|2nd|third|next|more|two|three|four|five|ten|many|several|\d+) (different )?(rooms?|levels?|worlds?|stages?|chapters?)\b|\b(second|2nd|another|new) (guns?|weapons?|roads?)\b|\blevels\b|\b(stor(y|ies)|quests?|dialogues?|talk(s|ing)? (to|with)|shops?|inventory|multiplayer|online|(two|2) players?|save ?(points?|games?|slots?)|3 ?-?d|double jumps?|new moves?|more (lives|hearts)|pets?)\b/i, BOSS = /\bboss(es)?\b/i;
  /* And what he says himself that nothing here can do, when the wish is only that: a dragon, wings, rain, another size of the hero. A place or a colour beside it, and somebody may still find a way: "a tower like a dragon". */
  var NEVER = /\b(?:dragons?|zombies?|ghosts?|aliens?|dinosaurs?|robots?|giants?|unicorns?|horses?|birds?|cars?|bikes?|trains?|planes?|wings?|jetpacks?|balloons?|fly|flying|swim|swimming|ride|riding|rain|raining|rainy|snow|snowing|snowy|storms?|thunder|lightning|weather|trampolines?|lasers?|bombs?|rockets?|cannons?|bows?|swords?)\b/gi,
    SIZES = /\b(?:big|bigger|small|smaller|tiny|huge|larger|taller|giant|fat|fatter)\b.*\b(?:hero|frog|remi|knight|witch|him)\b|\b(?:hero|frog|remi|knight|witch|him)\b.*\b(?:big|bigger|small|smaller|tiny|huge|larger|taller|giant|fat|fatter)\b/i, GUNS = /\b(?:guns?|pistols?)\b/gi,
    ROUND = set('me us a an un una une ein eine einen een the some one it is him her he she his i we you want wants would like love need to add put make let give have has get can could may shall should will with and there be more big bigger small little huge real really very so super much more extra red blue green black white pink purple gold yellow orange please pls now in here that who which also too then hero frog remi knight witch my game');
  function never(t, game) {
    var plain = C.plain(t).toLowerCase(), left = plain.replace(NEVER, ' ').replace(game.gun ? /$^/ : GUNS, ' '); if (game.halls && /\bwings?\b/.test(plain)) return false;
    return (left !== plain || SIZES.test(plain) && (left = left.replace(/\b(?:tiny|smaller|larger|taller|giant|fat|fatter|much)\b/g, ' '), true)) && left.split(/[^a-z]+/).every(function (w) { return !w || ROUND[w]; });
  }
  function big(t, game) { if (wish.armed(C.plain(words.abroad(t) || t).toLowerCase(), game)) return false; return never(words.abroad(t) || t, game) || !(/\broom\b/.test(t) && /\b(empty|clear)\b/.test(t)) && (BIG.test(game.halls ? t.replace(/\bdouble jumps?\b|\b(?:save|rest) ?points?\b/gi, ' ') : t) || !game.gun && BOSS.test(t) || !!exact.whose(C.plain(t).toLowerCase())); }

  function known(text, changes) {
    text = named.apart(named.clear(text)).replace(/\b(rapid fire|machine gun|firing rate|fire rate|gun kicks?|(?:no|less|more|the) kick)\b/gi, 'gun less');
    if (has(changes, 'gun')) text = text.replace(/\b(less|more) often\b/gi, '$1'); var t = named.apart(named.clear(words.abroad(text) || words.quick(text))), ears = [words.hear(t, true) || t, words.hear(t) || t];      // typing mistakes mended, and once more as another language
    return ears.some(function (e) { return used(e.toLowerCase(), changes); });
  }
  function used(t, changes) {
    var inks; t = t.replace(/(^| and |, ?)(?:call|name) (?:him|her) [a-z'-]+$|^(?:call|name) (?:him|her) [a-z'-]+(?=,| and )/g, ' ');      // a hero carries no name, and he says so
    if (has(changes, 'name')) t = nameless(t, changes.name.toLowerCase());
    if (UNSURE.test(t)) return false;
    if (!inked(t, changes)) return false;
    if (has(changes, 'hero') && (has(changes.hero, 'arm') || has(changes.hero, 'gun'))) return true;      // wish.js, armed: it takes a sentence only when it knows every word
    return t.replace(/'/g, '').split(/[^a-z]+/).every(function (w) { return !w || USED[w] || halls && KEEPS[w] || bouts && BOUTS[w] || /^(s|t|x|px)$/.test(w); });
  }
  function inked(t, changes) {
    var inks = (t.match(TINT) || []).length;                                   // "a black knight in a red world": two colours want two places
    if (inks > 1 && !/\b(from|instead|into|not|to)\b/.test(t) && inks > ['main', 'second'].filter(function (k) { return has(changes.hero || {}, k); }).length + (has(changes.world || {}, 'mood') ? 1 : 0)) return false;
    return true;
  }
  /* A word he does not know throws no wish away: he does what he understood, says what he did not, and Undo stands beside it. A near miss costs one tap, a refusal costs the wish.
     Only where a word turns the wish round, or counts what no rule here can count, he asks: "except", "unless", "every second", "twice", "when". */
  var RISK = /\b(?:buttons?|counters?|doors?|menus?|shops?|mouse|keys?|timers?|tap|swipe|cycle|screens?|over time|seconds?|minutes?|wins|except|besides|apart from|(?:everything|everyone|all|anything|nothing) but|unless|until|till|only|just the|instead|if|when(?:ever)?|while|after|before|every (?:second|other|third|\d+)|each|once|twice|thrice|times|half|left|rather|but not(?! too| so| much)|neither|nor|nie|niemals|nooit|jamais|nunca|who|which|whose|as (?:many|much|high|fast|loud|quiet|slow) as)\b/,
    FILL = set('job done meant said asked perfect driving outside challenge forever birthday since christmas father mother kindly reduce number son daughter sister brother little wants wanted how unfair dangerous ugly colours colors over fly barely anymore bigger slightly lowest highest different touch jungle else background game games kid kids child children year years old day today moment because afraid needs needed asks says am kick kicks health annoying takes long them they beat bats bat swarm spawn boost attack attacks punches punch lava volcano spooky scary wizard im hes shes its theres youre were theyre thats hey um uh uhm hmm bro dude man buddy mate lol haha plz pls plzz plzzz please maybe perhaps think guess feel actually really even still yet again already first then finally now ok okay well tad couple million thousand hundred ton tons loads load plenty bunch heaps crazy super duper mega ultra insanely pretty quite kinda sort kind of just literally totally want wanna need gotta love like hate cool good great nice fine bad boring fun sorry thanks thank you to fight find play with around everybody both same rest stays stay mode way hard easy yes yeah yep no never mind wish would could should can cant'),
    WHY = /[,.!]? ?\b(?:because|cause|cuz|coz|bc|so (?:that|i|we|he|she|my|it)|(?:it'?s|its|it is|it hurts|i'?m|i am|i|we|my|this is|that is|that'?s) (?!.*\b(?:more|less|fewer|faster|slower|higher|lower|louder|quieter|harder|easier|no|without|too)\b)).*$/;
  /** And here a wish is turned round, whether he knows the words or not. */
  var TURNS = /\b(?:didn'?t|nobody|noone|opposite|no (?:fewer|less)|no need|hate more|(?:should|must|shall) end|end the|less night|but not (?:day|noon|morning)|no more (?:\w+ ){1,3}than (?:now|before)|\b(?:off|mute|remove|delete|no)\b.*\band (?:the rest|everything else)$|(?:delete|remove|kill|erase|take away) (?:the |all |every )*(?:foe|enemy|monster|coin|spike|kettle|box|flyer|stove|hole|block)s? (?:by|near|next|at|on|in|under|over|beside|behind)|like (?:a|an) (?:snail|turtle|tortoise|sloth|old \w+|stone|rock)|hats?|as (?:many|much) \w+ as)\b/i;
  /** "I don't want to leave out the coins": leaving out with a no before it takes nothing away. What named.js could not turn into "keep the coins" is asked. */
  var SPARED = /\b(?:no|not|never|nobody|without|dont|(?:do|does|did|must|should|shall|can|ca|wo|would|could)n[t'\u2019]+)\b.*\b(?:leav\w+|keep\w*)\b.*\b(?:out|away)\b|\bleave no\b/i;
  function turned(t) { var c = named.clear(t); return TURNS.test(c) || SPARED.test(t) && !/\bkeep\b/.test(c); }
  /** -> null: he had better ask; '' : done, and nothing worth a word was left; else the words he did not understand. */
  function loose(text, changes) {
    var t = named.apart(named.clear(words.abroad(text) || words.hear(text, true) || words.quick(text) || text)).toLowerCase(), odd, cut, all;
    if (RISK.test(t) || !inked(t, changes) || /\b(?:don'?t|do not|never|stop)\b(?! (?:mind|change|touch))/.test(t) || BIG.test(halls ? t.replace(/\bdouble jumps?\b/g, ' ') : t) || /\bno (?!more|less)[a-z]+ (?:faster|slower|higher|lower|louder|harder)\b/.test(t) || /\b(?:down|falls?|falling|floaty?)\b/.test(t) && has(changes.feel || {}, 'speed')) return null;
    cut = t.replace(WHY, ''); if (/\w/.test(cut)) t = cut;
    all = t.replace(/'/g, '').split(/[^a-z\u00df-\u00ff]+/).filter(Boolean); odd = all.filter(function (w) { return !USED[w] && !(halls && KEEPS[w]) && !(bouts && BOUTS[w]) && !FILL[w] && !/^(s|t|x|px)$/.test(w); });
    if (!odd.length) return '';
    if (odd.length > 3) return '*';                                          // so much of it: which word it was helps nobody
    t = t.replace(/[^a-z\u00df-\u00ff' ]+/g, ' ').replace(/ +/g, ' ').trim();
    cut = new RegExp("(?:\\b(?:like|as|with|to|in|on|at|for|than|through|from|and) )?(?:\\b(?:a|an|the|his|her|my) )?\\b" + odd[0] + '\\b(?:.*\\b' + odd[odd.length - 1] + '\\b)?').exec(t.replace(/'/g, ''));
    return (cut && cut[0].split(' ').length < 6 ? cut[0] : odd.join('" and "')).trim();
  }
  /** The wish without the name: what stands behind it has to be known like everything else. */
  function nameless(t, name) {
    var m = NAMED.exec(t), at = m ? t.indexOf(name, m.index) : -1;
    return !m ? t : at < 0 || name.length >= C.all.name.most ? t.replace(NAMED, '') : t.slice(0, m.index) + ' ' + (words.abroad(t.slice(at + name.length)) || t.slice(at + name.length)).toLowerCase();
  }
  function has(o, k) { return !!o && Object.prototype.hasOwnProperty.call(o, k); }

  /** One line of the box. */
  var WHYNOT = /(^|[,.;!?] *)((?:(?:hey|hi|ok|okay|so|and|but|please|remi)[,!]? +)*)why (?:don'?t|do not) (?:you|we) /gi;          // "why don't you add coins" is a wish for coins, and no "don't"
  // "don't call it Bob" asks for nothing: it is no reason to send the rest of the line to the builders
  var UNNAMING = /(?:\b(?:and|but|then) +)?(?:\bplease +)?\b(?:do not|don'?t|never) +(?:ever +)?(?:call|name|rename|title)\b(?:(?!\b(?:and|but|then)\b)[^,.;!?])*/gi;
  function one(line, game, how) {
    line = line.replace(WHYNOT, '$1$2');
    if (named.talk(line)) return { way: 'answer', act: false };
    if (has(large, plainly(line, game))) return { way: 'big', big: [line], told: true };
    var full = line, bare = named.clear(line); bare = named.spares(words.abroad(bare) || bare).rest; if (bare) line = bare;      // what shall stay is no wish. Whether it did stay wish() sees by the whole line
    var text = line.replace(TOO, function (all, a) { return a + ' too '; }), a = wish(bare ? full : text, game, how), to = Object.keys(a.changes).length ? host.change(game, a.changes) : game, some = !alike(to, game), sure = !/I don't know what to do\.$/.test(a.says) && !(a.left || []).length && (!a.act || a.act === 'noise'), vague = a.act === 'noise' && !some, odd = '';
    if (a.stays) return { way: 'answer', act: false };      // "don't call it Bob": nothing to build
    full = full.replace(UNNAMING, ' ').trim(); text = text.replace(UNNAMING, ' ').trim();
    var rest = a.order ? a.order.split(', ') : [], small = a.order ? rest.reduce(function (t, r) { return t.replace(r, ' '); }, text) : text;
    if (some && turned(full) && !has(a.changes, 'name')) return { way: 'ask' };
    if (some && sure && (known(small, a.changes) || (odd = loose(small, a.changes)) !== null) && rest.every(function (r) { return big(r, game); })) return { way: 'free', game: to, says: (a.order ? alone(small.replace(/^[\s,]*(and|then|but)?\s+/i, ''), game, how) : a.says) + lost(odd), big: rest };
    if (!some && a.order && big(text, game) && (!/\band\b|,/.test(text) || never(text, game))) return { way: 'big', big: [line] };
    if (!a.order && !(!some && (a.left || []).length) && (a.act && !some && !(vague && !known(text, {})) || !some && (words.question(text) || known(text, {})) || has(ACTS, a.act))) return { way: 'answer', act: !!a.act };
    return asLine(full, game, how) || { way: 'ask' };
  }
  /** What the line below the game would do of it at once, the box does for free as well, and in the same words. 'part': he can't be sure that this was all of it, so whoever wants more can ask for it then. With a second room or a story in it, it is no small wish. */
  function asLine(line, game, how) {
    var a = BIG.test(line) ? { changes: {} } : sure(line, wish(line, game, how), game), to;
    if (a.act && !/^(?:noise|keep|open)$/.test(a.act) || !Object.keys(a.changes).length) return null;
    to = host.change(game, a.changes); return alike(to, game) ? null : { way: 'part', part: true, game: to, says: a.says, big: [] };
  }
  /* The line below the game does what he understands at once. More or less of something is only done when every word beside it is known: "turn it down like an owl would" is no guess for him. What he left out and says so may stand there. */
  var MILD = /\b(?:over (?:a |the )?(?:houses?|spikes|foes|walls?|holes?)|steps|their|power|spit|bigg?er|empty|leaps?|blank|clean)\b/gi;
  function sure(text, a, game) {
    var own = String(text); halls = !!game.halls; bouts = !!game.bout; if (halls) text = named.castled(text);
    text = String(text).replace(WHYNOT, '$1$2').replace(UNNAMING, ' ').trim();
    var c = a.changes || {}, to, how = '', rest, odd, no = { changes: {}, says: "I can't do that one here. The builders at Ghost Code can. Shall I write it down for them?", order: halls ? own.trim() : text, pose: 'think', unsure: true }; if (!Object.keys(c).length || a.act && a.act !== 'noise' || has(c, 'kind')) return a;
    if (turned(text) && !has(c, 'name')) return no;
    to = host.change(game, c); how = Object.keys(named.changed(game, to)).filter(function (k) { return /^(?:count|road|gun|halls|bout|feel|foes)\.|^sound\.(?:music|loud)$/.test(k); }).length;
    if (!how) return a;
    rest = named.clear(text); rest = (named.spares(words.abroad(rest) || rest).rest || rest).replace(TOO, function (all, a) { return a + ' too '; }); (a.order ? a.order.split(', ') : []).concat(a.left || []).forEach(function (r) { if (/\D/.test(r)) rest = rest.replace(new RegExp(r.replace(/[^a-z0-9 ]/gi, '.'), 'i'), ' '); });
    if (known(rest.replace(/\b(?:because|cause|so that|for) .+$/i, ' ').replace(MILD, ' '), c)) return a;
    odd = loose(rest, c); if (odd !== null) return !odd ? a : Object.assign({}, a, { says: a.says + lost(odd), order: a.order || (halls ? own.trim() : text) });
    return no;
  }
  function lost(odd) { return !odd ? '' : odd === '*' ? ' Not all of it I understood.' : ' "' + odd + '" I did not understand.'; }
  /** What he says to the part that he does himself. */
  function alone(text, game, how) { var a = wish(text, game, how); return a.order ? '' : a.says; }
  var ACTS = { 'new': 1, copy: 1, drop: 1, surprise: 1 };
  /** What was asked for in this visit and came back as too big for here. Asked once more it would come back once more, for the same price: so it is known now, and only a second, clear choice pays for it again. */
  var large = {};
  function plainly(line, game) { return C.kind(game) + ' ' + line.toLowerCase().replace(/[.!?,]+$/, '').replace(/^(?:(?:please|can you|i want|i want to|give me|add|put|make|build|with) )*(?:(?:an?|the|some) )?/, '').trim(); }
  function isLarge(list, game) { list.forEach(function (l) { if (l.trim()) large[plainly(l.trim(), game)] = true; }); }
  /** "A bit higher", right after a tower was built: the tower is meant, not his jump. Only somebody who knows what was wished before can do that. */
  var LEAN = set('no nope now and but still even make it that this them a bit little lot much way too more less please pls not so high higher low lower long longer short shorter wide wider big bigger small smaller');
  function leans(text) {
    var e = visit[visit.length - 1];
    return !!e && e.by && !!e.to && !same(e.was.room, e.to.room) && !!host.offer && !!host.offer() && String(text).toLowerCase().split(/[^a-z]+/).every(function (w) { return !w || LEAN[w]; });
  }
  function sort(text, game, how) {
    var lines = String(text || '').split('\n').map(function (l) { return l.trim(); }).filter(Boolean), out = { way: '', game: game, says: [], big: [] }, free = 0, told = 0, done = {};
    if (lines.length > 1 && lines.some(function (l) { return !named.talk(l); })) lines = lines.filter(function (l) { return !named.talk(l); }); else if (lines.length > 1) lines = lines.slice(0, 1);      // a "thanks!" on a line of its own
    if (!lines.length) return { way: 'none' };
    if (held && held.text === String(text).trim() && alike(held.game, game)) return { way: 'ask', half: held.half };
    if (leans(text)) return { way: 'ask' };
    if (lines.length === 1) { out = one(lines[0], game, how); return Object.assign(out, { says: out.says || '' }); }
    for (var i = 0; i < lines.length; i++) {                               // all or nothing: half of a wish done for free and half of it asked for would come in two pieces
      var r = lines[i].length < 300 ? one(lines[i], out.game, how) : { way: 'ask' };
      if (r.way === 'free' && Object.keys(done).some(function (k) { var again = named.changed(out.game, r.game)[k]; return again && (/^(name|world|hero)|^sound\.tune/.test(k) || /^(feel|sound|gun|halls|road)/.test(k) && again !== done[k]); })) return { way: 'ask' };      // "make it night", and on the next line "make it day"
      if (r.way === 'free') { Object.assign(done, named.changed(out.game, r.game)); free++; out.game = r.game; if (r.says) out.says.push(r.says); } else if (r.way !== 'big') return { way: 'ask' };
      out.big = out.big.concat(r.big); if (r.told) told++;
    }
    return { way: free ? 'free' : 'big', game: out.game, says: out.says.slice(0, 2).join(' '), big: out.big, told: told === lines.length };
  }

  // --- two hands in one game --------------------------------------------------------------------------------------------------------------------
  var PART = { name: 'the name', hero: 'the hero', world: 'the world', room: 'the room', feel: 'the feel', sound: 'the sound', road: 'the road', gun: 'the gun', halls: 'the castle', bout: 'the stage', moves: 'his moves', noises: 'the sounds', kind: 'the kind of game' };
  function lay(base, to, mine) {
    var both = [], out, kb = C.kind(base), kt = C.kind(to), km = C.kind(mine), frame, met = function (what) { if (both.indexOf(PART[what]) < 0) both.push(PART[what]); };
    if (alike(base, mine)) return { game: to, both: both };
    if (alike(base, to) || alike(to, mine)) return { game: mine, both: both };
    if (km !== kb && (kt !== kb || !same(base.room, to.room) || !same(base.road, to.road) || !same(base.gun, to.gun) || !same(base.halls, to.halls) || !same(base.bout, to.bout))) met('kind');
    if (km === kb && kt !== kb && !same(base.room, mine.room)) met('room');
    frame = km !== kb ? mine : to; out = copy(frame);                      // another kind of game has a room and dials of its own: those of whoever changed it
    var pick = function (what, b, t, m) { if (!same(b, m) && !same(b, t) && !same(t, m)) met(what); return same(b, m) ? t : m; };
    out.name = pick('name', base.name, to.name, mine.name);
    ['hero', 'world', 'feel', 'sound', 'road', 'gun', 'halls', 'bout'].forEach(function (g) { if (base[g] && to[g] && mine[g]) Object.keys(base[g]).forEach(function (k) { out[g][k] = pick(g, base[g][k], to[g][k], mine[g][k]); }); });
    ['moves', 'noises'].forEach(function (g) { Object.keys(Object.assign({}, base[g], to[g], mine[g])).forEach(function (k) { var v = pick(g, base[g][k], to[g][k], mine[g][k]); if (v === undefined) delete out[g][k]; else out[g][k] = v; }); });
    if (km === kb && kt === kb) out.room = cells(base.room, to.room, mine.room, base.kind, function () { met('room'); });
    out.way = [mine, to].filter(function (g) { return same([C.kind(g), g.room, g.feel], [C.kind(out), out.room, out.feel]); }).map(function (g) { return g.way; })[0] || [];
    return { game: C.clean(out), both: both };
  }
  /** Sign by sign. What there is only once moves as a whole; where that does not come out even, the room stays as the person drew it. */
  function cells(base, to, mine, kind, met) {
    if (same(base, mine)) return to; if (same(base, to)) return mine;
    var most = C.rules(kind).most, find = function (r, s) { var y = r.findIndex(function (l) { return l.indexOf(s) >= 0; }); return y < 0 ? '' : r[y].indexOf(s) + ',' + y; }, out;
    var theirs = Object.keys(most).filter(function (s) { return most[s] === 1 && find(base, s) !== find(mine, s); });
    out = mine.map(function (l, y) { return l.split('').map(function (c, x) { var t = to[y][x]; if (c !== base[y][x]) { if (t !== base[y][x] && t !== c) met(); return c; } return theirs.indexOf(t) >= 0 ? '.' : t; }).join(''); });
    if ('PG'.split('').every(function (s) { return rooms.count(out, s) === 1; }) && Object.keys(most).every(function (s) { return rooms.count(out, s) <= most[s]; })) return out;
    met(); return mine;
  }

  // --- what is shown ----------------------------------------------------------------------------------------------------------------------------
  var host = { change: C.change }, me = { at: 'box', n: 0, note: null, work: null, card: null }, run = null, seen = null, last = { text: '', agent: '', mine: [] }, back = { text: '', at: 0 }, visit = [];      // back: the wish whose change was just taken back
  function show(at, more) { me = { at: at, n: me.n + 1, note: null, work: null, card: null }; Object.keys(more || {}).forEach(function (k) { me[k] = more[k]; }); host.draw(); }
  /** box: what stood in the box when this was said. A button that asks for the same wish once more is there only as long as that wish is. */
  function note(kind, text, acts) { show('box', { note: { kind: kind, text: text, acts: acts || [], agent: doer(last.agent), box: host.wishes().join('\n') } }); }
  /** Who is asked: whoever was meant, if he is still there. */
  function doer(agent) { var o = host.offer(); return !o ? agent : o.agents.indexOf(agent) >= 0 ? agent : o.agents[0]; }
  /** The wish is done, and what of it is too big stands in its place. Whatever else came into the box meanwhile stays. */
  function swap(mine, big) {
    var list = host.wishes().slice(); mine.forEach(function (l) { var i = list.indexOf(l); if (i >= 0) list.splice(i, 1); });
    host.wishes(big.filter(function (b) { return list.indexOf(b) < 0; }).concat(list));
  }
  /** One line for the whole wish: "116 credits for 2 tries". */
  function sum(costs) {
    var n = costs.map(function (c) { var m = /^(\d+) credits?$/.exec(c); return m ? +m[1] : NaN; }), all = n.reduce(function (a, b) { return a + b; }, 0);
    return !costs.length ? '' : costs.length === 1 ? costs[0] : isNaN(all) ? costs.join(' and ') : all + ' credits for ' + costs.length + ' tries';
  }
  var spent = function (r) { return r.costs.length ? ' It cost ' + sum(r.costs) + '.' : ''; };
  /** Are both halves of the picture worth a look: the hero from near, and the place that changed? */
  function two(parts) { var on = function (k) { return parts.indexOf(k) >= 0; }; return !on('kind') && on('hero') && (on('room') || on('road')); }
  /** The two pictures, and which halves of them show something: the place that changed. all: it changed everywhere, so no place in it is the one to look at. null: this change can't be seen in a picture. */
  function pictures(was, game, look) {
    var parts = eyes.parts(was, game), on = function (k) { return parts.indexOf(k) >= 0; }, p = look && look.picture, wide;
    if (!['kind', 'hero', 'world', 'room', 'road', 'moves'].some(on)) return null;
    if (!p || !p.url) return { none: true };
    wide = p.w > p.h * 2.5;
    return { before: look.was && look.was.url ? look.was.url : '', after: p.url, all: on('kind') || on('world'), built: on('room') || on('road'), halves: !wide ? ['all'] : on('kind') ? ['left'] : two(parts) ? ['left', 'right'] : ['right'] };
  }

  // --- what was wished before -------------------------------------------------------------------------------------------------------------------
  /* The last three wishes of this visit and what came of them, for "a bit bigger" or "no, blue". by: somebody was asked for it. Only this game: another one begins with an empty list. */
  function remember(wish, was, to, came, by, half) { visit = visit.concat({ wish: wish, was: was, to: to, came: came, by: !!by, half: !!half }).slice(-4); }      // one more than is told: a half that he did himself falls away when the whole is asked for
  var KEPT = 'It was kept.', BACK = 'It was taken back, so nothing of it is in the game.';
  function earlier(text) {
    return visit.filter(function (e) { return !(e.half && e.wish === text); }).slice(-3).map(function (e) { return { wish: e.wish, did: e.to ? exact.lines(e.was, e.to).slice(0, 3).join(', ') : '', came: e.came }; });
  }
  /** Undo or Redo above the game: is it one of these changes that came or went? */
  function moved(from, to) { visit.forEach(function (e) { if (e.to && alike(from, e.to) && alike(to, e.was)) e.came = BACK; else if (e.to && alike(from, e.was) && alike(to, e.to)) e.came = KEPT; }); }

  // --- the round --------------------------------------------------------------------------------------------------------------------------------
  function step(r, at, asks) { r.work.step = at; r.work.been[at] = true; r.work.nth = r.nth; r.work.asks = !!asks; r.work.said = ''; r.work.yes = false; slow(r, at !== 'read'); host.draw(); }
  function slow(r, on) { r.work.slow = false; clearTimeout(r.slow); if (on) r.slow = setTimeout(function () { if (run === r) { r.work.slow = true; host.draw(); } }, SLOW); }
  /** What he had done of the wish by himself. The note says that it is in again, or "as it was" would sound as if it were gone. */
  function out(r) { if (r.half && !r.out) { r.out = true; host.half(r.half, false); } }
  /** The wish whose free half lies in the game while the rest of it could not be asked for: done once more it would be there twice. */
  var held = null;
  function in_(r) { if (!r.half || !r.out) return ''; r.out = false; host.half(r.half, true); held = { text: r.wish, half: r.half, game: host.now() }; return ' The part I did myself is still in it.'; }
  function ask(text, agent, mine, half) {
    var game = host.now(), offer = host.offer(), r = run = { of: 'w' + Date.now().toString(36) + Math.random().toString(36).slice(2, 8), wish: text, agent: agent, nth: 0, tries: [], costs: [], big: [], odd: [], both: [], base: game, game: game, first: null, seen: null, good: null, alone: null, faults: null, words: '', again: 0, blind: 0, laying: false, open: false, job: null, mine: mine, price: offer.price, most: offer.tries, earlier: earlier(text), half: half, out: !!half };
    r.work = { wish: text, agent: agent, price: offer.price, step: '', been: {}, nth: 0, asks: false, said: '', slow: false, waits: false, yes: false };
    show('work', { work: r.work }); step(r, 'read'); host.say('start');
    r.job = seen && alike(seen.game, game) && seen.picture.url ? Promise.resolve(seen) : host.look({ game: game, wish: text });
    then(r, function (s) { r.first = r.seen = seen = s; next(r); });
  }
  /** Goes on when the thing he waits for is done, unless somebody has stopped him since. */
  function then(r, f) { r.job.then(function (v) { if (run === r) f(v); }).catch(function (e) { console.warn(e); if (run === r) fail(r, 'failed'); }); }
  function next(r) {
    var from = Date.now(), offer = host.offer(), s = r.seen;
    if (!offer) { if (r.good) land(r); else fail(r, 'gone'); return; }
    if (!r.nth && offer.price !== r.price) { fail(r, 'price'); return; }
    r.nth++; step(r, r.nth === 1 ? 'change' : r.eye ? 'look' : 'mend', true);
    r.job = host.ask({ of: r.of, nth: r.nth, agent: r.agent, wish: r.wish, ask: hands.brief(r.game, { wish: r.wish, facts: s ? s.says : [], tries: r.tries, before: r.base, earlier: r.earlier }), picture: s && s.picture.url || '',
      onWords: function (t) { if (run === r) { r.open = true; r.work.said = hands.said(t); r.work.slow = false; host.draw(); } },
      onWaits: function (on) { if (run !== r) return; from = Date.now(); r.work.yes = on; slow(r, !on); host.draw(); host.say(on ? 'yes' : 'goes'); } });      // Ghost Chat asks the person first
    then(r, function (a) {
      var no = a.error === 'stopped' && r.work.yes; r.open = r.open && !a.ok && a.error === 'failed' && !a.cost; r.work.yes = false; if (a.cost) r.costs.push(a.cost);
      if (a.ok) answered(r, hands.read(a.text, r.game)); else if (r.good) land(r); else fail(r, no ? 'no' : a.error === 'failed' && Date.now() - from > LATE ? 'late' : a.error);
    });
  }
  function more(r) { return !!host.offer() && r.nth < r.most; }
  function answered(r, got) {
    var to = host.change(r.game, got.parts);
    got.big.forEach(function (b) { if (r.big.indexOf(b) < 0) r.big.push(b); }); isLarge(got.big, r.game);
    if (!alike(to, r.game)) { r.words = got.words || r.words; r.odd = got.problems; r.game = to; r.alone = null; check(r); return; }
    if (r.good) land(r);                                                   // he has looked, and it is as it should be
    else if (!r.faults && r.big.length) { over(r); remember(r.wish, null, null, 'It was too big for here.', true); if (!r.half) isLarge(r.wish.split('\n'), r.game); tooBig(r.big, got.words, r.mine, sum(r.costs), in_(r)); }
    else if (got.problems.length && !r.lost && more(r)) { r.lost = true; r.tries.push({ words: got.words, problems: got.problems }); next(r); }      // one answer may get lost, not two
    else if (r.faults) fail(r, 'broken');                                  // something is wrong, and he has no more ideas
    else if (!got.problems.length) unchanged(r, got.words || 'Nothing had to be changed.');
    else fail(r, got.words ? 'unfit' : 'odd');
  }
  function unchanged(r, text) { over(r); remember(r.wish, null, null, 'Nothing was changed.', true); note('same', text + spent(r) + in_(r)); host.say('same'); }
  /** Did somebody change something by hand meanwhile? Then the answer lies on top of that, and theirs stays. alone: the answer over the game it was made for. */
  function laid(r) {
    var mine = host.now(), l; if (alike(mine, r.base)) return;
    if (!r.alone) r.alone = { game: r.game, first: r.first };
    l = lay(r.base, r.game, mine); r.game = l.game; r.base = mine; l.both.forEach(function (b) { if (r.both.indexOf(b) < 0) r.both.push(b); });
  }
  function mine(r) { unchanged(r, r.both.length ? 'You changed ' + r.both.join(' and ') + ' yourself meanwhile, so yours stays and my change is left out.' : 'You have done that yourself meanwhile.'); }
  /** Whoever plays is not disturbed. And while nobody sees the page the game stands still: there would be no picture and no test player. */
  function away() { return host.playing() || host.hidden(); }
  function check(r) {
    if (away()) { if (host.playing() && !r.told) { r.told = true; host.say('ready'); } r.work.waits = host.playing(); host.draw(); r.job = new Promise(function (go) { setTimeout(go, 300); }); then(r, function () { check(r); }); return; }
    r.work.waits = false; laid(r); if (alike(r.game, r.base)) { mine(r); return; }
    step(r, 'look');
    if (alike(r.first.game, r.base) && !r.first.blind) { looked(r); return; }
    r.job = host.look({ game: r.base, wish: r.wish }); then(r, function (s) { r.first = s; looked(r); });      // their game is another one by now: what was broken in it before is not the answer's doing
  }
  function wrongs(s, before) { return eyes.faults(s, before).filter(function (f) { return !/does not answer/.test(f); }); }      // a game that stands still is no fault of the answer
  function looked(r) {
    r.job = host.look({ game: r.game, before: r.first, wish: r.wish });
    then(r, function (s) {
      if (!alike(host.now(), r.base) && r.again++ < 3 || away() || s.blind && r.blind++ < 3) { check(r); return; }
      var wrong = wrongs(s, r.first); r.seen = s;
      if (!wrong.length) {
        r.good = { game: r.game, base: r.base, first: r.first, look: s, words: r.words, odd: r.odd };
        if (r.laying || r.nth !== 1 || !more(r) || !drawn(r.base, r.game) || !s.picture.url) { land(r); return; }
        r.eye = true; r.tries.push({ words: r.words, problems: r.odd, faults: [LOOK] }); next(r); return;
      }
      if (r.laying) { put(r, s, wrong); return; }
      if (r.good) { land(r); return; }                                     // his second look made it worse: the first one was fine, so nobody pays for a third
      if (!r.alone) { mend(r, wrong); return; }
      r.job = host.look({ game: r.alone.game, before: r.alone.first, wish: r.wish });      // is it the answer, or only both together?
      then(r, function (a) { if (wrongs(a, r.alone.first).length) mend(r, wrong); else put(r, s, wrong); });
    });
  }
  function mend(r, wrong) {
    r.faults = wrong; r.tries.push({ words: r.words, problems: r.odd, faults: wrong });
    if (more(r)) next(r); else fail(r, 'broken');
  }
  /** Were blocks or planks drawn by hand? A ready room and an empty one are tested, so nobody has to look at them. */
  function drawn(was, now) {
    var bare = function (g) { return g.room.join().replace(/[^#\-,]/g, '.'); }, of = all.games[C.kind(now)];
    if (C.kind(was) !== C.kind(now) || !of.room || bare(was) === bare(now) || bare(now) === bare({ room: rooms.empty(now.kind) })) return false;
    var starts = of.starts || all.starts; return !Object.keys(starts).some(function (k) { return bare(starts[k].game) === bare(now); });
  }
  function over(r) { clearTimeout(r.slow); run = null; }
  /** Over at once, and Ghost Chat is told. */
  function cut(r) { over(r); if (r.job && r.job.stop) r.job.stop(); }
  /** The good one goes to the person. It was made for the game of that moment: whatever they have done since stays, so then it is laid over and looked at once more, without a further question. */
  function land(r) {
    var g = r.good; r.game = g.game; r.base = g.base; r.first = g.first; r.words = g.words; r.odd = g.odd; r.alone = null;
    if (!alike(host.now(), r.base) && r.again < 3) { r.again++; r.laying = true; check(r); return; }
    put(r, g.look, []);
  }
  function put(r, look, wrong) {
    laid(r); if (alike(r.game, r.base)) { mine(r); return; }
    over(r); var was = r.base; host.land(r.game); seen = look;
    show('card', { card: { wish: r.wish, mine: r.mine, agent: r.agent, was: was, to: r.game, words: r.words, picture: pictures(was, r.game, look), cost: sum(r.costs), free: false, big: r.big, odd: r.odd, both: r.both, clash: wrong.length ? plain(wrong[0]) : '' } }); host.say('done');
  }
  /** A fault as a person reads it: without the numbers for whoever mends it. */
  function plain(fault) { return fault.replace(/ He jumps [\d.]+ blocks high.*$/, ''); }
  var WHY = {
    sign_in: 'Sign in first, then tap once more. Your wish waits here.', credits: 'There are not enough credits for this one. Get some in Ghost Chat, or say it as simply as you can: many small things I do myself, for free.',
    busy: 'Another wish is still being worked on. Wait a moment, then tap once more.', stopped: 'Stopped. Your game is as it was.', no: 'All right, then not. Your game is as it was, and your wish waits here.', price: 'The price has changed since you tapped, so I have asked nobody yet. Read it again, and tap once more if it is fine.', bad_request: 'That one did not go through. Say it in fewer words, or give it to Ghost Code.',
    failed: 'There was no answer this time. Your game is as it was. Try once more in a moment.', long: 'The answer was far too long to use, so I changed nothing. Try once more, or say it in fewer words.', late: 'That took too long, so I stopped it. Your game is as it was. Try once more, or say it in fewer words.', gone: 'Changing here is switched off just now. Your game is as it was, and Ghost Code can still build it.',
    odd: 'I could make no sense of the answer, so I changed nothing. Try other words, or give it to Ghost Code.', unfit: 'Nothing of the answer fits into your game, so I changed nothing. Try other words, or give it to Ghost Code.', broken: 'That did not work out, so your game stays as it was.'
  };
  function fail(r, why) {
    var bad = why === 'broken' && r.faults ? ' What stayed wrong: ' + plain(r.faults[0]) + ' Ghost Code can take its time with it.' : '', name = has(WHY, why) ? why : 'failed';
    over(r); if (r.nth && ['broken', 'odd', 'unfit'].indexOf(name) >= 0) remember(r.wish, null, null, 'It did not work out, so nothing was changed.', true);
    note(name, WHY[name] + bad + spent(r) + (r.open ? OPEN : '') + in_(r), ['broken', 'odd', 'unfit', 'bad_request', 'gone'].indexOf(name) >= 0 ? ['build'] : []); host.say(name);
  }
  function tooBig(list, said, mine, cost, more) { swap(mine, list); last.mine = list; note('big', (said || 'That is a bigger thing. It is built in Ghost Code.') + (cost ? ' It cost ' + cost + '.' : '') + (more || ''), ['build'].concat(said ? [] : ['force'])); host.say('big'); }

  function free(plan, text, agent, mine) {
    var was = host.now(), here; host.land(plan.game);
    here = { wish: text, mine: mine, agent: agent, was: was, to: plan.game, words: plan.says, picture: pictures(was, plan.game, null), cost: '', free: true, part: plan.part, big: plan.big, odd: [], both: [], clash: '' };
    if (here.picture) here.picture = { waits: two(eyes.parts(was, plan.game)) ? 2 : 1 };
    show('card', { card: here }); host.say('done'); if (here.picture) shoot(here, 0);
  }
  /** The two pictures of a free one come a little later, and only once somebody sees the page. */
  function shoot(c, n) {
    if (me.card !== c) return;
    if (host.hidden()) { setTimeout(function () { shoot(c, n); }, 300); return; }
    host.look({ game: c.to, before: c.was, wish: '' }).then(function (s) { if (s.stopped) return; if (s.blind && n < 3) { shoot(c, n + 1); return; } c.picture = pictures(c.was, c.to, s); seen = s; if (me.card === c) host.draw(); });
  }
  function go(text, agent, mine, half) {
    if (me.at !== 'box' || run) return '';                                  // a second tap never asks twice
    text = String(text || '').trim().slice(0, 4000); if (half) host.half(half, false); var plan = sort(text, host.now(), host.how()), offer = host.offer();
    if (half && !((plan.way === 'ask' || plan.way === 'part') && offer)) { host.half(half, true); half = null; plan = sort(text, host.now(), host.how()); }
    if (!half && plan.half && offer && Date.now() - back.at >= SOON) { half = plan.half; host.half(half, false); }
    if (half && plan.way === 'part') plan.way = 'ask';                       // that part he has done, and now somebody is asked for the whole
    if (plan.way === 'ask' && offer && text === back.text && Date.now() - back.at < SOON) { if (half) host.half(half, true); return ''; }      // that tap was the second half of the one on Undo
    mine = mine || host.wishes().slice(); last = { text: text, agent: agent, mine: mine };
    if (plan.way === 'none') host.say('empty');
    else if (plan.way === 'free' || plan.way === 'part') free(plan, text, agent, mine);
    else if (plan.way === 'big') tooBig(plan.big, '', mine, '');
    else if (plan.way === 'answer') { if (plan.act) swap(mine, []); note('answer', plan.act ? 'That I did myself, for free.' : 'That I answered up there, for free.' + (offer ? ' Not what you meant?' : ''), offer && !plan.act ? ['force'] : []); host.wish(text); }
    else if (offer) ask(text, doer(agent), mine, half); else { note('gone', WHY.gone, ['build']); host.say('gone'); }
    return plan.way;
  }
  /** What came back as too big before, asked for all the same: only by the button that says so and has the price on it. */
  function once(text, agent) { if (me.at !== 'box' || run || !host.offer()) return; last = { text: text.trim().slice(0, 4000), agent: agent, mine: host.wishes().slice() }; ask(last.text, doer(agent), last.mine); }
  /** The same wish, and now it is asked for: he understood it wrongly by himself. Is there another wish in the box by now, this is not the button for it. */
  function force() {
    if (run || !host.offer() || !last.text || me.at === 'box' && !(me.note && me.note.box === host.wishes().join('\n'))) return;
    var c = me.card, half = c ? c.part && c : me.note && me.note.half;       // his own half: it stays in the game, and is out of it only while somebody works on the whole
    if (half && !alike(host.now(), half.to) && !c) half = null;             // taken back or changed since: then the game is asked for as it is
    if (half) { half = { was: half.was, to: half.to }; if (c) { told(c.wish, c.was, c.to, true); host.keep(); } show('box'); host.half(half, false); if (host.wishes().join('\n').indexOf(last.text) < 0) swap([], [last.text]); last.mine = [last.text]; }
    else if (c) host.back(true);
    ask(last.text, doer(last.agent), last.mine, half || null);
  }
  function stop() {
    var r = run, done; if (!r) return;
    done = r.good; cut(r);
    note('stopped', WHY.stopped + in_(r) + (done ? ' One try was ready already.' : '') + spent(r) + (r.open ? OPEN : ''), done ? ['take'] : []); if (done) me.ready = r; host.say('stopped');
  }
  var OPEN = ' What was written of the last try may cost something too. Ghost Chat shows it.';
  /** Stopped while he looked at a good one: it is paid for, and one tap brings it. */
  function take() { var r = me.ready; if (!r || run) return; run = r; out(r); r.nth = 9; show('work', { work: r.work }); land(r); }
  function leave(drop) {
    var r = run || me.ready, w; me.ready = null; if (!r) return null;      // it waits no longer: put in now, or gone with its game
    cut(r); w = { good: false, cost: sum(r.costs), open: r.open };
    if (!r.good || drop) in_(r); else { out(r); r.again = 9; land(r); w.good = me.at === 'card'; }
    return w;
  }
  function keep(on) {
    var c = me.card; if (!c) return;
    swap(c.mine, c.big); remember(c.wish, c.was, c.to, KEPT, !c.free, c.part); host.keep();
    if (c.part && !on && host.offer()) { note('rest', 'Kept. Was there more in it? Then somebody can be asked for all of it, and what I did stays.', ['force']); me.note.half = { was: c.was, to: c.to }; host.say('kept'); return; }
    show('box', c.big.length && !on ? { note: { kind: 'rest', text: 'Kept. The bigger part waits here.', acts: ['build'] } } : {}); host.say(on ? 'more' : 'kept');
  }
  function undo() { if (me.card) host.back(); }
  function gone(kept) { var c = me.card; if (!c) return; remember(c.wish, c.was, c.to, kept ? KEPT : BACK, !c.free, kept && c.part); if (!kept) back = { text: c.wish, at: Date.now() }; show('box'); }
  function told(wish, was, to, half) { remember(wish, was, to, KEPT, false, half); }
  function forget() { var r = run; if (r) cut(r); seen = null; held = null; visit = []; last = { text: '', agent: '', mine: [] }; if (me.at !== 'box' || me.note) show('box'); return !!r; }

  Remi.helper = { begin: function (h) { host = Object.assign({ change: C.change, how: function () { return {}; }, hidden: function () { return false; }, half: function () {} }, h); large = {}; held = null; me = { at: 'box', n: me.n + 1, note: null, work: null, card: null }; run = null; seen = null; visit = []; back = { text: '', at: 0 }; }, sort: sort, sure: sure, lay: lay, go: go, once: once, force: force, stop: stop, take: take, keep: keep, undo: undo, gone: gone, forget: forget, leave: leave, doer: doer, told: told, moved: moved, drawn: drawn, working: function () { return !!run; }, state: function () { return me; } };
  if (node) module.exports = Remi.helper;
})(typeof globalThis !== 'undefined' ? globalThis : this);
