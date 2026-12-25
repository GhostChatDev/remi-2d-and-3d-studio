/* What somebody NAMED in a wish has to be found again in what changed: the thing, the dial, the number, the place, and whose it is. Else the wish is not understood whole.
     clear(line)                      the same wish without what is no wish: a greeting before it, thanks behind it, and for whom it is ("easy for my little brother")
     apart(line)                      a comma between two wishes that stand side by side: "more jump, less speed", "jump 80, speed 20", "no foes, no spikes"
     changed(was, to)                 what differs between two games: {'feel.jump': 1, 'count.f': -1, 'world.time': 1}
     left(t, was, to, looks)          one wish and what it changed: {wrong: something else has changed than was named, words: [what of it was not done], says: how he puts it}
     talk(t)                          is it small talk and no wish at all?
   No rule of a wish stands in here: wish.js does it, and this looks at what came of it. A new thing or dial needs a line in TOPICS, and its place in the game. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var rooms = node ? require('./room.js') : Remi.room;

  // --- what is no part of a wish ---------------------------------------------------------------------------------------------------------------
  var NAMING = /\b(call(ed)?|name|rename|title|noem|nenne?|appelle|llamalo)\b/i, DO = '(?:please|can|could|will|would|make|let|give|add|put|turn|change|set|remove|delete|jump|run|more|less|fewer|no|play)';
  var HELLO = /^(?:(?:hi+|hey+|hello+|hallo|hola|bonjour|salut|yo|ok|okay|nice|cool|great|wow|yes|yeah|thanks|thank you|thx|please|good (?:morning|evening|afternoon))(?:,? (?:there|remi|again))?[\s,.!:-]+)+(?=[^\s,.!:-])/i, REMI = new RegExp('^(?:please )?remi,? (?=' + DO + '\\b)', 'i'), ALONE = /^(?:there|remi|again|you|all|frog|everybody|everyone)?[\s!.,?]*$/i;
  var THANKS = /[\s,.!;:]+(?:and )?(?:many )?(?:thanks?(?: (?:you|u))?(?: (?:so|very) much| a (?:lot|million))?|thx|tysm|danke(?:schon| schon| sehr)?|gracias|muchas gracias|merci(?: beaucoup)?|dank je(?: wel)?|dank u(?: wel)?|dankjewel|bedankt)(?:,? remi)?[\s!.:)]*$/i, LAUGH = /[\s,.!;:]+(?:lol|haha\w*|hehe\w*|xd|:\)|:d|<3)[\s!.]*$/i, PLEASE = /[\s,.!;:]+(?:and )?(?:please|pls|plz|bitte|alsjeblieft|por favor|s'?il (?:te|vous) pla[i\u00ee]t)(?: and)?[\s!.]*$/i;
  var WHOM = /(?:,? |^)(?:for|in order to) (?:(?:(?:my|a|an|the|our|his|her|this|some|small|little|young|younger|big|old|older|tiny|\d+|one|two|three|four|five|six|seven|eight|nine|ten|year|years|yrs?)\b|-) ?)*(?:brothers?|sisters?|daughters?|sons?|kids?|kiddos?|child|children|girls?|boys?|toddlers?|babies|baby|friends?|mum|mom|dad|mama|papa|gran(?:ny|ny|dma|dpa|d)?|nephews?|nieces?|beginners?|year ?-?olds?|me|us)\b(?: please)?(?=[\s,.!:]*$|[,:]| and )[:,]?|\b(?:he|she) is (?:only |just )?(?:\d+|three|four|five|six|seven|eight|nine|ten)(?: years? old)?(?:,| and| so)? (?=\S)/gi;
  var MINE = /,? (?:f(?:u|ue|\u00fc)r mich|pour moi|para m(?:i|\u00ed)|voor m(?:ij|e))(?=[\s.!]*$)/i, KIND = /[\s,.!]+(?:bitte|alsjeblieft|alstublieft|por favor|s'?il (?:te|vous) pla[i\u00ee]t)[\s.!]*$/i;
  /* What is typed in a hurry, and would be done the other way round: "to many foes" are too many, a "no" before a sentence only answers, "raise foes by 2" are two more. */
  var WORDY = 'loud|quiet|silent|strong|weak|hard|difficult|easy|fast|quick|slow|high|low|dark|bright|big|small|floaty|snappy|heavy|soft|scary|sad', SET = /\b(?:set|change|turn|switch|go|goes|back|from|get|want|like|need|next|close|closer|up|down|put|make|bring|raise|lower|increase|reduce)\b/i;
  var NO = /^(?:no+|nope|nah|nee|nein|non)(?:\s*[,;.!:-]+\s*|\s+)(?=(?:(?:i|we|he|she|it|its|you|they|make|let|give|add|put|turn|change|set|wait|please|sorry|the|that|this|my|ich|wir|mach|ik|wij|maak|je|fais|yo|quiero|haz)\b))|^(?:no+|nope|nah|nee|nein|non)\s*[,;.!:]\s*(?=\S)/i, SAID = /^(?:(?:wait|sorry|please|i (?:said|mean|meant)|i told you)\b[\s,.!:]*)+(?=\S)/i;
  var THERE = /^(?:es (?:gibt|sind)|hay|er zijn|il y a) (?=(?:zu viele?|demasiad[oa]s|te (?:veel|weinig)|zu wenige?|muy poc[oa]s|trop|too)\b)/i;
  var BIGONE = /\b(?:(?:i|we) (?:can'?t|cannot|can not|can never|never|could not|couldn'?t) (?:ever )?(?:beat|kill|defeat|win against|get past|get by) (?:the |this |that |your |my )*)(boss|big one|foes?|enem(?:y|ies)|monsters?|kettles?)\b.*$/i;
  function typed(t) {
    t = t.replace(/\b(?:he |i |we |she |it )?(?:can'?t|cannot|can not|does ?n'?t) jump (?:high|far) enough\b/gi, 'jump higher').replace(/\bfloat(?:s|ing)? like (?:a )?(?:leaf|feather)\b/gi, 'floaty jumps').replace(BIGONE, function (all, who) { return /boss|big/i.test(who) ? 'the boss is too hard' : 'too many foes'; }).replace(/\bthe big one\b/gi, 'the boss').replace(/\b(?:give )?(?:the |a )?boss (?:with |has )?(more|less) (?:health|life|lives|hearts)\b/gi, function (all, way) { return (/more/i.test(way) ? 'stronger' : 'weaker') + ' boss'; });
    t = t.replace(/\bflying (?:things?|foes?|ones?|monsters?|enem(?:y|ies))\b/gi, 'flyers').replace(THERE, '').replace(/^no the (?=\w+$)/i, 'no '); var out = t.replace(NO, ''); if (out !== t) { if (/^(?:no more|no)\b/i.test(t) && talk(out)) return t; out = out.replace(SAID, ''); }
    out = out.replace(new RegExp('\\b(is|are|it\'?s) so (?=(?:' + WORDY + ')\\b(?! that\\b))', 'gi'), '$1 too ').replace(/\b(?:is|are) \w+,? but (?:it |he |she |they )?should be\b/gi, 'should be');
    out = out.replace(/\bto (?=(?:many|much|few)\b)/gi, 'too '); if (!SET.test(out)) out = out.replace(new RegExp('\\bto (?=(?:' + WORDY + ')\\b)', 'gi'), 'too '); else out = out.replace(new RegExp('(\\b(?:is|its|it\'s|are|was|feels?|looks?|way|much|bit)) to (?=(?:' + WORDY + ')\\b)', 'gi'), '$1 too ');
    return out.replace(/\b(raise|increase|lower|reduce|decrease) (?:the |my |all )*(\w+) by (\d+)(?= *$|[,.]| and )/gi, function (all, verb, what, n) { return new RegExp('^' + THING + '$', 'i').test(what) ? n + (/^(?:r|i)/i.test(verb) && !/^red/i.test(verb) ? ' more ' : ' fewer ') + what : all; })
      .replace(/([a-z]{3,})-(?=\d+(?:$|[\s,.%]))/gi, '$1 -').replace(/\bx (?=\d+(?:$|[\s,.]))/gi, 'x').replace(/(\b\d+ [a-z]+),? (?:and )?not \d+$/i, '$1');
  }
  /** Whoever hates a thing, or is sick of it, wants no more of it. */
  var FEDUP = /\b(?:get rid of|got rid of|hates?|hated|sick|dizzy|bad|annoying|annoys|hurts?|headaches?|awful|terrible|horrible|nothing (?:should|shall|must|can)|nobody (?:should|shall|must|can))\b|^enough (?!foes|enem|coins|money)/i;

  /** A name stays as it was written; only small letters behind it are thanks: "call it Zoe please", but "call it Merci". */
  function clear(line) {
    var m = NAMING.exec(line), out = line.trim(), was, cut;
    if (!m) { cut = out.replace(HELLO, ''); if (!ALONE.test(cut)) out = cut; out = out.replace(REMI, ''); }
    was = out;
    while ((cut = out.replace(THANKS, '').replace(LAUGH, '')) !== out && /[a-z0-9]/i.test(cut)) out = cut.replace(PLEASE, '');      // "please and thank you"
    if (m) return NAMING.test(out) && /\s\S/.test(out.slice(NAMING.exec(out).index).replace(/^\S+(?: (?:it|him|her|this|(?:the|my|this) game|het|es|le jeu|das spiel|het spel))?(?= |$)/i, '')) && !/^[A-Z]/.test(was.slice(out.length).trim()) ? out.replace(/(\S) (?:please|pls|plz)$/, '$1') : was;
    if (!talk(out)) out = typed(out);
    cut = out.replace(MINE, '').replace(KIND, '').replace(/\b(should|must)n['\u2019]?t\b/gi, '$1 not').replace(WHOM, ' ').replace(/\s+/g, ' ').trim();
    return /[a-z0-9]/i.test(cut) ? cut : out;
  }
  var TALK = /^(?:(?:h+i+|hey+|hello+|yo|there|good (?:morning|evening|afternoon|night|job|work)|thanks|thank(?: you)?(?! you)|thx|ty|tysm|bye+|goodbye|ok+|okay|k|cool|nice|wow|lol|ha(?:ha)+|yes+|yeah|yep|yup|no+|nope|sure|fine|great|super|awesome|amazing|perfect|wonderful|sorry|remi|you|u|so much|a lot|well done|hmm+|hm|you are (?:great|cool|nice|funny|the best)|(?:i|we) (?:love|like) (?:it|this|you)|(?:it|that|this)(?: is|'?s) (?:great|cool|nice|fun|perfect|awesome|good)|shut up|hallo|hola|bonjour|salut|danke|sch(?:o|\u00f6)n|merci|beaucoup|very|much|gracias|muchas gracias|bedankt|dank je(?: wel)?|dankjewel|tot ziens|tschuss|adios|au revoir|please|help|help me|reset|start over|start again)(?:[\s!.,?:;)]+|$))+$/i;      // between two of them there has to be something: else "hahahaha" is cut in every way there is, and the page stands still
  function talk(t) { return TALK.test(t.trim()) || !/[a-z0-9]/i.test(t); }

  // --- two wishes side by side -----------------------------------------------------------------------------------------------------------------
  var THING = '(?:foes?|enem(?:y|ies)|monsters?|bad guys|baddies|kettles?|coins?|spikes?|traps?|thorns?|box(?:es)?|crates?|holes?|gaps?|pits?|flyers?|stoves?|boss)', DIAL = '(?:' + THING + '|jump(?:s|ing)?|hops?|speed|running|gravity|shak(?:e|ing)|recoil|blows?|hits?|punches|music|tune|song|sounds?|volume|shots?|bullets?|sparks?|shooting|rate|gun|power|kick)', WHO = '(?:' + DIAL.slice(3, -1) + '|hero|frog|remi|knight|witch|steps|footsteps)';
  var VERB = '(?:' + DIAL + '|runs?|shoots?)', HOW = '(?:more|less|fewer|no|only|without|higher|lower|faster|slower|louder|quieter|harder|softer|stronger|weaker|heavier|lighter|bigger|smaller|shorter|longer)', N = '(?:\\d+|zero|one|two|three|four|five|six|seven|eight|nine|ten|twelve|twenty|thirty|fifty|hundred)';
  var INK = '(?:(?:dark|light) )?(?:blue|green|red|purple|violet|lilac|pink|rose|orange|gold|golden|yellow|sand|beige|brown|white|silver|gr[ae]y|black|turquoise|teal|cyan)', WORN = '(?:frog|hero|remi|knight|witch|wanderer|nettle|skin|coat|jacket|armou?r|hood|cape|suit|apron|pencil|scarf|feather|plume|world|sky|place)', AS = '(?: to| at| on| =|=|:)? ?';
  var re = function (s) { return new RegExp(s, 'gi'); };
  var SIDE = ['\\b(' + HOW + ' (?:(?:the|his|my|all|of|any) )*' + WHO + ')\\s+(?=' + HOW + ' (?:(?:of|the|his|my|many|more) )*' + WHO + '\\b)', '\\b((?:hero|frog|remi|knight|witch|music) ' + HOW + ')\\s+(?=' + WHO + ' ' + HOW + '\\b)',      // "less foes more coins"
    '\\b((?:add|remove|delete|kill)(?: (?:all|the|my|\\d+|an?|some))* ' + THING + ')\\s+(?=(?:add|remove|delete|kill|make) )',                                    // "remove the spikes add coins"
    '\\b(' + DIAL + ' (?:up|down))\\s+(?=(?:the )?' + DIAL + ' (?:up|down)\\b)',      // "music up sounds down"
    '\\b(' + DIAL + ' (?:on|off))\\s+(?=(?:the )?' + DIAL + ' (?:on|off)\\b)', '\\b(turn (?:on|off) (?:the )?' + DIAL + ')\\s+(?=turn (?:on|off)\\b)',      // "sounds off music on"
    '\\b(' + HOW + ' (?:run|jump|hit|shoot))\\s+(?=' + HOW + ' (?:run|jump|hit|shoot)\\b)',      // "more jump less speed"
    '\\b(' + VERB + ' ' + HOW + ')\\s+(?=(?:(?:the|his|my) )?' + VERB + ' ' + HOW + '\\b)',                                                                // "jump higher run faster"
    '\\b(' + WORN + ' ' + INK + ')\\s+(?=' + WORN + ' ' + INK + '\\b)', '\\b(' + INK + ' ' + WORN + ')\\s+(?=(?:(?:the|a|an) )?' + INK + ' ' + WORN + '\\b)'].map(re),                                                      // "red frog blue apron"
    FIRST = re('\\b(' + N + ' ' + DIAL + ')\\s+(?=' + N + ' ' + DIAL + '\\b)'), LAST = re('\\b(' + DIAL + AS + '[+-]?\\d+%?(?: (?:blocks?|percent))?)\\s+(?=(?:(?:the|his) )?' + DIAL + AS + '[+-]?\\d)');
  var START = new RegExp('^\\W*(?:(?:set|make|the|his|put) )*' + DIAL + AS + '[+-]?\\d', 'i'), REST = /\b(?:everything|all|anything) else\b|\bthe rest\b/i;      // "jump 80 speed 20" begins with the dial, "3 foes 3 coins" with the number
  // "No foes and spikes": the "no" is meant for both. "No foes and more spikes" says it anew.
  var ALSO = re('\\b((?:no|without|more|less|fewer|too many|too few|not enough|' + N + ' (?:more|less|fewer)|remove|delete|erase|kill|destroy|get rid of|double|half)(?: (?:all|of|any|the|my|his|those|these|extra))* )(' + DIAL + ')((?:,? (?:and|or|nor) |, ?(?=(?:(?:the|my|all) )?' + THING + ',? (?:and|or|nor) ))(?:(?:all|any|the|my|his|also) )*)(' + THING + '|music|sounds?|speed|shaking|recoil)\\b(?! (?:' + HOW + '|are|is|should|shall|to|that|from|at|in|on|near|by)\\b)');
  // "Foes and coins less" and "slower hero and foes": one word for both, behind them or before them.
  var LAST_OF = re('\\b((?:the |all )?' + DIAL + ') and ((?:the |all )?' + DIAL + ') (less|fewer|more|faster|slower|higher|lower|harder|weaker|stronger|louder|quieter|away|gone)$'), FIRST_OF = re('\\b(faster|slower|stronger|weaker|harder|bigger|smaller) ((?:the )?(?:hero|frog|remi|knight|witch)) and (?:the |all )?(foes|enemies|monsters|boss|flyers|stoves|bad guys|coins)\\b(?! (?:' + HOW + '|that|which|at|in|on|near|by)\\b)');
  var AWAY = re('\\b((?:remove|delete|erase|kill|take away|get rid of) )((?:' + N + '|an?) ' + THING + ') and (?=(?:' + N + '|an?) ' + THING + '\\b)');      // "remove 3 coins and a foe"
  // "He should hit harder and the foes less": what they shall do less was said before.
  var TOO = /\b(hit|jump|run|shoot|walk|move)(s?)\b((?: \w+){0,3} (?:and|but) (?:the |my |all )*(?:foes|enemies|monsters|kettles|flyers|bad guys)) (less|more)$/i;
  // "Darker but not night" is evening, for between day and night there is nothing else.
  var DUSK = /\bdark(?:er)?\b((?: \w+){0,3}?)?,? (?:(?:but|and|just|only) )?(?:not|no|without(?: being)?) (?:(?:all|quite|completely|really|yet|full|at|the|a|so|as|dark|like) )*night(?: time)?\b/i, DAWN = /\bbright(?:er)?\b((?: \w+){0,3}?)?,? (?:(?:but|and|just|only) )?not (?:(?:all|quite|completely|really|yet|full|at|like) )*(?:noon|midday)\b/i;
  function apart(line) {
    var out = line.replace(/(^|[a-z] )(plus|minus) (?=\d+(?:$|,| and |%))|^()(plus|minus) (?=\d)/i, function (all, a, b, c, d) { return (a || '') + ((b || d).toLowerCase() === 'plus' ? '+' : '-'); }).replace(/([a-z])\s?\*\s?(?=\d)/gi, '$1 x').replace(/([a-z])\s*([=:])\s*(?=[+-]?\d)/gi, '$1 $2 ').replace(DUSK, 'evening$1').replace(DAWN, 'morning$1').replace(TOO, '$1$2$3 $1 $4').replace(LAST_OF, '$1 $3, $2 $3').replace(FIRST_OF, '$1 $2, $1 $3').replace(AWAY, '$1$2, $1').replace(/^((?:the )?music),? (?:without|no|but no)(?: the| any)? (?:sounds?|noises?)$/i, '$1 only'), was;
    if (REST.test(out) && /\bmusic\b|\bsounds?\b/i.test(out)) out = out.replace(REST, /\bmusic\b/i.test(out) ? 'sounds' : 'music');
    if (/\d|\b(?:zero|one|two|three|four|five|six|seven|eight|nine|ten|twelve|twenty|thirty|fifty)\b/i.test(out)) { was = out; if (!START.test(out)) out = out.replace(FIRST, '$1, '); if (out === was) out = out.replace(LAST, '$1, '); }
    SIDE.forEach(function (s) { out = out.replace(s, '$1, '); });
    for (var i = 0; i < 6 && (was = out) !== (out = out.replace(ALSO, '$1$2, $1$4')); i++);
    return out;
  }

  // --- what changed ----------------------------------------------------------------------------------------------------------------------------
  function changed(was, to) {
    var out = {}, same = function (a, b) { return JSON.stringify(a) === JSON.stringify(b); }, is = function (v) { return v && typeof v === 'object' && !Array.isArray(v); };
    var put = function (path, a, b) { if (!same(a, b)) out[path] = typeof a === 'number' && typeof b === 'number' && b < a ? -1 : 1; };
    Object.keys(Object.assign({}, was, to)).forEach(function (g) {
      if (g === 'remi' || g === 'way') return;
      if (g === 'room') { if (same(was.room, to.room)) return; 'foyrB^'.split('').forEach(function (s) { put('count.' + s, rooms.count(was.room, s), rooms.count(to.room, s)); }); if (!Object.keys(out).some(function (k) { return /^count/.test(k); })) out.room = 1; return; }
      if (is(was[g]) || is(to[g])) Object.keys(Object.assign({}, was[g], to[g])).forEach(function (k) { put(g + '.' + k, (was[g] || {})[k], (to[g] || {})[k]); }); else put(g, was[g], to[g]);
    });
    return out;
  }

  // --- what was named --------------------------------------------------------------------------------------------------------------------------
  // The words for it, and where in the game it is found again. A dial that says it in another way counts too: "he falls faster" is the air.
  var FOE = 'foes?|enem(?:y|ies)|monsters?|badd(?:y|ies)|bad guys?|kettles?', TOPICS = [
    [/\b(?:jump\w*|hops?|hopping|leaps?)\b/, /^feel\.(jump|air)$|^skills\./], [/\b(?:speed|faster|fast|fastest|slow|slower|slowest|slowly|quick|quicker|quickly|runs?|running)\b/, /^feel\.(speed|air)$|^gun\.(rate|sparks)$|^sound\.tune$|^kind$|^(foes|skills)\./],
    [/\b(?:hits?|hitting|blows?|punch\w*|strikes?|sword|blade)\b/, /^feel\.blow$|^gun\.|^foes\./], [/\b(?:shak\w*|earthquake|trembl\w*)\b/, /^feel\.shake$/], [/\b(?:gravity|float\w*|falls?|falling|snapp\w*)\b/, /^feel\.air$/],
    [/\b(?:music|tune|song|melody)\b/, /^sound\.(tune|music)$/], [/\b(?:sounds?|noises?|sfx)\b/, /^sound\./], [/\b(?:volume|loud|louder|quiet|quieter)\b/, /^sound\./],
    [new RegExp('\\b(?:' + FOE + ')\\b'), /^count\.[fyr]$|^road\.foes$|^gun\.sparks$|^foes\.|^goal\./], [/\b(?:coins?|money|treasures?)\b/, /^count\.o$|^road\.coins$|^goal\./], [/\b(?:spikes?|traps?|thorns?)\b/, /^count\.\^$|^road\.spikes$/],
    [/\b(?:box(?:es)?|crates?)\b/, /^road\.boxes$|^room$/], [/\b(?:holes?|gaps?|pits?)\b/, /^road\.holes$|^room$/], [/\b(?:boss|big one|boiler)\b/, /^count\.B$|^gun\.(boss|sparks)$/], [/\b(?:flyers?|fliers?|bats?)\b/, /^count\.y$/], [/\b(?:stoves?|chargers?)\b/, /^count\.r$/],
    [/\bsparks?\b/, /^gun\.sparks$/], [/\b(?:recoil|kick ?back)\b/, /^gun\.kick$/], [/\b(?:gun|shots?|bullets?|shoot\w*|fire rate|rapid fire)\b/, /^gun\.|^kind$/], [/\bskin\b/, /^hero\.(main|look)$/], [/\b(?:apron|pencil|scarf|feather|plume|ribbon)\b/, /^hero\.second$/]
  ];
  // Behind these a foe is only somebody to whom something is done, or who is compared: "hit the foes harder", "faster than the foes".
  var OBJECT = new RegExp('\\b(?:hit|hits|hitting|kill|kills|killing|strikes?|beats?|fights?|punch|punches|attacks?|cuts?|smash|knocks?|push|dodge|avoid|than|over|past|against|shoots?)(?: (?:at|all|the|my|those|these|every|down))* (?:' + FOE + '|coins?|spikes?|traps?|box(?:es)?|holes?|gaps?|boss|flyers?|stoves?|sparks?)\\b', 'g');
  // Where a thing shall be: no rule here can choose a place. The big one always sleeps at the end, and a hole is always in the ground.
  var STUFF = /\b(?:foes?|enem(?:y|ies)|monsters?|kettles?|coins?|spikes?|traps?|thorns?|box(?:es)?|crates?|holes?|gaps?|flyers?|stoves?|boss)\b/, PLACE = /\b(?:at|by|near|nearby|before|behind|beside|under|below|above|between|around|next to|close to|in front of|on top of|inside|on|in|to|from|over|along|across|past|after|until)(?: (?:the|it|a|an|my|his|this|that|each|every|very|far|of|first|last|second|other|top|bottom|high|left|right|upper|lower))* (?:light|start|goal|beginning|end|ending|top|bottom|middle|center|centre|left|right|sides?|walls?|towers?|stairs|steps|roofs?|ceiling|floor|ground|air|corners?|bridges?|planks?|platforms?|blocks?|doors?|path|sky|water|spikes?|holes?|gaps?|foes?|enemies|boss|coins?|half|metres?|meters?)\b|\b(?:somewhere|upstairs|high up|up high|up there|down there|over there|nearby)\b/;
  var ENDS = /\bboss\b.*\b(?:at the (?:very )?end|(?:before|at|near) the light)\b/, DEEP = /\b(?:holes?|gaps?) (?:in|on) the (?:ground|floor|road|way)\b/, WHICH = new RegExp('\\b(?:' + FOE + '|coins?|spikes?|box(?:es)?|holes?|boss|flyers?|stoves?|hero|frog|knight|witch|him|her|somebody|someone|one)s? (?:that|which|who)\\b');
  var STRONG = /\b(?:night|midnight|evening|sunset|dusk|noon|midday|morning|dawn|sunrise)\b/g, TURNED = /\b(?:from|instead|not|no|to|into|than|until|like|for)\b/, NUMBER = /(?:^|[^a-z0-9.])(\d+(?:\.\d+)?)(?!\d|[a-z]*d\b)/g;
  var SPREAD = /\bevery \d+\b|\b(?:foes?|coins?|spikes?|holes?|boxes) every\b/, AGAIN = /\b(?:[2-5] (?:jumps|dashes)|(?:two|three|double|triple|second|another) (?:jumps?|dash(?:es)?))\b(?! (?:high|low|times|the))|\b(?:hard|harder|easy|easier) jumps?\b|\b(?:jump|dash)(?:es|s)? (?:twice|two times|\d times)$/;      // "a foe every 10 blocks" is not ten of them, and two jumps are no height of 2
  var ALL_BUT = /^(?:only|just|few) (?:the )?(?:foes|enemies|monsters|coins|spikes|traps|boxes|holes|gaps|flyers|stoves)$/;      // what shall go then, nobody has said, nor whether few is a wish or a complaint
  var LOOKED = [[/\b(?:frog|froggy)\b/, 'remi'], [/\b(?:wanderer|swordsman)\b/, 'wanderer'], [/\bknight\b/, 'tin'], [/\b(?:witch|wizard)\b/, 'nettle'], [/\b(?:armou?r|feather|plume)\b/, 'tin']];

  // Which way it shall go: "too loud", "not so many", "less", "-3" and "off" down, "too quiet", "not enough", "more" and "+3" up. Whatever goes the other way then, the wish was read the wrong way round, in whichever rule that was.
  // Not looked at: the air (floaty is less of it), a wish with both in it, one that compares, and a "more" that somebody does not want.
  var MUCH = 'loud|fast|quick|high|hard|difficult|strong|heavy|many|much|big|often|powerful|tough', FEW = 'quiet|silent|slow|low|weak|few|little|easy|simple|light|soft|small|short', WAYS = [
    [re('\\b(?:too|less|not (?:so|that|as|too|very)|not) (?:' + MUCH + ')\\b(?! enough)|\\bmore (?:' + FEW + ')\\b|\\b(?:fewer|no more)\\b|\\bless\\b(?! (?:' + MUCH + '|' + FEW + ')\\b)|\\b(?:no|without) (?:\\w+ )?' + THING + '\\b|\\bnot (?:a lot|lots) of\\b|(?:^|\\s)- ?\\d|\\boff\\b'), -1],
    [re('\\b(?:too|less|not (?:so|that|as|too|very)|not) (?:' + FEW + ')\\b(?! enough)|\\bnot (?:' + MUCH + ') enough\\b|\\bnot enough\\b|\\bmore\\b(?! (?:' + FEW + ')\\b)|(?:^|\\s)\\+ ?\\d'), 1]];
  function against(t, did) {
    if (FEDUP.test(t) && !/\b(?:more|less|fewer)\b/.test(t)) return Object.keys(did).some(function (k) { return /^world\./.test(k) || /^(?:count|road|gun|foes)\.|^sound\.(?:music|loud)$|^feel\./.test(k) && did[k] > 0; });
    if (/\btoo much (?:night|day|dark|light|mist|fog)\w*\b/.test(t)) return true;
    if (/\bthan\b|\b(?:half|twice|double|only|but|instead)\b/.test(t)) return false;
    var way = WAYS.filter(function (w) { w[0].lastIndex = 0; return w[0].test(/\b(?:no|not any) more\b/.test(t) ? t.replace(/\b(?:no|not any) more\b/g, 'fewer') : t); }); if (way.length !== 1 || way[0][1] > 0 && /\b(?:not?|don'?t|never|stop|without)\b(?! enough)/.test(t.replace(/\bnot (?:\w+ )?(?:enough|slow|quiet|low|weak|few|little|easy|small)\b/g, ''))) return false;
    return Object.keys(did).some(function (k) { return /^(?:count|road|sound|gun|foes)\.|^feel\.(?!air)/.test(k) && k !== 'sound.tune' && did[k] === -way[0][1]; });
  }

  /* What somebody wants to stay as it is: "but keep the foes", "without jumping higher", "the jump is good but ...". That part is no wish: it is taken out, the rest is done, and only when the rest would change it all the same
     he asks. "No more foes" and "without shaking" are wishes and stay in, and so does a thing that is named once more behind it: "keep the music but quieter", "keep the coins and add 5". */
  var DET = '(?:(?:the|my|his|all|those|these|old|same|any|our|your) )*', KEEPS = re('(?:^|, ?|,? ?\\b(?:but|and) )(?:please )?(?:keep|leave) ' + DET + '((?!\\w+ing\\b)\\w+)(?: and ' + DET + '(\\w+))?(?: (?:as (?:it is|they are|is|before)|like (?:this|that|it is|before)|alone|the same|where they are|please|there|too))*(?= *(?:$|[.,!]| (?:and|but)\\b)),? ?(?:(?:and|but) )?'),
    GOOD = re('(?:^|, ?|,? ?\\b(?:but|and) )' + DET + '(\\w+) (?:is|are) (?:very |really |so |just |all )?(?:good|fine|great|perfect|nice|cool|right|ok|okay|all right|lovely)(?: now| already| like this| as it is)?(?= *(?:$|[.,!]| (?:and|but)\\b)),? ?(?:(?:and|but) )?'),
    NOTSO = re(',? ?(?:\\b(?:but|and) )?\\bwithout (?:(?:him|it|the|any) )*(jumping|running|hitting|falling|shooting|punching) (?:higher|lower|faster|slower|harder|softer|weaker|more|less)\\b'), NOMORE = re(',? ?\\b(?:without (?:any )?(?:more|extra|additional)|(?:but|and),? (?:no|not any) more) (\\w+)'), NEITHER = re(' (?:but|and) not (?:any )?(?:higher|lower|faster|slower|louder|quieter|harder|easier|darker|brighter)$');
  var COMPARED = new RegExp('^(?:(?:but|and|a bit|a little|much|make (?:it|them)) )*' + HOW + '\\b(?! ' + '(?:(?:of|the|my) )*(?:' + DIAL.slice(3, -1) + '))', 'i'), HARDLY = /\b(?:hard|harder|easy|easier|difficult|tougher|challenging)\b/i;
  /** -> {rest: the wish without what shall stay, kept: [words]}; rest is '' when there is nothing of that kind in it. */
  function spares(line) {
    var t = line, kept = [], take = function (p, when) {
      t = t.replace(p, function (all, a, b) {
        var at = arguments[arguments.length - 2], after = t.slice(at + all.length), other = t.slice(0, at) + ' ' + after, two = [a, typeof b === 'string' ? b : ''].filter(Boolean);
        if (/^(?:flyers?|stoves?|boss)$/i.test(a) && new RegExp('\\b(?:' + FOE + ')\\b', 'i').test(other)) return all;      // "no foes but keep the flyers": they are foes themselves, wish.js knows that
        if (COMPARED.test(after) || two.some(function (w) { return about(w, other); }) || when && !when(other)) return all;
        kept = kept.concat(two); return at && after.trim() ? ', ' : '';
      });
    };
    take(KEEPS); take(GOOD); take(NOTSO); take(NOMORE, function (other) { return HARDLY.test(other); });
    t.replace(NEITHER, function (all) { if (t.slice(0, -all.length).trim()) t = t.slice(0, -all.length); return ''; });
    t = t.replace(/^[\s,]+|[\s,]+$/g, '').replace(/^(?:and|but) /i, '');
    return t === line.replace(/^[\s,]+|[\s,]+$/g, '') || !t ? { rest: '', kept: [] } : { rest: t, kept: kept };
  }
  function topics(word) { return TOPICS.filter(function (w) { return w[0].test(word.toLowerCase()); }); }
  /** Is this thing named in there too? */
  function about(word, line) { var l = topics(word); return l.length ? l.some(function (w) { return w[0].test(line.toLowerCase()); }) : new RegExp('\\b' + word + '\\b', 'i').test(line); }
  /* "Everything but the coins" says what is NOT meant, "less green" and "too green" name the colour that shall go, "hit them twice to kill them" counts blows. No rule here can do any of these. */
  var EVERY = /\b(?:everything|everyone|everybody|all|anything|nothing) (?:but|except|besides)\b|\bexcept\b|\bapart from\b/, UNINK = re('\\b(?:less|too|not (?:so|as|that|too)|isn\'?t) ' + INK + '\\b'),
    BLOWS = new RegExp('\\b(?:hits?|shoots?|cuts?|strikes?|punch|kill|jump on) (?:(?:the|all|a|an|each|every|them|him) )*(?:(?:' + FOE + ') )?(?:once|twice|(?:\\d+|two|three|four|five) times)\\b'), HARDSHOT = /\bshoots?\b.*\b(?:harder|stronger)\b/;
  function stays(t, was, to, kept) {
    var keys = Object.keys(changed(was, to));
    t = t.toLowerCase().replace(/\bat all\b/g, '');
    if (!keys.length || keys.indexOf('name') >= 0) return false;
    if (EVERY.test(t) || t.replace(UNINK, ' ') !== t && !new RegExp(INK).test(t.replace(UNINK, ' ')) && keys.some(function (k) { return /^hero\.(?:main|second)$|^world\.mood$/.test(k); })) return true;
    if (keys.some(function (k) { return /^count\.|^road\./.test(k); }) && (BLOWS.test(t) || HARDSHOT.test(t) && !STUFF.test(t.replace(HARDSHOT, function (all) { return all.replace(/\bfoes\b/, 'foes'); })))) return true;
    return (kept || []).some(function (word) { return topics(word).some(function (w) { return keys.some(function (k) { return w[1].test(k) && !/^world\./.test(k) && k !== 'feel.air' && k !== 'kind' && !(/^sounds?$/i.test(word) && /^sound\.(?:tune|music)$/.test(k)); }); }); });
  }

  /** How the words are read: {time(word), ink(word), air(word), inks: a colour as a pattern}, the lists of wish.js. n: the numbers that a rule has used. */
  function left(t, was, to, how, n) {
    var did = changed(was, to), keys = Object.keys(did), out = { wrong: false, words: [], says: '' }, on = function (p) { return keys.some(function (k) { return p.test(k); }); }, own, times, inks, numbers, spare, place;
    if (did.name) return out;
    t = t.toLowerCase(); own = t.replace(OBJECT, ' ').replace(/\brun ?and ?shoot\b/g, 'runandshoot');
    if (/\bsounds? (?:new|like)\b|\bsounds?\b/.test(t) && on(/^noises\./)) return out;                    // one sound: its moment is named by the same words as a dial
    if (keys.length && !/^(?:just |only )+|\bonly\b/.test(own)) out.wrong = TOPICS.some(function (w) { return w[0].test(own) && !on(w[1]); });
    if (/\bmore\b/.test(t) && /\b(?:less|fewer)\b/.test(t) && !/\bthan\b/.test(t) && on(/^(count|road)\./)) out.wrong = true;                 // "more foes less often"
    if (/\b(?:dark|darker|bright|brighter|light|lighter) (?:hero|frog|knight|witch|wanderer|remi)\b/.test(t) && keys.every(function (k) { return /^world\./.test(k); })) out.wrong = true;      // "a dark hero" is no night
    if (WHICH.test(t) || SPREAD.test(t) || AGAIN.test(t) && !on(/^skills\./) || ALL_BUT.test(t.replace(/^please | please$/g, '')) && on(/^(count|road)\./) || against(t, did)) out.wrong = true;                                                                    // "coins that run away"
    if (out.wrong) return out;
    if (on(/^count\./) && (spare = /\d+ ?(?:%|percent)/.exec(t))) { out.words.push('percent'); out.says = ' Exactly ' + spare[0] + ' I can not reckon.'; }      // a part of them he does not reckon
    if (on(/^count\.[foyr^]$/) && /\bthan\b/.test(t) && !/\b(?:more|less|fewer) than (?:\d|one|two|three|four|five|six|seven|eight|nine|ten)/.test(t)) out.words.push('than');
    if (on(/^(count|road)\./) && STUFF.test(t) && !ENDS.test(t) && !DEEP.test(t) && (place = PLACE.exec(t))) {
      if (keys.some(function (k) { return /^count\./.test(k) && did[k] < 0; }) && !/\b(?:less|fewer|few|many|no|not|without|only|just|remove|delete|erase|kill|destroy|clear|take|rid|out|away|off|gone|zero|0|half)\b/.test(t)) { out.wrong = true; return out; }      // "3 coins on the bridge" does not take seven away
      out.words.push(place[0]); if (on(/^count\./)) out.says = ' "' + place[0].replace(/ it /, ' the ') + '" I can not choose. In Room you put things where you like.'; }
    if (!TURNED.test(t)) {
      times = (t.match(STRONG) || []).filter(function (w) { return how.time(w) !== to.world.time; }); if (times.length) out.words.push(times[0]);
      inks = (t.replace(/\b(?:gold|golden) (?=coins?|money|pieces)/g, '').match(how.inks) || []).filter(function (w) { return how.ink(w) && how.ink(w) !== to.hero.main && how.ink(w) !== to.hero.second && how.air(w) !== to.world.mood; }); if (inks.length) out.words.push(inks[0]);
      LOOKED.forEach(function (l) { var w = l[0].exec(own); if (w && to.hero.look !== l[1]) out.words.push(w[0]); });
    }
    if (!keys.length) return out;
    if (new RegExp('(?:' + how.inks.source + ') lights?\\b(?! (?:' + how.inks.source + '))').test(t)) out.words.push('light');      // nobody can colour the light itself
    numbers = []; own = t.replace(/\bfrom \d+(?= to \d)/g, ''); while ((spare = NUMBER.exec(own))) numbers.push(spare[1]);
    if (numbers.length > (n ? 1 : 0)) { out.words.push(numbers[numbers.length - 1]); out.number = numbers[numbers.length - 1]; }
    return out;
  }

  /** The place that was named, or ''. */
  function where(t) { var p = STUFF.test(t) && !ENDS.test(t) && !DEEP.test(t) && PLACE.exec(t); return p ? p[0] : ''; }
  Remi.named = { fedup: FEDUP, where: where, clear: clear, apart: apart, changed: changed, left: left, stays: stays, spares: spares, talk: talk };
  if (node) module.exports = Remi.named;
})(typeof globalThis !== 'undefined' ? globalThis : this);
