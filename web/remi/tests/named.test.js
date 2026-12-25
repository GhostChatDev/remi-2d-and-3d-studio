// What somebody names in a wish is found again in what changed, or the wish is not understood whole (page/named.js). Every line: the wish, which way the box "Build" sends it, and exactly what the line below the game changes with it.
//   free: Remi does it for nothing, and all of it. answer: he says something, nothing changes, nobody is paid. big: Ghost Code. ask: not all of it was understood, so somebody may be asked.
// REMI_PAGE=<folder of a page> runs the same lines against another page, to see what it did before.
'use strict';
const test = require('node:test'), assert = require('node:assert'), path = require('node:path');
const P = process.env.REMI_PAGE || path.join(__dirname, '../page'), page = (f) => require(path.join(P, f)), C = page('choices.js'), X = page('exact.js'), wish = page('wish.js'), H = page('helper.js');
const first = C.first(), run = C.change(first, { kind: 'endless-run' }), gun = C.change(first, { kind: 'run-shoot' }), night = C.change(first, { world: { time: 'night' } }), game = (k) => ({ run: run, gun: gun, night: night })[k] || first;
H.begin({ now: () => first, change: C.change });
const lines = (was, now) => X.lines(was, now).join('; ');

const SAID = {
  // the room of the first game
  room: [
    // the thing that is too loud or too hard has a name in the other language too: only that dial moves
    ['die Ger\u00e4usche sind zu laut', 'free', 'Sounds 8 to 6'], ['Ger\u00e4usche leiser', 'free', 'Sounds 8 to 6'], ['die T\u00f6ne sind zu leise', 'free', 'Sounds 8 to 10'], ['Musik aus, Ger\u00e4usche an', 'free', 'Tune: No tune'],
    ['de geluiden zijn te hard', 'free', 'Sounds 8 to 6'], ['les sons sont trop forts', 'free', 'Sounds 8 to 6'], ['los sonidos est\u00e1n muy altos', 'free', 'Sounds 8 to 6'],
    ['das Spiel ist zu schwer', 'free', 'Foes 1 to 0'], ['das Spiel ist schwer', 'free', 'Foes 1 to 0'], ["les ennemis sont trop forts", 'ask', ''], ['mach das Spiel leichter', 'free', 'Foes 1 to 0'], ['spiel als Ritter', 'free', 'Remi to Tin'], ['das Spiel ist zu schwierig', 'free', 'Foes 1 to 0'], ['das Spiel ist zu leicht', 'free', 'Foes 1 to 3'], ['het spel is te moeilijk', 'free', 'Foes 1 to 0'],
    ["la musique n'est pas assez forte", 'free', 'Music 6 to 8'], ["la musique n'est pas si forte", 'free', 'Music 6 to 4'], ["il n'est pas assez rapide", 'free', 'Speed 50 to 70'],
    ['call it Emma make it pink', 'part', 'Name: Emma'], ['call it Emma make it glitter', 'part', 'Name: Emma'], ['call it Make It Pink', 'free', 'Name: Make It Pink'],
    ['more jump less speed', 'free', 'Jump 50 to 70; Speed 50 to 30'], ['less jump, more speed', 'free', 'Jump 50 to 30; Speed 50 to 70'],
    ['moar jump less speeed', 'free', 'Jump 50 to 70; Speed 50 to 30'], ['higher jumps lower speed', 'free', 'Jump 50 to 70; Speed 50 to 30'],
    ['jump higher run faster', 'free', 'Jump 50 to 70; Speed 50 to 70'], ['run slower jump higher', 'free', 'Jump 50 to 70; Speed 50 to 30'],
    ['shake less hit harder', 'free', 'Weight of a blow 50 to 70; Shake 50 to 30'], ['less music more sounds', 'free', 'Music 6 to 4; Sounds 8 to 10'],
    ['music louder, everything else quieter', 'free', 'Music 6 to 8; Sounds 8 to 6'], ['no sounds but music', 'free', 'Sounds 8 to 0'], ['jump 80 speed 20', 'free', 'Jump 50 to 80; Speed 50 to 20'],
    ['jump 80 speed 20 shake 0', 'free', 'Jump 50 to 80; Speed 50 to 20; Shake 50 to 0'], ['speed 40 60', 'part', 'Speed 50 to 40'], ['night 5', 'part', 'Morning to Night'],
    ['3 foes 5 coins', 'free', 'Foes 1 to 3; Coins 10 to 5'], ['five coins two foes', 'free', 'Foes 1 to 2; Coins 10 to 5'],
    ['3 foes 3 coins 3 spikes', 'free', 'Foes 1 to 3; Coins 10 to 3; Spikes 0 to 3'], ['foes=0;coins=20', 'free', 'Foes 1 to 0; Coins 10 to 20'], ['speed*2', 'free', 'Speed 50 to 100'],
    ['no foes no coins', 'free', 'Foes 1 to 0; Coins 10 to 0'], ['no foes and spikes', 'free', 'Foes 1 to 0'], ['no coins and foes', 'free', 'Foes 1 to 0; Coins 10 to 0'],
    ['less foes and coins', 'free', 'Foes 1 to 0; Coins 10 to 4'], ['more foes and coins', 'free', 'Foes 1 to 3; Coins 10 to 16'],
    ['remove the foes and the coins', 'free', 'Foes 1 to 0; Coins 10 to 0'], ['double the foes and coins', 'free', 'Foes 1 to 2; Coins 10 to 20'],
    ['one more foe and coin', 'free', 'Foes 1 to 2; Coins 10 to 11'], ['2 more foes and 3 more coins', 'free', 'Foes 1 to 3; Coins 10 to 13'],
    ['no foes or coins', 'free', 'Foes 1 to 0; Coins 10 to 0'], ['less coins but more foes', 'free', 'Foes 1 to 3; Coins 10 to 4'], ['too few coins', 'free', 'Coins 10 to 16'],
    ['to few coins', 'free', 'Coins 10 to 16'], ['not enough foes', 'free', 'Foes 1 to 3'], ['too many foes', 'free', 'Foes 1 to 0'], ['way too many coins', 'free', 'Coins 10 to 4'],
    ['few coins', 'ask', ''], ['only coins', 'ask', ''], ['only 3 coins', 'free', 'Coins 10 to 3'], ['coins at the start', 'ask', ''], ['five foes at the light', 'part', 'Foes 1 to 5'],
    ['delete the foe by the light', 'part', 'Foes 1 to 0'], ['more coins near the start', 'part', 'Coins 10 to 16'], ['more foes on the left', 'part', 'Foes 1 to 3'],
    ['3 coins on the bridge', 'ask', ''], ['foes behind the light', 'ask', ''], ['coins that run away', 'ask', ''], ['a foe that shoots', 'big', ''], ['more foes than coins', 'part', 'Foes 1 to 3'],
    ['as many coins as foes', 'ask', ''], ['red frog blue apron', 'free', 'Skin: red now; Apron and pencil: sky blue now'],
    ['red coat blue scarf', 'free', 'Skin: red now; Apron and pencil: sky blue now'], ['frog red apron blue', 'free', 'Skin: red now; Apron and pencil: sky blue now'],
    ['blue froggy red skarf', 'free', 'Skin: sky blue now; Apron and pencil: red now'], ['green frog green apron', 'free', 'Skin: leaf green now; Apron and pencil: leaf green now'],
    ['a red and blue frog', 'part', 'Skin: sky blue now'], ['make him red and blue', 'part', 'Skin: red now'], ['a red light and a green frog', 'part', 'Skin: leaf green now'],
    ['blue light at night', 'part', 'Morning to Night'], ['make it darker but not night', 'free', 'Morning to Evening'], ['dark but not night', 'free', 'Morning to Evening'],
    ['brighter but not noon', 'answer', ''], ['night but no mist', 'part', 'Morning to Night'], ['make it night and make it day', 'part', 'Morning to Noon'], ['night and day', 'part', 'Morning to Noon'],
    ['not night but evening', 'free', 'Morning to Evening'], ['make it night then day', 'part', 'Morning to Noon'], ['the foes should hit harder', 'big', ''],
    ['the hero should hit harder and the foes less', 'part', 'Weight of a blow 50 to 70'], ['hit the foes harder', 'free', 'Weight of a blow 50 to 70'], ['slower foes', 'big', ''],
    ['slow jump', 'ask', ''], ['box jump', 'ask', ''], ['jump on foes', 'ask', ''], ['i want to kill foes', 'answer', ''], ['kill the foes', 'free', 'Foes 1 to 0'],
    ['no jump', 'free', 'Jump 50 to 0'], ['stop jumping', 'free', 'Jump 50 to 0'], ['stop jumping so high', 'free', 'Jump 50 to 30'], ['he shouldn\'t jump', 'answer', ''],
    ['he shouldnt run so fast', 'free', 'Speed 50 to 30'], ['SUPER FAST pls', 'free', 'Speed 50 to 85'], ['super high jump', 'free', 'Jump 50 to 85'], ['mega jump', 'free', 'Jump 50 to 85'],
    ['super easy', 'free', 'Foes 1 to 0'], ['stop shaking', 'free', 'Shake 50 to 0'], ['stop the music', 'free', 'Tune: No tune'], ['mute', 'free', 'Tune: No tune; Sounds 8 to 0'],
    ['mute the sounds', 'free', 'Sounds 8 to 0'], ['music only', 'free', 'Sounds 8 to 0'], ['silence', 'free', 'Tune: No tune; Sounds 8 to 0'], ['i hate this musik', 'free', 'Tune: Moonlit pond'],
    ['no noise', 'free', 'Sounds 8 to 0'], ['coin sound like a bell and louder', 'part', 'Sound: Coin'], ['hello', 'answer', ''], ['hi remi', 'answer', ''], ['thanks!', 'answer', ''],
    ['thx remi', 'answer', ''], ['ok', 'answer', ''], ['lol', 'answer', ''], ['yes please', 'answer', ''], ['you are great', 'answer', ''], ['...', 'answer', ''], ['help', 'answer', ''],
    ['reset', 'answer', ''], ['start over', 'answer', ''], ['good night', 'answer', ''], ['hello can you make it night', 'free', 'Morning to Night'],
    ['hey remi make it night please thank you so much', 'free', 'Morning to Night'], ['make it night thx', 'free', 'Morning to Night'], ['thanks, make it night', 'free', 'Morning to Night'],
    ['nice, now faster', 'free', 'Speed 50 to 70'], ['make it easier for a 4 year old', 'free', 'Foes 1 to 0'], ['easy for my little brother', 'free', 'Foes 1 to 0'],
    ['for my 6 year old son: no foes', 'free', 'Foes 1 to 0'], ['she is 4, make it slower', 'free', 'Speed 50 to 30'], ['call it Emma and make it pink', 'part', 'Name: Emma'],
    ['call it Emma and make it night', 'free', 'Name: Emma; Morning to Night'], ['call it Zoe and make it glitter', 'part', 'Name: Zoe'],
    ['call it Emma make it night', 'free', 'Name: Emma; Morning to Night'], ['call it Zoe please', 'free', 'Name: Zoe'], ['call it Zoe thanks', 'free', 'Name: Zoe'],
    ['call it Thanks', 'free', 'Name: Thanks'], ['call it Night and Day', 'free', 'Name: Night and Day'],
    ['call it "Max and Moritz" and make it night', 'free', 'Name: Max and Moritz; Morning to Night'], ['make him green and call him Bob', 'free', 'Skin: leaf green now'],
    ['call him Bob and remove the foes', 'free', 'Foes 1 to 0'], ['from night to day', 'free', 'Morning to Noon'], ['half the coins', 'free', 'Coins 10 to 5'], ['dig a hole here', 'ask', ''],
    ['put 3 coins at the start', 'part', 'Coins 10 to 13'], ['super fast and super high jump', 'free', 'Jump 50 to 85; Speed 50 to 85'],
    ['please make it night and take away all the spikes', 'free', 'Morning to Night'], ['no spikes less coins and call it Moss', 'free', 'Name: Moss; Coins 10 to 4'],
    ['hte wrold purple', 'free', 'Mist to Lilac'], ['coins coins coins', 'free', 'Coins 10 to 16'],
    ['silver armour', 'part', 'Skin: snow now'], ['make his feather gold', 'part', 'Apron and pencil: gold now'], ['a knight in red armour', 'free', 'Remi to Tin; Armour: red now'],
    ['foes and coins less', 'free', 'Foes 1 to 0; Coins 10 to 4'], ['coins more foes less', 'free', 'Foes 1 to 0; Coins 10 to 16'], ['faster music slower hero', 'free', 'Speed 50 to 30'],
    ['music without sounds', 'free', 'Sounds 8 to 0'], ['foes every 10 blocks', 'ask', ''], ['2 jumps', 'ask', ''], ['20 jump', 'free', 'Jump 50 to 20'], ['jump twice', 'ask', ''], ['jump twice as high', 'free', 'Jump 50 to 100'], ['slower hero and foes', 'free', 'Speed 50 to 30'],
    ['remove 3 coins and a foe', 'free', 'Foes 1 to 0; Coins 10 to 7'], ['music quieter and slower', 'free', 'Tune: Moonlit pond; Music 6 to 4'], ['more foes less often', 'ask', ''], ['dark hero', 'ask', ''], ['hard jump', 'ask', ''],
    ['foes -1', 'free', 'Foes 1 to 0'], ['coins -3', 'free', 'Coins 10 to 7'], ['coins - 3', 'free', 'Coins 10 to 7'], ['coins +3', 'free', 'Coins 10 to 13'], ['plus 2 coins', 'free', 'Coins 10 to 12'], ['coins minus 3', 'free', 'Coins 10 to 7'], ['3 coins plus 2 foes', 'free', 'Foes 1 to 2; Coins 10 to 3'], ['foes +1 coins -3', 'free', 'Foes 1 to 2; Coins 10 to 7'], ['spikes -2', 'answer', ''], ['jump -10', 'free', 'Jump 50 to 40'],
    ['sounds off music on', 'free', 'Sounds 8 to 0'], ['music on sound off', 'free', 'Sounds 8 to 0'], ['sound off music on', 'free', 'Sounds 8 to 0'], ['music off sounds on', 'free', 'Tune: No tune'], ['turn off the sounds turn on the music', 'free', 'Sounds 8 to 0'], ['shake off music off', 'free', 'Shake 50 to 0; Tune: No tune'],
    ['not many coins', 'free', 'Coins 10 to 4'], ['not that many coins', 'free', 'Coins 10 to 4'], ['not so many coins', 'free', 'Coins 10 to 4'], ["don't put so many coins", 'free', 'Coins 10 to 4'], ['not much shaking', 'free', 'Shake 50 to 30'],
    ['too high', 'free', 'Jump 50 to 30'], ['the music is too low', 'free', 'Music 6 to 8'], ['the music is too high', 'free', 'Music 6 to 4'],
    ['call it Emma and pink frog', 'free', 'Name: Emma; Skin: rose now'], ['call it Luna and faster', 'free', 'Name: Luna; Speed 50 to 70'], ['call it Emma with more coins', 'free', 'Name: Emma; Coins 10 to 16'], ['call it emma, pink', 'part', 'Name: emma'], ['call it Emma, night', 'free', 'Name: Emma; Morning to Night'],
    ['the name is Froggy and he is blue', 'free', 'Name: Froggy; Skin: sky blue now'], ['call it Red Frog and Blue Bird', 'free', 'Name: Red Frog and Blue Bird'], ['call it night and day', 'free', 'Name: night and day'], ['call it Emma, please', 'free', 'Name: Emma'], ['call it Faster and faster', 'free', 'Name: Faster and faster'], ['call it salt and pepper', 'free', 'Name: salt and pepper'], ['call it jump and run', 'free', 'Name: jump and run'],
    ['call it the frog and the witch', 'free', 'Name: the frog and the witch'], ['call it red, white and blue', 'free', 'Name: red, white and blue'], ['call it The Knight with no Fear', 'free', 'Name: The Knight with no Fear'], ['call it frog and monster', 'free', 'Name: frog and monster'],
    ['knight at night', 'free', 'Remi to Tin; Morning to Night'], ['night witch', 'free', 'Remi to Nettle; Morning to Night'], ['witch in the mist', 'free', 'Remi to Nettle'], ['make it night remi', 'free', 'Morning to Night'], ['red night', 'part', 'Morning to Night'],
    ['20% more coins', 'part', 'Coins 10 to 16'], ['apron skin red', 'ask', ''], ['remove the foes add 5 coins', 'free', 'Foes 1 to 0; Coins 10 to 15'], ['it is too dark and too hard', 'free', 'Morning to Noon; Foes 1 to 0']
  ],
  // the same room in Dutch
  nl: [
    ['meer springen minder snelheid', 'free', 'Jump 50 to 70; Speed 50 to 30'], ['minder vijanden en munten', 'free', 'Foes 1 to 0; Coins 10 to 4'], ['te weinig munten', 'free', 'Coins 10 to 16'],
    ['rode kikker blauwe schort', 'free', 'Skin: red now; Apron and pencil: sky blue now'], ['makkelijker voor mijn broertje', 'free', 'Foes 1 to 0'],
    ['3 vijanden bij het licht', 'part', 'Foes 1 to 3'], ['geef hem een rode sjaal en maak het nacht', 'free', 'Apron and pencil: red now; Morning to Night'], ['bedankt', 'answer', ''],
    ['de muziek is te hard', 'free', 'Music 6 to 4'], ['de muziek is te luid', 'free', 'Music 6 to 4'], ['de muziek is te zacht', 'free', 'Music 6 to 8'], ['muziek harder', 'free', 'Music 6 to 8'], ['noem het Emma en meer munten', 'free', 'Name: Emma; Coins 10 to 16'], ['niet zo veel munten', 'free', 'Coins 10 to 4']
  ],
  // in German
  de: [
    ['schneller laufen höher springen', 'free', 'Jump 50 to 70; Speed 50 to 70'], ['weniger Gegner mehr Münzen', 'free', 'Foes 1 to 0; Coins 10 to 16'],
    ['keine Gegner und Münzen', 'free', 'Foes 1 to 0; Coins 10 to 0'], ['zu wenige Münzen', 'free', 'Coins 10 to 16'], ['einen roten Schal bitte', 'free', 'Apron and pencil: red now'],
    ['danke schön', 'answer', ''], ['Musik aus', 'free', 'Tune: No tune'], ['einfacher für meinen Bruder', 'free', 'Foes 1 to 0'],
    ['die Musik ist zu laut', 'free', 'Music 6 to 4'], ['die Musik ist zu leise', 'free', 'Music 6 to 8'], ['zu laut', 'free', 'Music 6 to 4; Sounds 8 to 6'], ['es ist zu laut', 'free', 'Music 6 to 4; Sounds 8 to 6'], ['zu leise', 'free', 'Music 6 to 8; Sounds 8 to 10'],
    ['die Musik ist laut', 'free', 'Music 6 to 4'], ['Ton aus Musik an', 'free', 'Sounds 8 to 0'], ['Musik lauter', 'free', 'Music 6 to 8'], ['mach die Musik leise', 'free', 'Music 6 to 4'], ['er springt zu tief', 'free', 'Jump 50 to 70'], ['nenne es Emma und rosa Frosch', 'free', 'Name: Emma; Skin: rose now'], ['nicht genug Münzen', 'free', 'Coins 10 to 16'], ['nicht so viele Münzen', 'free', 'Coins 10 to 4'], ['nenne es Max und Moritz', 'free', 'Name: Max und Moritz'], ['er ist zu schwach', 'free', 'Weight of a blow 50 to 70']
  ],
  // in Spanish
  es: [
    ['más enemigos y monedas', 'free', 'Foes 1 to 3; Coins 10 to 16'], ['sin enemigos ni monedas', 'free', 'Foes 1 to 0; Coins 10 to 0'], ['que salte más alto', 'free', 'Jump 50 to 70'],
    ['una rana roja', 'free', 'Skin: red now'], ['quiero una bufanda azul', 'free', 'Apron and pencil: sky blue now'], ['gracias', 'answer', ''], ['más fácil para mi hermano', 'free', 'Foes 1 to 0'],
    ['la música está demasiado fuerte', 'free', 'Music 6 to 4'], ['la música es muy fuerte', 'free', 'Music 6 to 4'], ['la música es muy baja', 'free', 'Music 6 to 8'], ['demasiadas monedas', 'free', 'Coins 10 to 4'], ['música más fuerte', 'free', 'Music 6 to 8'], ['la música está demasiado baja', 'free', 'Music 6 to 8'], ['demasiado alto', 'free', 'Jump 50 to 30']
  ],
  // in French
  fr: [
    ['plus de pièces moins d\'ennemis', 'free', 'Foes 1 to 0; Coins 10 to 16'], ['moins de bruit', 'free', 'Sounds 8 to 6'], ['arrête la musique', 'free', 'Tune: No tune'],
    ['une écharpe bleue', 'free', 'Apron and pencil: sky blue now'], ['fais la nuit s\'il te plaît', 'free', 'Morning to Night'], ['merci beaucoup', 'answer', ''],
    ['saute plus haut', 'free', 'Jump 50 to 70'], ['plus facile pour mon frère', 'free', 'Foes 1 to 0'],
    ['pas assez de pièces', 'free', 'Coins 10 to 16'], ["trop d'ennemis", 'free', 'Foes 1 to 0'], ['pas si vite', 'free', 'Speed 50 to 30'], ['trop fort', 'free', 'Music 6 to 4; Sounds 8 to 6'], ['la musique est trop forte', 'free', 'Music 6 to 4'], ['la musique est trop basse', 'free', 'Music 6 to 8'], ['la musique moins fort', 'free', 'Music 6 to 4'], ['musique plus fort', 'free', 'Music 6 to 8'], ['il est trop fort', 'free', 'Weight of a blow 50 to 30'], ['il est trop faible', 'free', 'Weight of a blow 50 to 70']
  ],
  // the road of the endless run
  run: [
    ['easier', 'free', 'Foes 50 to 25; Spikes 50 to 25; Holes 50 to 25'], ['harder', 'free', 'Foes 50 to 75; Spikes 50 to 75; Holes 50 to 75'],
    ['too hard', 'free', 'Foes 50 to 25; Spikes 50 to 25; Holes 50 to 25'], ['too easy', 'free', 'Foes 50 to 75; Spikes 50 to 75; Holes 50 to 75'], ['too few boxes', 'free', 'Boxes 50 to 75'],
    ['too many holes', 'free', 'Holes 50 to 25'], ['not enough coins', 'free', 'Coins 50 to 75'], ['no holes and spikes', 'free', 'Spikes 50 to 0; Holes 50 to 0'],
    ['less foes and boxes', 'free', 'Foes 50 to 25; Boxes 50 to 25'], ['less holes more boxes', 'free', 'Boxes 50 to 75; Holes 50 to 25'], ['half the foes', 'free', 'Foes 50 to 25'],
    ['coins 80 foes 20', 'free', 'Foes 50 to 20; Coins 50 to 80'], ['20 foes', 'answer', ''], ['3 foes', 'answer', ''], ['faster and 3 coins', 'part', 'Speed 50 to 70'],
    ['slower and easier', 'free', 'Foes 50 to 25; Spikes 50 to 25; Holes 50 to 25; Speed 50 to 30'], ['back to a room and 3 foes', 'free', 'Kind of game: Find the light'],
    ['more jump less speed', 'free', 'Jump 50 to 70; Speed 50 to 30'], ['coins on the boxes', 'ask', ''], ['bigger holes', 'ask', ''],
    ['foes and holes less', 'free', 'Foes 50 to 25; Holes 50 to 25'], ['no more than 3 foes', 'answer', ''], ['10 coins', 'answer', ''], ['holes 0', 'free', 'Holes 50 to 0'],
    ['not many coins', 'free', 'Coins 50 to 25'], ['not a lot of coins', 'free', 'Coins 50 to 25'], ['a few more coins', 'free', 'Coins 50 to 75'], ['too few coins', 'free', 'Coins 50 to 75'], ['not that many spikes', 'free', 'Spikes 50 to 25'], ['not so many holes', 'free', 'Holes 50 to 25'], ['not so many foes', 'free', 'Foes 50 to 25'], ['way too many holes', 'free', 'Holes 50 to 0'], ['coins -10', 'free', 'Coins 50 to 40'], ['foes +20', 'free', 'Foes 50 to 70'], ['call it Luna and faster', 'free', 'Name: Luna; Speed 50 to 70']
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
    ['no recoil and sparks', 'part', 'Kick of the gun 50 to 0'], ['more jump less recoil', 'free', 'Kick of the gun 50 to 30; Jump 50 to 70'],
    ['no foes', 'free', 'Foes 3 to 0; Flyers 2 to 0; Stoves 1 to 0'], ['kill all enemies', 'free', 'Foes 3 to 0; Flyers 2 to 0; Stoves 1 to 0'],
    ['no enemies only boss', 'free', 'Foes 3 to 0; Flyers 2 to 0; Stoves 1 to 0'], ['only the boss', 'free', 'Foes 3 to 0; Flyers 2 to 0; Stoves 1 to 0'], ['only foes', 'ask', ''],
    ['no flyers and stoves', 'free', 'Flyers 2 to 0; Stoves 1 to 0'], ['less foes and flyers', 'free', 'Foes 3 to 1; Flyers 2 to 1'], ['3 flyers 2 stoves', 'free', 'Flyers 2 to 3; Stoves 1 to 2'],
    ['boss before the light', 'ask', ''], ['no boss', 'free', 'The big one: gone'], ['louder gun', 'answer', ''], ['quieter shots', 'answer', ''], ['red gun', 'ask', ''],
    ['their sparks slower', 'free', 'Speed of their sparks 50 to 30'], ['speed of the sparks 80', 'free', 'Speed of their sparks 50 to 80'], ['boss power 20', 'free', 'The big one 50 to 20'],
    ['all foes gone', 'ask', ''],
    ['they shoot too fast', 'free', 'Speed of their sparks 50 to 30'], ['shoot higher', 'ask', ''], ['foes 3 flyers 0 stoves 0', 'free', 'Flyers 2 to 0; Stoves 1 to 0'], ['no foes and no boss', 'free', 'Foes 3 to 0; Flyers 2 to 0; Stoves 1 to 0; The big one: gone'],
    ['stronger gun less recoil', 'free', 'Weight of a shot 50 to 70; Kick of the gun 50 to 30'], ['only 2 flyers', 'answer', ''], ['no kick', 'free', 'Kick of the gun 50 to 0'], ['shoot less often', 'free', 'How fast he shoots 50 to 30'],
    ...['no foes at all', 'foes 0', 'foes = 0', '0 foes', 'zero foes', 'no more foes', 'no monsters at all please', 'without any enemies', 'kill every foe', 'remove all the bad guys please', 'i want no enemies', 'no foes at all in the game'].map((t) => [t, 'free', 'Foes 3 to 0; Flyers 2 to 0; Stoves 1 to 0']),
    ['no kettles', 'free', 'Foes 3 to 0'], ['remove the kettles', 'free', 'Foes 3 to 0'], ['one foe less', 'free', 'Foes 3 to 2'], ['no foes at all but keep the flyers', 'free', 'Foes 3 to 0; Stoves 1 to 0'], ['flyers -1', 'free', 'Flyers 2 to 1'], ['stoves +1', 'free', 'Stoves 1 to 2'], ['no more than 3 foes', 'answer', '']
  ],
  // when it is night already: what else was named is still looked for
  night: [
    ['knight at night', 'free', 'Remi to Tin'], ['witch at night', 'free', 'Remi to Nettle'], ['night witch', 'free', 'Remi to Nettle'], ['night, blue frog', 'free', 'Skin: sky blue now'], ['red night', 'ask', ''], ['frog at night', 'answer', ''], ['make it night', 'answer', ''], ['make it night remi', 'answer', '']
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

// "Too loud" said in five languages, about every pair of words that he has a dial for: the dial goes the other way, or nothing goes at all.
test('too much of something is never answered with more of it', () => {
  const TOO = { en: 'too', de: 'zu', nl: 'te', fr: 'trop', es: 'demasiado' }, bad = [], did = {};
  const PAIRS = [
    [(g) => g.sound.music, 'loud', 'quiet', 'laut', 'leise', 'luid hard', 'zacht stil', 'fort forte', 'doucement', 'fuerte alta', 'baja'], [(g) => ({ night: 0, evening: 1, noon: 3 })[g.world.time], 'bright', 'dark', 'hell', 'dunkel', 'licht', 'donker', 'clair', 'sombre', 'claro', 'oscuro'],
    [(g) => X_(g), 'hard difficult', 'easy', 'schwer schwierig', 'leicht einfach', 'moeilijk', 'makkelijk', 'difficile', 'facile', 'dificil', 'facil'], [(g) => g.feel.speed, 'fast quick', 'slow', 'schnell', 'langsam', 'snel', 'langzaam traag', 'rapide vite', 'lent', 'rapido', 'lento'],
    [(g) => g.feel.jump, 'high', 'low', 'hoch', 'tief niedrig', 'hoog', 'laag', 'haut', 'bas', 'alto', 'bajo'], [(g) => g.feel.blow, 'strong', 'weak', 'stark', 'schwach', 'sterk', 'zwak', 'fort', 'faible', 'fuerte', 'debil']];
  const X_ = (g) => page('room.js').count(g.room, 'f'), more = wish('2 more foes', first).changes.room;
  const SAY = [{ en: 'the music is # @', de: 'die Musik ist # @', nl: 'de muziek is # @', fr: 'la musique est # @', es: 'la musica esta # @' }, null, null, { en: 'he is # @', de: 'er ist # @', nl: 'hij is # @', fr: 'il est # @', es: 'es # @' }, { en: 'he jumps # @', de: 'er springt # @', nl: 'hij springt # @', fr: 'il saute # @', es: 'salta # @' }, { en: 'he is # @', de: 'er ist # @', nl: 'hij is # @', fr: 'il est # @', es: 'es # @' }];
  PAIRS.forEach((p, n) => Object.keys(TOO).forEach((l, i) => [p[1 + i * 2], p[2 + i * 2]].forEach((words, low) => words.split(' ').filter(Boolean).forEach((w) => {
    const text = SAY[n] ? SAY[n][l].replace('#', TOO[l]).replace('@', w) : TOO[l] + ' ' + w, now = C.change(first, { world: { time: low ? 'night' : 'noon' }, room: more }), a = wish(text, now, {}), to = C.change(now, a.changes), by = Number(p[0](to)) - Number(p[0](now));
    if (low ? by < 0 : by > 0) bad.push(text + ': ' + a.says); if (by) did[n + l + low] = true; else if (lines(now, to)) bad.push(text + ': something else, ' + lines(now, to)); if (/too \w+er\b/.test(a.says)) bad.push(a.says);
  }))));
  assert.deepStrictEqual(bad, []); assert.ok(Object.keys(did).length === 60, Object.keys(did).length + ' of 60 are done, not only left alone: ' + PAIRS.flatMap((_, n) => Object.keys(TOO).flatMap((l) => [0, 1].map((k) => n + l + k))).filter((k) => !did[k]));
});

test('less never makes more, whoever wrote the rule', () => {
  const N = page('named.js'), HOW = { time: () => null, ink: () => null, air: () => null, inks: /(?!)/g }, wrong = (t, parts) => N.left(t, first, C.change(first, parts), HOW).wrong, more = { room: wish('2 more foes', first).changes.room }, less = { room: wish('no foes', first).changes.room };
  for (const t of ['less foes', 'foes -1', 'too many foes', 'not that many foes', 'no foes', 'no more foes', 'foes off']) { assert.strictEqual(wrong(t, more), true, t); assert.strictEqual(wrong(t, less), false, t); }
  for (const t of ['more foes', 'foes +1', 'too few foes', 'not enough foes']) { assert.strictEqual(wrong(t, less), true, t); assert.strictEqual(wrong(t, more), false, t); }
  for (const t of ['music too loud', 'music less loud', 'more quiet music', 'music not so loud']) { assert.strictEqual(wrong(t, { sound: { music: 9 } }), true, t); assert.strictEqual(wrong(t, { sound: { music: 2 } }), false, t); }
  for (const t of ['music too quiet', 'music not loud enough', 'less quiet music']) { assert.strictEqual(wrong(t, { sound: { music: 2 } }), true, t); assert.strictEqual(wrong(t, { sound: { music: 9 } }), false, t); }
  assert.strictEqual(wrong('no more than 3 foes', more), false); assert.strictEqual(wrong('no more than 3 foes', less), false);
});

test('there are enough of them', () => { const all = Object.values(SAID).flat(); assert.ok(new Set(all.map((l) => l[0])).size >= 120, String(all.length)); });

test('he says nothing about what did not change', () => {
  const says = (t, now = first) => wish(t, now, {}).says;
  assert.doesNotMatch(says('make it night and make it day'), /Night it is/); assert.match(says('make it night and make it day'), /High noon it is\. Both at once I can not\./);
  for (const t of ['20 foes', '3 foes', 'faster and 3 coins']) assert.doesNotMatch(says(t, run), /That (makes|leaves)|where there was room/, t);
  assert.doesNotMatch(says('coins that run away'), /Quick feet/); assert.doesNotMatch(says('jump on foes'), /jumps higher/); assert.doesNotMatch(says('the hero should hit harder and the foes less'), /foes are gone/);
  assert.match(says('five foes at the light'), /That makes 5 foes\. "at the light" I can not choose\. In Room you put things where you like\./);
  assert.match(says('no foes', gun), /All foes are gone\. Only the big one still sleeps/); assert.match(says('no noise'), /The tune plays on/);
  assert.match(says('no kettles', gun), /^All kettles are gone\. Flyers and stoves stay\.$/); assert.match(says('no foes at all', gun), /^All foes are gone\. Only the big one still sleeps/); assert.match(says('foes 0', C.change(gun, wish('no flyers and stoves', gun).changes)), /^All foes are gone\./);
  assert.match(says('red night', night), /Night already\..*"red" I don't know what to do/); assert.doesNotMatch(says('sounds off music on'), /No tune/); assert.match(says('die Musik ist zu laut'), /^"the music is too loud": Quieter/);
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
