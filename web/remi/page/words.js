/* Remi's ears. What wish.js does not understand comes here before he says no.
     answer(text, how)   a question gets an answer: {says, offers, act, tool, pose}, or null when it is none that he knows
     hear(text)          the same wish in words he knows: typing mistakes mended, Dutch, German, Spanish and French put into English; or null
     near(text)          the nearest thing he can do: {says, offers}, or null
     surprise(now, dice) one look that fits together: {changes, says}
   An offer is a button: {label, say: a wish} or {label, act: 'open', tool}. Nothing here changes the game, and nothing goes anywhere. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var choices = node ? require('./choices.js') : Remi.choices, all = choices.all;
  var set = function (s) { var o = {}; s.trim().split(/\s+/).forEach(function (w) { o[w] = true; }); return o; }, has = function (o, k) { return Object.prototype.hasOwnProperty.call(o, k); };
  var low = function (v) { return choices.plain(v).toLowerCase().replace(/\s+/g, ' ').trim(); };
  var say = function (label, wish) { return { label: label, say: wish || label }; }, go = function (label, tool) { return { label: label, act: 'open', tool: tool }; };
  var SHOW = { label: 'Show me', act: 'way' }, PLAY = { label: 'Play', act: 'play' }, DICE = { label: 'Surprise me', act: 'surprise' }, SEND = { label: 'Send to a friend', act: 'send' }, PROJECT = { label: 'As a Godot project', act: 'project' };

  // --- questions -----------------------------------------------------------------------------------------------------------------------------
  var ASKS = /^((so|but|ok|okay|hey|and|um|please|tell me|remi)[, ]+)*(how|what|where|which|why|who|whats|what's|hows|how's|wheres|where's)\b/, MAKE = /\b(make|let|change|get|turn|set|give|put|add|draw|edit|delete|remove|erase|colou?r|paint)\b/;
  var LOTS = { says: 'Lots! Tell me in your own words. For example one of these.', offers: [say('Make it night'), say('More coins'), DICE], pose: 'wave' }, FOE = /\b(foes?|enem(y|ies)|monsters?|bad guys?)\b/;
  var DRAWN = { says: 'That you draw yourself: take a sign and put it where you like.', offers: [go('Draw the room', 'room')] };
  var HELP = [say('One foe less'), say('Higher jumps', 'jump higher'), SHOW], SOFT = [say('A weaker boss'), say('Slower sparks'), SHOW], MILD = [say('Weaker foes'), say('They hit softer'), say('One more seat'), SHOW];
  var TOOL = [[/\b(moves?|animat\w*|poses?|dance)\b/, 'moves'], [/\b(music|sounds?|tunes?|songs?|noise)\b/, 'sound'], [/\b(names?|title|called)\b/, 'name'], [/\b(blocks?|walls?|ground|floor|rooms?|levels?|maps?|light|spikes?|coins?|foes?|enem(y|ies)|draw|erase)\b/, 'room'],
    [/\b(hero|character|player|skin|clothes|colou?rs?)\b/, 'hero'], [/\b(time|weather|sky|background|world|mood)\b/, 'world'], [/\b(speed|feel|jump\w*)\b/, 'feel'], [/\b(save|file|download|keep)\b/, 'keep'], [/\b(builders?|agents?)\b/, 'build']];

  function answer(text, how) {
    var t = low(text).replace(/[.!?\s]+$/, ''), touch = !!(how && how.touch), gun = !!(how && how.gun), halls = !!(how && how.halls), asks = ASKS.test(t) && !/\b(how|what) (about|if)\b/.test(t), is = function (r) { return r.test(t); };
    if (is(/\b(i|we) (just |always |only )*(died?|lost|lose)\b|\bkeeps? (on )?(dying|falling|losing)\b|\b(i|we) (can'?t|cannot|can not|don'?t) (win|do (it|this)|get (there|up|to|past|over)|reach|make it)\b|\b(im|i'm|i am) stuck\b|\b(is|it'?s) (so |too |very |really )?(hard|difficult) to\b/) && !is(FOE)) return { says: 'It happens to the best. Shall I help a little?', offers: gun ? SOFT : halls ? MILD : HELP, pose: 'think' };
    if (is(/\b(show|send|share|give)\b.*\bfriends?\b|\bfriends?\b.*\b(play|see|try)\b/) && !is(/\b(with|against|together|two)\b/) || is(/^(can|could|may) i (share|send)\b|^(how|where) .*\b(share|send)\b|^(please )?share\b|\bshare$|\bshare (it|this|that|my|the|our)\b/) || is(/\b(make|get|copy|send|give|want|need|have|share|wheres|is there|where is|where's)\b.*\b(a|the|my) link\b/) && !is(/\blike\b/))
      return { act: 'open', tool: 'keep', says: 'A link holds your whole game. Whoever opens it plays at once.', offers: [SEND], pose: 'cheer' };
    if (is(/\bitch( ?\.? ?io)\b|\b(a|the|as|my) zip\b|\b(on|to|onto) itch\b|\bnewgrounds\b|\bgame ?jolt\b|\bgame (site|page|portal)s?\b|\b(publish|upload|release)\b|\b(on|onto) the (web|internet|net)\b/)) return { act: 'open', tool: 'keep', says: '"A file to play anywhere" is a zip. Game sites like itch.io take it as it is, as HTML.', pose: 'cheer' };
    if (is(/\bgodot\b|\bsource ?(code|files?)\b|\bcode source\b|\b(the|its|my|open|game) source\b|\b(what|which|game) engine\b|\b(unity|unreal|game ?maker)\b|\b(the|my|its|whole|all|game|games) code\b|\b(get|see|edit|change|read|want|have|download) code\b|\b(whole|full|entire|complete) project\b|\b(code|program) (it|this|that|on|more|further|my ?self)\b/) && !is(/\b(ghost|cheat|qr|secret) code\b/))
      return { act: 'open', tool: 'keep', says: is(/\b(unity|unreal|game ?maker)\b/) ? 'For other engines I can make nothing. A whole Godot project I can, and Godot is free.' : 'You get the whole game as a Godot project: code, pictures and sounds, with all you chose. Godot is free.', offers: [PROJECT], pose: 'cheer' };
    if (is(/^(is|will|does|did) (it|this|that|my game|everything)\b.*\b(saved?|kept|safe|gone|lost)\b/) || asks && is(/\b(save|saved|safe)\b/)) return { says: 'I keep your games by myself, in this browser. A file from Keep is safe everywhere.', offers: [go('Open Keep', 'keep')] };
    if (is(/^(yes|yeah|yep|sure|no|nope|ok|okay|fine)( remi)?$/)) return { says: 'All right. Tap a button here, or tell me what to change.', offers: [PLAY, DICE] };
    if (is(/^(((this|that|it|the game|my game) is|its|it's|thats|that's) )?((so |very |really )?(cool|wow|nice|lol|haha|great|super|awesome|amazing|perfect|yay|good( job)?|well done|pretty)|i (really )?(love|like) (it|this|you)|(i|we) (won|did it|got it|made it))( remi)?$/)) return { says: 'That makes me happy! What shall we change next?', offers: [PLAY, DICE], pose: 'cheer' };
    if (is(/\b(need|want|give me|get|some) (some )?help\b|^(can|could|will) you help\b|\b(don'?t|do not) (understand|get (it|this))\b/)) return LOTS;
    if (is(/^(is|are|does|did|was|were|when (is|are|do|does|will|can))\b/) && !is(MAKE) && !is(/\b(possible|won|danc\w*|animat\w*|poses?)\b/)) { var n = near(t); return n && n.says ? n : UNKNOWN; }      // it only asks: nothing is changed
    if (!asks) return null;
    if (is(/\b(move|put|bring)\b.*\b(light|goal|exit|start|foes?|coins?|spikes?|walls?)\b/)) return DRAWN;
    if (is(/\b(undo|go back|take (it|that) back)\b/)) return { says: 'The arrow above the game takes the last change back. Or just say: undo.', offers: [{ label: 'Undo', act: 'undo' }] };
    if (is(/\b(how|where)\b.*\b(change|edit|pick|choose|find|draw|make|write) (a |the |my |his |own )*\w+( of (the |my |his )*\w+)?$/) && place(t)) return place(t);   // "how do I change the music": which one, nobody said
    if (is(/\bghost\b|\bbuilders?\b/) && is(/\b(what|who|whats)\b/)) return { says: 'Ghost Code is where bigger wishes are built, by four builders on ghostchat.tech. You see the price before anything is paid.', offers: [go('Look at them', 'build')] };
    if (is(/\bwhat('s| is)? ?(this|it|here|all this)( (game|page|place|thing|for|about|here))*$|\bwhats (this|it|here)\b|\bwhat (does|do) (this|it|you) do\b|\bwhat (can|could|should) i do here\b|\bhow (does|do) (this|it|that)( game| page)? work\b/)) return { says: 'My workshop. You change a thing, I build it in at once, and you play it.', offers: [PLAY, say('Make it night'), DICE], pose: 'wave' };
    if (is(/\bwhat (can|could|should) (i|you) (do|say|write|type|ask|change)\b/)) return LOTS;
    if (is(/\b(win|won|finish|beat|goal|the end|exit|supposed to|have to do|must i do|should i do|do i do|do i have to|the point|(where|wheres|where's|how|get|reach)\b.*\blight|where (do|should|shall) i go)\b/) && !is(FOE) && !is(/\b(change|move|put|colou?r|draw|edit)\b/)) return { says: gun ? 'Past the kettles, and wake the big one near the end. When it falls the light burns: touch it, then you have won.' : halls ? 'Reach the light. You see it early, but he needs what lies in the castle: wings to jump twice, claws to climb. The small map shows where you have been.' : 'Get to the light, then you have won. He can jump off walls too, to climb.', offers: [SHOW, PLAY] };
    if (halls && !is(MAKE)) {
      if (is(/\bwhat('s| is| are| do| does)?\b/)) { var what = WHAT.filter(function (w) { return w[0].test(t); })[0]; if (what) return { says: what[1], offers: [PLAY] }; }
      if (is(/\bdouble jump|\bwings?\b/)) return { says: touch ? 'Find the wings first. Then tap Jump, and once more in the air.' : 'Find the wings first. Then press Z or space, and once more in the air.', offers: [PLAY, say('Wings at the start')] };
      if (is(/\bclimb|\bclaws?\b|\bwalls?\b/)) return { says: touch ? 'Find the claws first. Then push against a wall, and tap Jump again and again.' : 'Find the claws first. Then push against a wall, and press Z or space again and again.', offers: [PLAY, say('Claws at the start')] };
      if (is(/\b(save|rest|heal\w*|health)\b/)) return { says: 'Go to a seat. It gives back all his health, and there he wakes when he falls.', offers: [PLAY, say('One more seat')] };
    }
    if (is(/\b(get|climb) (up|over|past|across)\b/) || !is(MAKE) && is(/\b(jump|climb)/)) return { says: touch ? 'Tap Jump, and hold it to jump higher. At a wall tap it again and he climbs.' : 'Z or the space bar, and hold it to jump higher. At a wall press it again and he climbs.', offers: [PLAY] };
    if (gun && !is(MAKE)) {
      if (is(/\b(big (one|shot)|charge|hold)\b/)) return { says: touch ? 'Hold Shoot until it glows, then let go.' : 'Hold X until it glows, then let go.', offers: [PLAY] };
      if (is(/\b(shoot\w*|aim\w*|point\w*|fire|gun|hit|attack|kill|fight|beat)\b/)) return { says: touch ? 'Tap Shoot. Your left thumb points, eight ways. Hold Shoot for a big one.' : 'X shoots. The arrows point, eight ways. Hold X for a big one.', offers: [PLAY] };
      if (is(/\b(duck|crouch|dodge|avoid|sparks?)\b/)) return { says: touch ? 'Pull your left thumb down and he ducks. Low sparks he can jump over.' : 'Down, and he ducks. Low sparks he can jump over.', offers: [PLAY] };
      if (is(/\b(play|control\w*|move|walk|run|start|begin|keys?|buttons?)\b/) && is(/\b(how|what|which|where)\b/)) return { says: touch ? 'Tap Play. Your left thumb walks and points, the right one has Shoot, Jump and Dash.' : 'Walk and point with the arrows, jump with Z or space, shoot with X, dash with C.', offers: [PLAY] };
    }
    if (!is(MAKE)) {
      if (is(/\bdash/)) return { says: touch ? 'Tap Dash. It also works in the air.' : 'Press C. It also works in the air.', offers: [PLAY] };
      if (is(/\b(hit|attack|fight|kill|strike|cut|beat|punch)/)) return { says: touch ? 'Tap Hit. Tap it three times for three blows.' : 'Press X. Press it three times for three blows.', offers: [PLAY] };
      if (is(/\b(restart|start (it )?(again|over|anew)|begin again|from the start|play again|try again)\b/)) return { says: touch ? 'Tap the round arrow beside the cross.' : 'While you play, click the round arrow beside the cross.', offers: [PLAY] };
      if (is(/\b(pause|quit|leave|stop playing)\b/)) return { says: touch ? 'Tap the cross in the corner.' : 'Press Escape, or the cross in the corner.' };
      if (is(/\b(play|control\w*|move|walk|run|start|begin|keys?|buttons?)\b/) && is(/\b(how|what|which|where)\b/)) return { says: touch ? 'Tap Play. Left thumb walks, right thumb has Jump, Hit and Dash.' : 'Walk with the arrows, jump with Z or space, hit with X, dash with C.', offers: [PLAY] };
    }
    return null;
  }
  /** Where in the workshop something is changed: "how do I change the music?" */
  function place(text) { var t = low(text), hit = ASKS.test(t) && TOOL.filter(function (r) { return r[0].test(t); })[0]; return hit ? { act: 'open', tool: hit[1], says: 'Here. Tap something, and you see it at once.' } : null; }
  /** Is it a question at all? Then it is never a wish for a builder. */
  function question(text) { var t = low(text); return ASKS.test(t) || /\?$/.test(t) && !/^(can|could|would|will) (you|he|she|it|we|there|the)\b/.test(t) || /^(is|are|does|do|did|when|am i|may i|can i)\b/.test(t); }
  var UNKNOWN = { says: "I don't know that one. Try one of these.", offers: [say('How do I win?'), say('Make it night'), DICE], pose: 'think' };

  // --- the nearest thing ------------------------------------------------------------------------------------------------------------------
  var NEAR = [
    [/\b(surprise|random|boring|bored|whatever|anything|something (new|cool|fun|else|nice)|(more|make it) (fun|cool|nice|beautiful|pretty|better|awesome))\b/, null],
    [/\b(second|another|next|more|two|three|new|extra) (rooms?|levels?|worlds?|maps?|stages?)\b/, 'One room is what I can hold today. Draw it as long as you like.', [go('Draw the room', 'room')]],
    [/\b(shoot\w*|guns?|bows?|arrows?|bullets?|bombs?|throw\w*|spit\w*|lasers?|rockets?|fireballs?|cannons?|canons?|spells?)\b/, 'He has no gun here. In Run and shoot he has one.', [say('Harder blows', 'hit much harder'), say('Run and shoot', 'make it run and shoot')]],
    [/\b(boss(es)?|dragons?|giants?|big (foe|enemy|monster)|zombies?|ghosts?|aliens?|dinosaurs?|bats?|(other|fire|fiery|lava|ice|icy|snow|frost|water|magic(al)?|shadow|stone|dream|fairy|forest|jungle|desert) (foes?|enem(y|ies)|monsters?)|(change|new) (the )?(bad guys?|foes?|enem(y|ies)|monsters?))\b/, 'I have one kind of foe here. A big one lives in Run and shoot.', [say('Two more foes'), say('Run and shoot', 'make it run and shoot')]],
    [/\b(fly\w*|flies|wings?|jetpacks?|hover\w*|balloons?|superman)\b/, "He can't fly. Float like a leaf, that he can.", [say('Floaty jumps'), say('Much higher jumps', 'jump much higher')]],
    [/\b(double|triple|second|air) (jump|hop)s?\b|\btrampolines?\b/, 'One jump, but off every wall again. And I can make it reach over a house.', [say('Jump over a house', 'jump much higher')]],
    [/\b(scary|scarier|spooky|creepy|horror|halloween|haunted|evil|darkness)\b/, 'Oooh. Night, embers and a clock that ticks?', [say('Yes, spooky', 'make it night and ember and play the clock tune')]],
    [/\b(snow\w*|rain(y|ing|s|drops?)?|ice|icy|winter|christmas|frozen|storm\w*|wind\w*|clouds?|weather|water|underwater|sea|ocean|swim\w*|fish\w*|boats?|beach|islands?|river)\b/, 'No weather and no water here yet. Cold mist I have.', [say('Cold mist', 'mist'), say('Mist at night', 'mist and night')]],
    [/\b(space|planets?|rockets?|galaxy|castles?|dungeons?|towers?|house|city|town|school|caves?|temple|pyramids?)\b/, 'The place is an old yard with arches. Its walls you draw, and I have rooms ready.', [say('Hall of hammers'), say('The climb'), go('Draw the room', 'room')]],
    [/\b(trees?|flowers?|plants?|garden|nature|leaves|bushes)\b/, 'Meadow makes it green all over.', [say('Meadow')]],
    [/\b(cats?|dogs?|animals?|pets?|birds?|horses?|bears?|fox(es)?|rabbits?|bunn(y|ies)|unicorns?|girls?|boys?|princess(es)?|ninjas?|pirates?|heroes|hats?|crowns?|glasses|beards?|hair|skins?|clothes|dress)\b/, 'Four heroes live here, and each one takes new colours.', [go('See the heroes', 'hero'), DICE]],
    [/\b(big|bigger|small|smaller|larger|tiny|huge|taller|fat(ter)?|short(er)?|long(er)?|size)\b.*\b(hero|him|he|frog|remi|knight|witch|character|player|sword|blade|pencil)\b|\b(hero|him|he|frog|remi|knight|witch|character|player|sword|blade|pencil)\b.*\b(big|bigger|small|smaller|larger|tiny|huge|taller|fat(ter)?|short(er)?|long(er)?|size)\b/, 'His size stays, so that he fits through every gap. Stronger I can do.', [say('Harder blows', 'hit much harder'), say('Higher jumps', 'jump higher')]],
    [/\b(lives|life|hearts?|health|invincible|immortal|god mode|never die|not die|shields?)\b/, 'More hearts are not on my shelf. Fewer dangers are.', [say('One foe less'), say('No spikes')]],
    [/\b(players|multiplayer|co-?op|online|together|versus|pvp|with my (friend|brother|sister|mum|mom|dad))\b/, 'This one is for one player. Take turns: who is faster to the light?', []],
    [/\b(ride|riding|cars?|drive|driving|bikes?|skate\w*|trains?|planes?|race|racing)\b/, 'No wheels here. But I can make him run.', [say('Much faster', 'much faster')]],
    [/\b(light|goal|exit|door|start)\b.*\b(closer|nearer|further|farther|away|move|elsewhere|somewhere|lower|higher)\b|\b(move|bring|put) (the )?(light|goal|exit|start)\b|\b(room|level|map)\b.*\b(big|bigger|small|smaller|longer|wider|shorter)\b/, 'That you draw yourself: take a sign and put it where you like.', [go('Draw the room', 'room')]],
    [/\b(looks?|be|make it|like) like\b|\blike (in )?(minecraft|mario|zelda|sonic|roblox|fortnite|pokemon|hollow knight|celeste)\b/, 'I make looks of my own, not copies. Shall I roll one for you?', [DICE]],
    [/\b(points?|scores?|timer|time limit|levels? up|shop|buy|inventory|keys?|doors?|secrets?|stor(y|ies)|talk\w*|quests?|speak\w*)\b/, 'That I have no tool for.', []]
  ];
  // What the workshop has itself, when nothing nearer fits: the tool for it, not a builder.
  var HAS = [
    [/\b(draw(ing)?|walls?|floors?|ground|platforms?|planks?|blocks?|ladders?|stairs|steps|roofs?|holes?|pits?|bridges?|room|level|map)\b/, DRAWN.says, DRAWN.offers],
    [/\b(hero|heroes|character|characters|player)\b/, 'Four heroes live here, and each one takes new colours.', [go('See the heroes', 'hero'), DICE]],
    [/\bturn (it|that) (up|down)\b|\b(mute|silence)\b/, 'Louder or quieter, both can be done.', [say('Quieter'), say('Louder'), say('No music')]],
    [/\b(music|tunes?|songs?|melod(y|ies)|sounds?)\b/, 'Tunes and sounds I have in Sound: pick one, or turn its dials.', [go('Open Sound', 'sound')]],
    [/\b(world|background|sky|place|seasons?|summer|colder|cold)\b|\b(change|another|other|different|new|pick) (the )?time\b|\blights (on|off|out)\b|\b(on|off|out) the lights?\b/, 'Time of day and air: pick them in World, or just say them.', [go('Open World', 'world'), say('Make it evening')]]
  ];
  // The same in a castle.
  var HALLS = [
    [/\b(foes?|enem(y|ies)|monsters?|umbrellas?|they)\b.*\b(health|life|strong\w*|weak\w*|hard\w*|soft\w*|tough\w*|damage|hits?|hurts?)\b/, 'How strong they are and how hard they hit, both are dials in Feel.', [say('Weaker foes'), say('They hit softer'), go('Open Feel', 'feel')]],
    [/\bseats?\b/, 'A seat gives back all his health, and there he wakes when he falls. Where it stands you say in Room.', [say('One more seat'), go('Draw the castle', 'room')]],
    [/\b(second|another|next|more|two|three|new|extra) (rooms?|levels?|maps?|stages?)\b/, 'A castle has twelve pictures. Break a wall in Room, and there is a door.', [go('Draw the castle', 'room'), say('Down the well'), say('Two towers')]],
    [/\b(doors?|keys?|locks?|gates?|secrets?)\b/, 'An opening in a wall is a door, and wings and claws are the keys here.', [go('Draw the castle', 'room')]],
    [/\b(boss(es)?|lords?|dragons?|giants?|zombies?|ghosts?|vampires?|skeletons?|robots?|(other|new) (foes?|enem(y|ies)|monsters?))\b/, 'Clocks and umbrellas live here. More of them I can send, or make them stronger.', [say('One more umbrella'), say('Stronger foes'), say('More foes')]],
    [/\b(skills?|powers?|abilit(y|ies)|upgrades?|(triple|third) jumps?)\b/, 'Wings and claws are what he can find here: one more jump in the air, and climbing walls.', [say('Higher second jump'), say('Wings at the start')]],
    [/\b(castles?|palace|towers?|dungeons?|house|city|town|school|caves?|temple|place)\b/, 'You are in a castle. Three stand ready, its walls you draw, and its light you choose in World.', [say('Down the well'), say('Two towers'), go('Draw the castle', 'room')]]];
  // What is what in it: "what is a seat?"
  var WHAT = [[/\bseats?\b/, 'A seat gives back all his health, and there he wakes when he falls.'], [/\bfoes?\b/, 'The clocks swing their key: step back, then hit. The umbrellas dive at him: hit them on their way.'], [/\b(umbrellas?|flyers?)\b/, 'An umbrella that thinks it is a bat. It dives at him: hit it on its way.'], [/\bwings?\b/, 'Whoever has touched the wings jumps once more in the air.'], [/\bclaws?\b/, 'Whoever has touched the claws holds walls and jumps off them.']];
  var DOES = /\b(shoot\w*|throw\w*|spit\w*|fly\w*|flies|swim\w*|rid(e|es|ing)|driv(e|es|ing)|teleport\w*|breath(e|es|ing)|glow(s|ing)?|blow(s|ing)? (fire|smoke|bubbles)|invisible|invincible)\b/;
  // The same in Run and shoot, where other things are there.
  var ROOFS = [
    [/\b(?:close|fill|cover|shut)\b.*\b(?:gaps?|holes?|pits?)\b/, 'Draw ground over the gap in Room, both rows of it, and it is closed.', [go('Draw the room', 'room')]],
    [/\b(flyers?|stoves?|kettles?|sparks?)\b/, 'I can make their sparks slower, or send some of them home.', [say('Slower sparks'), say('One flyer less'), say('No stoves')]],
    [/\b(gaps?|holes?|pits?|chasms?)\b/, 'Leave the ground out in Room, both rows of it, and there is a gap.', [go('Draw the room', 'room')]],
    [/\b(explosions?|explode\w*|bangs?|booms?|louder gun|recoil)\b/, 'Heavier shots make a bigger bang, and I can shake the picture more.', [say('Heavier shots'), say('More recoil'), say('More shake')]],
    [/\b(shoot\w*|guns?|bows?|arrows?|bullets?|bombs?|spit\w*|lasers?|rockets?|fireballs?|cannons?|spells?|flame\w*)\b/, 'One gun is what he has, and its dials are in Feel.', [say('Shoot faster'), say('Heavier shots'), go('Open Feel', 'feel')]],
    [/\b(boss(es)?|dragons?|giants?|zombies?|ghosts?|aliens?|dinosaurs?|bats?|robots?|(other|fire|lava|ice|snow|water|magic(al)?) (foes?|enem(y|ies)|monsters?)|(change|new) (the )?(foes?|enem(y|ies)|monsters?))\b/, 'Kettles, flyers, stoves and the big one: those I have here. More of them I can send.', [say('One more flyer'), say('One more stove')]],
    [/\b(snow\w*|rain(y|ing|s|drops?)?|ice|icy|winter|storm\w*|wind\w*|weather|water|dry)\b/, 'Here it always rains. The time and the air you can change.', [say('Make it evening'), say('Lilac night', 'lilac and night')]],
    [/\b(space|planets?|galaxy|castles?|dungeons?|towers?|house|city|town|school|caves?|temple)\b/, 'The place is a town of wet roofs. The roofs you draw, and I have some ready.', [say('Steam yard'), say('Up the chimney'), go('Draw the room', 'room')]],
    [/\b(second|another|next|more|two|three|new|extra) (rooms?|levels?|worlds?|maps?|stages?)\b/, 'One long roof is what I can hold today. Draw it as you like.', [go('Draw the room', 'room')]]];
  /** `colour`: a colour stands in it, but nobody said what shall have it. */
  function near(text, colour, gun, halls) {
    var t = low(text), hit = (gun ? ROOFS : halls ? HALLS : []).concat(NEAR).filter(function (n) { return n[0].test(t); })[0];
    if (hit && !hit[1]) return { act: 'surprise', says: '' };
    if (hit) return { says: hit[1], offers: hit[2] };
    if (!colour && (hit = HAS.filter(function (n) { return n[0].test(t); })[0])) return { says: hit[1], offers: hit[2] };
    return colour ? { says: colour[0].toUpperCase() + colour.slice(1) + ', gladly. What shall have it?', offers: [say('The hero', colour + ' hero'), say('The world', colour + ' world')] } : null;
  }

  // --- other languages --------------------------------------------------------------------------------------------------------------------
  var table = function (s) { var o = {}; s.trim().split(/\s*[|\n]\s*/).forEach(function (row) { var p = row.split('='); p[0].split(/\s+/).forEach(function (w) { if (w) o[w] = p[1].trim(); }); }); return o; };
  var SPEAK = {
    nl: table(`maak maken zet doe=make|het=it|de=the|een=a|nacht=night|dag=day|ochtend=morning|avond=evening|donker=dark|donkerder=darker|lichter=brighter|licht=light|sneller=faster|snel=fast|langzamer trager=slower|langzaam traag=slow|spring springen sprong=jump|springt=jumps|hoger=higher|hoog=high|lager=lower|laag=low
      meer=more|minder=less|gat=hole|gaten=holes|kist=box|kisten=boxes|nieuw nieuwe=new|andere ander=other|heel erg=very|makkelijk=easy|ongedaan=undo|munt=coin|munten geld=coins|vijand=foe|vijanden=foes|stekels=spikes|held=hero|kikker=frog|ridder=knight|heks=witch|tovenaar=wizard|blauw blauwe=blue|rood rode=red|groen groene=green|geel gele=yellow|paars paarse=purple|roze=pink|zwart zwarte=black|wit witte=white|oranje=orange|gouden=gold
      alleen slechts=only|twee=two|drie=three|vier=four|vijf=five|snelheid=speed
      muziek=music|geluid=sound|luid=loud|harder luider=louder|zacht stil=quiet|zachter stiller=quieter|uit=off|geen=no|zonder=without|en=and|ik=i|wil=want|dat=that|hij=he|hem=him|te=too|moeilijk=difficult|makkelijker=easier|moeilijker=harder|kamer=room|leeg lege=empty|speel spelen=play|terug=undo|dans dansen=dance|hoe=how|winnen=win|waar=where|wat=what
      bos=forest|vuur=fire|wereld=world|verras=surprise|mij=me|hallo=hello|dank bedankt=thanks|noem=call|vriend vriendin=friend|deel delen=share|mijn=my|spel spelletje=game|opnieuw nogmaals=again|verwijder wis=delete|kopieer=copy|stuur sturen=send|kan=can|broncode=source code|dit deze=this|is=is|van=of|op=on|in=in|met=with|slaan sla=hit|niet=not|als=as|laat=let|opslaan bewaar=save
      schiet schieten=shoot|geweer pistool=gun|schot=shot|schoten=shots|baas eindbaas=boss|kasteel=castle|vleugels=wings|klauwen=claws|stoel=seat|stoelen=seats|paraplu=umbrella|ketel=kettle|ketels=kettles|kachel=stove|kachels=stoves|vlieger=flyer|vliegers=flyers|vonken=sparks|terugslag=recoil|rennen=run|zwaarder zwaardere=heavier|zwak=weak|zwakker zwakkere=weaker|sterk=strong|sterker sterkere=stronger|eentje=one|schietspel=shooting game`),
    de: table(`mach mache machen macht=make|es=it|das der die den dem=the|ein eine einen einer=a|nacht=night|tag=day|morgen=morning|abend=evening|dunkel=dark|dunkler=darker|hell=bright|heller=brighter|licht=light|schneller=faster|schnell=fast|langsamer=slower|langsam=slow|spring springe springen sprung=jump|springt=jumps|hoher=higher|hoch=high|niedriger tiefer=lower
      mehr=more|weniger=less|loch=hole|locher=holes|kiste=box|kisten=boxes|neu neue neues neuen=new|andere anderer anderes=other|sehr=very|leicht einfach=easy|ruckgangig=undo|munze=coin|munzen geld=coins|feind gegner=foe|feinde=foes|stacheln=spikes|held helden=hero|frosch=frog|ritter=knight|hexe=witch|zauberer=wizard|blau blauer blaue blauen=blue|rot roter rote roten=red|grun gruner grune grunen=green|gelb gelber gelbe=yellow|lila=purple|rosa=pink|schwarz schwarzer schwarze=black|weiss weisser weisse=white|goldener goldene=gold
      nur=only|zwei=two|drei=three|vier=four|funf=five|geschwindigkeit=speed|lautstarke=volume
      musik=music|ton=sound|laut=loud|lauter=louder|leise=quiet|leiser=quieter|aus=off|kein keine keinen=no|ohne=without|und=and|ich=i|will mochte=want|dass=that|er=he|ihn ihm=him|zu=too|schwer schwierig=difficult|leichter einfacher=easier|schwerer schwieriger=harder|raum=room|leer leerer=empty|spiel spiele spielen=play|zuruck=undo|tanz tanze tanzen=dance|wie=how|gewinne gewinnen=win|wo=where|was=what
      wald=forest|nebel=mist|feuer=fire|welt=world|uberrasch uberrasche=surprise|mich=me|hallo=hello|danke=thanks|nenn nenne=call|freund freundin=friend|teile teilen=share|schicken schicke=send|quellcode quelltext=source code|projekt=project|programmieren=program|kann=can|ist=is|von=of|im in=in|mit=with|schlag schlage=hit|nicht=not|als=as|lass=let|niedrig tief=low|losche loschen=delete|kopiere kopieren=copy|speichern=save|hilfe=help
      schiess schiesse schiessen=shoot|pistole gewehr=gun|schuss=shot|schusse=shots|endgegner boss=boss|schloss burg=castle|flugel=wings|krallen=claws|stuhl=seat|stuhle=seats|regenschirm=umbrella|regenschirme=umbrellas|kessel=kettles|ofen=stove|flieger=flyer|funken=sparks|ruckstoss=recoil|rennen laufen=run|stark hart=strong|harter starker=stronger|schwach=weak|schwacher schwacherer=weaker`),
    es: table(`haz pon=make|hazlo ponlo=make it|el la los las=the|un una=a|noche=night|dia=day|manana=morning|tarde=evening|oscuro oscura=dark|claro clara=bright|luz=light|rapido rapida=fast|lento lenta despacio=slow|salta salte saltar salto=jump|alto alta=high|bajo baja=low|mas=more|menos=less
      agujero hueco=hole|agujeros huecos=holes|caja=box|cajas=boxes|nuevo nueva=new|otro otra=another|juego=game|sube subir=louder|bajar=lower|apaga apagar=stop|deshaz=undo|moneda=coin|monedas dinero=coins|enemigo=foe|enemigos=foes|monstruos=monsters|pinchos=spikes|heroe=hero|rana=frog|caballero=knight|bruja=witch|mago=wizard|azul=blue|rojo roja=red|verde=green|amarillo amarilla=yellow|morado morada=purple|rosa=pink|negro negra=black|blanco blanca=white|naranja=orange|dorado dorada=gold
      solo solamente=only|dos=two|tres=three|cuatro=four|cinco=five|velocidad=speed|volumen=volume
      musica=music|sonido=sound|fuerte=loud|sin=without|no=no|y=and|yo=i|quiero=want|que=what|sea=be|de del=of|en=in|muy=very|demasiado=too|dificil=difficult|facil=easier|sala cuarto=room|vacia vacio=empty|juega jugar=play|atras deshacer=undo|baila bailar baile=dance|como=how|gano ganar=win|donde=where|esta es=it is
      bosque=forest|niebla=mist|fuego=fire|mundo=world|sorprendeme=surprise me|hola=hello|gracias=thanks|llamalo=call it|amigo amiga=friend|comparte compartir=share|enlace=link|codigo=code|fuente=source|proyecto=project|enviar mandar=send|con=with|golpe golpes=hit|quita quitar=remove|guardar=save|ayuda=help
      dispara disparar=shoot|pistola=gun|disparo=shot|disparos=shots|jefe=boss|castillo=castle|alas=wings|garras=claws|silla=seat|sillas=seats|paraguas=umbrellas|tetera=kettle|teteras=kettles|estufa=stove|estufas=stoves|chispas=sparks|retroceso=recoil|correr=run|debil=weak`),
    fr: table(`fais fait faire mets=make|le la les l=the|un une=a|nuit=night|jour=day|matin=morning|soir=evening|sombre=dark|clair claire=bright|lumiere=light|vite rapide=fast|lent lente lentement=slow|saute sauter saut=jump|haut=high|bas basse=low|plus=more|moins=less
      trou=hole|trous=holes|caisse=box|caisses=boxes|nouveau nouvelle=new|autre=another|jeu=game|monte monter=louder|baisse baisser=lower|coupe couper=stop|piece=coin|pieces argent=coins|ennemi=foe|ennemis=foes|monstres=monsters|piques=spikes|heros=hero|grenouille=frog|chevalier=knight|sorciere=witch|magicien=wizard|bleu bleue=blue|rouge=red|vert verte=green|jaune=yellow|violette=purple|noir noire=black|blanc blanche=white|dore doree=gold
      seulement=only|deux=two|trois=three|quatre=four|cinq=five|vitesse=speed
      musique=music|son=sound|fort forte=loud|doucement=quieter|sans pas=without|et=and|je j=i|veux=want|que=that|il=he|lui=him|ce=it|soit=be|de des du d=of|en dans=in|tres=very|trop=too|difficile=difficult|facile=easier|salle=room|vide=empty|joue jouer=play|retour annule annuler=undo|danse danser=dance|comment=how|gagne gagner=win|ou=where|est=is
      foret=forest|brume brouillard=mist|feu=fire|monde=world|surprends=surprise|moi=me|bonjour salut=hello|merci=thanks|appelle=call|ami amie=friend|partage partager=share|lien=link|projet=project|envoyer=send|avec=with|coup coups=hit|c=it|enleve=remove|sauvegarder=save|aide=help
      tire tirer=shoot|pistolet fusil=gun|tir=shot|tirs=shots|patron=boss|chateau=castle|ailes=wings|griffes=claws|chaise=seat|chaises=seats|parapluie=umbrella|parapluies=umbrellas|bouilloire=kettle|bouilloires=kettles|poele=stove|poeles=stoves|etincelles=sparks|recul=recoil|courir cours=run|puissant=strong|faible=weak`)
  };
  // The small words around a wish, and what a hero wears. A word that stands above keeps what it means there.
  var MORE = {
    nl: table(`goed goede=good|laat=leave|houd hou=keep|draak draken=dragon|keer=times|slaat=hits|geluiden=sounds|geef=give|schort=apron|sjaal das=scarf|jas=coat|veer=feather|potlood=pencil|veel=much|beetje=bit|mag moet=should|graag=please|aub=please|weg=away|alles=everything|ook=also|maar=but|springen=jump|zet=put|voor=for|bij=by|weinig=few|kleine=little|zoon zoontje=son|dochter dochtertje=daughter|broertje broer=brother|zusje zus=sister|zo=so|zijn=are|genoeg=enough|langzaam=slow|wel=very|noch=or|staat=is|minder=less`),
    de: table(`gut gute=good|behalte lass=keep|drache drachen=dragon|halb=half|mal=times|doppelt zweimal=twice|fester=stronger|schlagen=hit|schlagt=hits|jeu=game|gerausch=sound|gerausche tone klange=sounds|dieses=this|gib=give|schurze=apron|schal=scarf|jacke mantel=coat|feder=feather|stift bleistift=pencil|soll sollen=should|viel=much|viele=many|bisschen=bit|bitte=please|weg=away|alles=everything|auch=also|aber=but|roter rotem=red|schalte=turn|sprunge=jumps|meinen meine mein=my|kleinen=little|sohn=son|tochter=daughter|wenig wenige=few|fur=for|bei=by|an=on|bruder=brother|so=so|sind=are|genug=enough|schwester=sister|sein=be|noch=or|weder=no|schon=very`),
    es: table(`deja=keep|corras corra=run|saltes salte=jump|bien buena bueno=good|veces=times|hazlo=make it|mitad=half|sonidos=sounds|altos altas=high|bajos bajas=low|fuertes=loud|estan=are|dale=give him|delantal=apron|bufanda=scarf|pluma=feather|lapiz=pencil|abrigo=coat|ser=be|poco=bit|mucho mucha=much|muchos muchas=many|pero=but|tambien=also|todo=everything|mi=my|ni=or|para=for|pequeno=little|hijo=son|hija=daughter|poca pocas pocos=few|hermano=brother|hermana=sister|tan=so|son=are|bastante bastantes suficiente suficientes=enough|potente=strong|ruido=noise`),
    fr: table(`garde laisse=keep|bien bonne bon=good|fois=times|ecran=screen|tremble=shakes|doux douce=soft|sons bruits=sounds|forts fortes=loud|donne=give|tablier=apron|echarpe=scarf|plume=feather|crayon=pencil|manteau=coat|etre=be|peu=bit|beaucoup=much|mais=but|aussi=also|arrete=stop|mon ma mes=my|ni=or|pour=for|petit=little|fils=son|fille=daughter|bruit=noise|lent lents lente lentes=slow|frere=brother|soeur=sister|assez=enough|ne=not|si=so|tant=many|sont=are|dur=hard|bruyant=loud|calme=quiet`)
  };
  MORE.de.blauem = 'blue'; MORE.de.grunem = 'green'; Object.keys(MORE).forEach(function (l) { Object.keys(MORE[l]).forEach(function (w) { if (!has(SPEAK[l], w)) SPEAK[l][w] = MORE[l][w]; }); });
  // English words that are left alone: as typing mistakes, and as a foreign word when they stand by themselves.
  var KNOWN = set(`about above across after again against alien all alone along also always angel animal another answer anything apple armour around arrow away baby back bacon badge baker ball balloon banana band barn base bath bean bear beard beast beat because been beer before behind being bell below belt bench best better between bike bird birthday bite blanket boat body bomb bone book boot boss both bottle bottom bowl bread break breath
    brick bridge bring broom brother brown bucket build bull bunny burger bush butter button cage cake camera camp candle cane canoe cape card care carrot cart case castle catch cats cave chain chair chase chat cheese chess chest chicken child choose church circle city clean climb clock cloud clown coat code cold come cook cookie cool corn could count cover cowboy crab crazy cream crew cross crow crowd crown cube curse cute daddy damage dear deer
    desk diamond died dinner dinosaur dirt dirty dish doctor does dogs doll donut door dragon drag dream dress drink drive drop duck dust each eagle early earth easter eats egg eight else empty engine enough even ever every everyone everything eyes face fact fairy fall family farm father feed feet fell felt fence field fight find fine finger finish fish five flag flame flat flew floor flower flute foot football fork fort forward found four fox free fresh friend friends
    from front fruit full funny game games gate gave gets ghost giant gift girl give glass glove goat goes gone good grab grandma grape great ground group grow guard guess guitar guns guys hair half hall hand happen hard hate have head hear heart heavy held helicopter hell hello help here hers hide hill hold hole home honey hook hope horn horse hospital hotel hour house huge hundred hungry hunt hurt idea inside into iron island jacket jail jelly jewel join joke
    juice jungle just keep kick kids kill kind king kiss kitchen kite kitty know ladder lady lake lamp land large laser last late later laugh leaf learn leave left legs lemon length letter life lift like line lion list little live lives long look lose lost love lucky lunch machine made magnet maid main make maker mall many mark mask mate math maybe meat meet melt metal middle might mine mini mirror miss mister money monkey moon more most mother mountain mouse mouth move movie
    much music must nail near neck need nest never next nice nine nobody noise none nose note nothing number ocean often only open other outside over owner page paint pair panda pants paper park part party past path pause peace people pepper person phone photo piano pick picture pig pilot pipe pirate pizza place plan plane plant plate player playing please pocket point poison police pool poop poor pork portal potato power present press pretty prince princess prison prize problem pull pumpkin puppy push put
    puzzle queen question quick quiet rabbit race rain rainbow raise rat read ready real really rest rice rich ride right ring river road roar robot rock rocket roof room rope rose rot round rule sail salad same sand sauce save says scary school score screen seat second secret seed seen send seven shape shark sharp sheep shell shield shine ship shirt shoe shoes shop short should show side sign silly simple since sing sister size skate skeleton skin skull sleep slide slime slip small smart smell
    smile smoke snack snail snake snow soap socks soft some someone song soon soup space speak spell spend spider spoon sport square squid stairs stand star start station stay steal step stick still stone stop store storm story straight street string strong stupid such sugar suit summer super sure swamp sweet swim table tail take talk tall tank taste teacher team tell than that their them then there these they thing think this those three throne throw ticket tiger time tiny tired toast today together
    told tomorrow tooth touch tower town toys track train trap treasure tree trick trip troll truck true trumpet trust turn turtle twin under unicorn until upon uses very village visit voice wait wake walk want warm wash watch water wave wear week well went were west wet whale what wheel when where which while white whole wide wife wild will wind window wing wings winter wish with wolf woman wood word words work worm would write wrong yard year yellow young your zebra zero zombie zoo
    blame blaze block blocks blank blur blown brow creak whine sliver violent dare dart darn dork down drawn ease east essay feast fist fever file fare firm friendly fiend gray greet greed greek grasp gross grabs guide glade harbor harm hare herb herd heron hooked jingle juggle larva lover loser loner loader
    mint mast moist midst minty musty modes moles moved movies neon noun pinch pine ping pint punk plum plumb played players prayer remote removed ransom root ruining sake scar scare scars shade shame share shares shared sharing shaping shave shaving shower slot slop slowly spice spices spine spire spite spoke spokes spied sped sprint
    stake stamp stare stays stow stranger strangers stride stripe stroke strive strung swap sworn tease tens trams trays trips tramps unto weigh attach dagger dancer dessert dreams fasten fatter foster foxes coil coils heaven
    aaron armor blake chin damn feasts fees files fired fists forecast frog frontier gentle greg harper hart kid laughter minister moses mounting reduced shane shocking speaking sporting stage starts stats strokes swaps treasury treasurer wondered wright grew randomly stark
    source program unity unreal
    tag die son pics fort orange van sea ton rode wit den lent piece bas sale pour coup dank hem`);
  // The words of wish.js and of the questions: what a mistyped word may have meant.
  var MEANT = set(`night midnight darker dark moonlight stars evening sunset sundown noon midday daytime brighter bright sunny daylight morning dawn sunrise mist misty foggy harbour rainy meadow forest grass spring jungle woods swamp ember lava fire fiery autumn desert volcano lilac dreamy magic magical turquoise blue green purple violet lavender pink magenta crimson scarlet orange golden yellow beige brown cream white silver black grey
    wanderer swordsman knight robot nettle witch wizard hooded apron pencil scarf feather plume ribbon hero character player jacket armour clothes slower slow calmer gentle sadder clockwork tense scary harp quicker faster fast happier happy fewer lower smaller softer weaker lighter quieter reduce without remove delete enough shake shaking earthquake jump jumps jumping higher float floaty floatier glide snappy crisp speed running punch strike sword blade attack weight harder heavy heavier stronger strong
    softer powerful foes enemy enemies monster monsters coins coin money treasure spikes spike traps danger easier easy difficult music sound sounds louder volume melody undo surprise random dance animation animations moves bigger world friend friends godot project shooting recoil kettle kettles flyer flyers`);
  var SHORT = { nite: 'night', nihgt: 'night', blu: 'blue', mak: 'make', mke: 'make', jmp: 'jump', plz: 'please', pls: 'please', wat: 'what', wut: 'what', wot: 'what', u: 'you', ur: 'your', gimme: 'give me', wanna: 'want to', moar: 'more', moer: 'more', mor: 'more', enemys: 'enemies', enemie: 'enemy', coinz: 'coins', monstar: 'monster', grean: 'green', yello: 'yellow', hiyer: 'higher', hier: 'higher', fater: 'faster', hav: 'have', giv: 'give', suprise: 'surprise', frend: 'friend' };

  // Names of the frog, and money: nothing in MEANT is near enough to them.
  Object.assign(SHORT, { froggy: 'frog', froggie: 'frog', frogy: 'frog', frogg: 'frog', bleu: 'blue', monney: 'money', monneys: 'money', moneys: 'money', musik: 'music', slowr: 'slower', skarf: 'scarf' });
  /** Letters apart: one more, one less, another one, or two that changed places. */
  function apart(a, b, most) {
    var i, j, before = null, row = [], last;
    for (j = 0; j <= b.length; j++) row[j] = j;
    for (i = 1; i <= a.length; i++) {
      last = row; row = [i];
      for (j = 1; j <= b.length; j++) {
        row[j] = Math.min(last[j] + 1, row[j - 1] + 1, last[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
        if (before && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) row[j] = Math.min(row[j], before[j - 2] + 1);
      }
      if (Math.min.apply(null, row) > most) return most + 1;
      before = last;
    }
    return row[b.length];
  }
  function mend(w) {
    if (has(SHORT, w)) return SHORT[w];
    var twice = w.replace(/([a-z])\1{2,}/g, '$1$1');                         // "speeed" is speed, "sooo" is so
    if (twice !== w) w = has(MEANT, twice) || has(KNOWN, twice) ? twice : w.replace(/([a-z])\1{2,}/g, '$1');
    if (w.length < 4 || has(MEANT, w) || has(KNOWN, w) || !/^[a-z]+$/.test(w)) return w;
    var most = w.length < 8 ? 1 : 2, best = most + 1, hits = [];
    Object.keys(MEANT).forEach(function (m) {
      if (m[0] !== w[0] || Math.abs(m.length - w.length) > most) return;
      var d = apart(w, m, most);
      if (d < best) { best = d; hits = [m]; } else if (d === best && d <= most) hits.push(m);
    });
    hits.sort(function (a, b) { return b.length - a.length; });               // "fastr" is fast or faster: the same wish. Two different words: nobody guesses.
    return hits.length && hits.every(function (h) { return hits[0].indexOf(h.slice(0, 4)) === 0; }) ? hits[0] : w;
  }
  /** Mistakes that are no other word: mended before anything is read. A name stays as it was written. */
  function quick(raw) {
    var m = NAMING.exec(raw), head = m ? raw.slice(0, m.index) : raw;
    return head.replace(/[a-z]+/gi, function (w) { return w.length > 1 && has(SHORT, w.toLowerCase()) ? SHORT[w.toLowerCase()] : w; }) + (m ? raw.slice(m.index) : '');
  }
  var tidy = function (t) { return t.replace(/\b(the \w+) it is\b/g, '$1 is').replace(/\b(enough|much) of (?=\w)/g, '$1 ').replace(/\bmore (low|high|fast|slow|dark|bright|loud|quiet|strong|weak)\b/g, '$1er').replace(/\b(too|very|really|so|is) (loud|quiet|low|strong|weak|hard)er\b/g, '$1 $2').replace(/\b(too|very|really|so|is) easier\b/g, '$1 easy').replace(/\bmore easier\b/g, 'easier').replace(/\bless easier\b/g, 'harder').replace(/\bnot so much (?=(coins|foes|spikes|boxes|holes)\b)/g, 'not so many ').replace(/\bnew play\b/g, 'new game').replace(/\bnot that\b/g, 'not'); };       // "más bajo" is lower, not more
  var LIKE = /^(?:what|that) (?=(?:jump|run|hit)\w* (?:higher|lower|faster|slower|harder|softer|more|less|much|very)\b)/;      // "que salte más alto" is a wish and no question
  var bare = function (of, w) { return has(of, w) ? w : w.replace(/([aou])e/g, '$1'); };               // hoeher is höher
  function english(words) {
    var best = null, most = 0;
    Object.keys(SPEAK).forEach(function (l) {
      var of = SPEAK[l], n = 0, out = words.map(function (w) { var k = bare(of, w); if (!has(of, k)) return w; n++; return of[k]; });
      if (n > most) { most = n; best = out; }
    });
    // "harder" is Dutch for louder and English too: among English words only, it is English
    if (best && !words.some(function (w, i) { return best[i] !== w && w !== 'harder'; })) return null;
    return best && most * 2 >= words.length && !(words.length === 1 && has(KNOWN, words[0])) ? best : null;
  }
  /** At least half of another language, and one word of it that is none in English: then nothing in it is mistyped. "nicht" is no night. */
  function strange(words) { var out = english(words); return !!out && words.some(function (w, i) { return out[i] !== w && !has(KNOWN, w) && !has(MEANT, w); }); }
  /** A line that is all of one other language, with at least one word that is none in English: "spring hoger" is about jumping, not about spring. */
  var cut = function (text) { return low(text).replace(/\bn'est (?=pas (?:assez|si|trop|tres|tant)\b)/, 'est ').replace(/\b((?:das|dem|mein|dieses) )spiel\b/, '$1jeu').replace(/\bhet (?=spel|geluid)/, 'de ').replace(/\bpas (?=(?:assez|si|trop|tres|tant)\b)/, 'ne ').replace(/\btrop d(?:e |')/, 'trop beaucoup ').replace(/\bdemasiad[oa]s /, 'demasiado muchos ').replace(/\bil est ((?:trop|tres|si|plus) )?fort\b/, 'il est $1puissant').replace(/\b(ennemis?|monstres?|boss|patron)\b(.*) forts?\b/, '$1$2 puissant').replace(/\bplus (?:doux|douce)\b/, 'moins fort').replace(/\btrop$/, 'trop beaucoup').replace(/\bharder (?=spring)/, 'hoger ').replace(/\bharder (?=sla)/, 'sterker ').replace(/\bharder (?=ren|lop)/, 'sneller ').replace(/^((?:(?:el|la|los|las) \w+ )?(?:es|esta|son|estan)) muy (?=oscur|clar)/, '$1 demasiado ').replace(/\bte hard\b/, 'te luid').replace(/^((?:el )?es (?:(?:demasiado|muy) )?)fuerte$/, '$1potente').replace(/\b([cdjlmns]|qu)'/g, '$1 ').match(/(?:(?:^|\s)[+-])?\d+(?:\.\d+)?%?(?![a-z])|[a-z0-9']+/g) || []; }, count = /^\s*[+-]?\d+(?:\.\d+)?%?$/;        // "das Spiel" is a thing, "spiel als Ritter" is not. d'ennemis are two words, 20% is one. A man who is "fort" is strong, music is loud
  function abroad(text) {
    var raw = choices.plain(text).trim(), m = NAMING.exec(raw), tail = m && named(raw.slice(m.index)), head = m && raw.slice(0, m.index).trim(), first;
    if (m && tail !== raw.slice(m.index)) return !head ? tail : (first = abroad(head)) ? first + ' ' + tail : null;      // "Nacht Kikker" is a name and no night frog
    var words = cut(text), number = function (w) { return count.test(w); }, of = Object.keys(SPEAK).filter(function (l) { return !words.every(number) && words.every(function (w) { return number(w) || has(SPEAK[l], bare(SPEAK[l], w)); }); })[0];
    return of && words.some(function (w) { return number(w) || !has(KNOWN, w) && !has(MEANT, w) && SPEAK[of][bare(SPEAK[of], w)] !== w; }) ? words.map(function (w) { return number(w) ? w.trim() : SPEAK[of][bare(SPEAK[of], w)]; }).join(' ').replace(/^.*$/, tidy).replace(LIKE, 'he ') : null;
  }
  /** What stands after "call it" is a name and stays as it was written. */
  var NAMING = /\b(call(ed)?|name|rename|title|noem|nenne?|appelle|llamalo)\b/i;
  function named(tail) { return tail.replace(/^(noem|nenne?|appelle)[ -]+((het|dit|das|le) (spel|spiel|jeu)|het|es|le|la|spiel)\b/i, 'call it').replace(/^llamalo\b/i, 'call it'); }
  function hear(text, only) {
    var raw = choices.plain(text).trim(), m = NAMING.exec(raw), head = m ? raw.slice(0, m.index) : raw, was = m ? raw.slice(m.index) : '', tail = named(was);
    var words = cut(head).map(function (w) { return w.trim(); }), other = !only && english(words), out = other ? tidy(other.join(' ')).replace(LIKE, 'he ').split(' ') : only && strange(words) ? words : words.map(mend);
    return out.join(' ') === words.join(' ') && tail === was ? null : (out.join(' ') + ' ' + tail).trim() || null;
  }

  // --- the dice ------------------------------------------------------------------------------------------------------------------------------
  // Main and second colour that look good together, and moods for them.
  var PAIRS = ['red gold', 'sky snow', 'leaf sand', 'lilac rose', 'night gold', 'coal red', 'snow sky', 'orange sea', 'sea sand', 'rose snow', 'gold night', 'leaf orange', 'lilac gold', 'snow red', 'sky orange'];
  function surprise(now, dice) {
    var one = function (l) { return l[Math.min(Math.floor((dice || Math.random)() * l.length), l.length - 1)]; }, other = function (l, not) { return one(l.filter(function (x) { return x !== not; })); };
    var look = other(Object.keys(all.heroes), now.hero.look), pair = one(PAIRS).split(' '), time = other(Object.keys(all.times), now.world.time), mood = other(Object.keys(all.moods), now.world.mood), tune = one(Object.keys(all.tunes).filter(function (t) { return t !== 'none'; }));
    return { changes: { hero: { look: look, main: pair[0], second: pair[1] }, world: { time: time, mood: mood }, sound: { tune: tune } }, says: 'Ta-da! ' + all.heroes[look].name + ' in ' + all.colours[pair[0]].name.toLowerCase() + ' and ' + all.colours[pair[1]].name.toLowerCase() + ', ' + all.moods[mood].name.toLowerCase() + ', ' + all.times[time].name.toLowerCase() + '.', offers: [{ label: 'Again', act: 'surprise' }, { label: 'Undo', act: 'undo' }], pose: 'cheer' };
  }

  Remi.words = { answer: answer, place: place, question: question, unknown: UNKNOWN, near: near, does: DOES, hear: hear, quick: quick, abroad: abroad, surprise: surprise, all: NEAR.concat(HAS).map(function (n) { return n[2] || []; }).concat([HELP, UNKNOWN.offers]), roofs: ROOFS.map(function (n) { return n[2]; }), halls: HALLS.map(function (n) { return n[2]; }).concat([MILD]) };
  if (node) module.exports = Remi.words;
})(typeof globalThis !== 'undefined' ? globalThis : this);
