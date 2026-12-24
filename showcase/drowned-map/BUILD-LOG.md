# Build log
Newest on top. What is built, what is weak, what was not checked.

## Where we are
| Step (GAME.md) | State |
|---|---|
| Book: game, stories 1 and 2, order for Ghost Code | written, not played yet: every minute is a guess on paper |
| 1 Remi, figure and moves | painted and moving: all moves of story 1 stand in `art/remi/MOVES.md`, worn by `scripts/remi_hero.gd` with the list `data/hero.json`. Tests watch all moves, all pairs of moves and slopes: the pencil never over his open face, no sudden turn of pencil or body, blows meet with the point, palms on the edge, belly on the wall. Looked at in films by noon, evening and night, also in a fight against the nibblers of this game. Not played by a person yet, no sounds. Still weak: when he listens, his hand stands beside his head and not at it; the X of the cross out lies at the far edge of a foe that stands near; out of an air row his hands pass close before his face; braking, his scarf does not swing past him; talking has no words yet; the great fish that catches him does not exist |
| 2 The first ten minutes | joined and playable from the title to the first lamp, as a project and in the browser. Not played by a person yet. See the next part |
| 3 Foes and bosses of story 1 | open |
| 4 The rest of story 1 | open |
| 5 Story 2 | open |
| 6 The card on the Remi page | open |
| 7 Trying out the hand-over | open |

## Step 2, the first ten minutes (24 December 2026, second round)
Built with the kits and with Remi as they were in commit cee3a50, before the work on the duel (block, repel, balance) began. That is not in here.

**What is there:** title, settings, saves; the Landing from noon into the evening with three pencils, Dorrit's nets and the lamps that go out; mown field with a straw man to hit, willow bank with apples, broken lamp with Mote, a wide ditch with whirligig, chest and scarf, ferry post with the first lamp. Eight fights with nibblers in three sizes, flitters in two and the old one. Four shavings of Odo's map to find. Own tunes, noises and voices. Keys, controller, thumbs.

**Mended after the first judge** (each has a test in `test_map_fair`, played with the fades on, or in `test_map_help`)
- After a fall he woke with 1 of 100 health. Now with all of it. No test saw it, because they all skipped the fade.
- He woke at the far door of the room and was dragged through it. Now he stands inside the fight he fell in, it growls first, and nobody bites for 90 steps.
- A key held down threw him to and fro between two rooms. He walks in by himself, and the key counts again when it was let go.
- The end of the landing was a trap of water. A rope closes the ferry steps, water in the landing costs nothing, and he goes into the dark with all his health.
- Hints never came to somebody who strikes all the time, and pointed the wrong way. Now after 20 seconds in any case, with left or right; from the second one an arrow at the edge says where and who.
- The apples could be run past. A net closes the way until they have fallen; after three tries one leap is enough.
- Too even: three seconds of growling and moving grass between two waves, a straw man, a fifth fight at the willow bank, the shavings of the map.
- The ditch is wide enough to hang at the pencil for two seconds and more. The flitters fly into the rotor one after the other and burst.
- Quitting while somebody speaks: the talk comes again, nothing is given twice.
- With very large letters the slip at the top lies under the pencil, not on it.
- The map is Odo's drawing with our way in pencil, the lamps that burn, and his head where he is. The shavings lie in its hole.
- Mote shoots out of the broken lamp, knocks against Old Cedar and sits down on his point.
- Thumb buttons and the bars beside the picture are paper. The light of the first lamp has no rings any more.
- Found on the way: a long wave stood partly outside its fight or in the water.

**Numbers** (bots with real keys, from the title to the lamp)
| Bot | Minutes | Best chain | Health lost | Baths | Falls down |
|---|---|---|---|---|---|
| good, talks pressed away | 4.2 | 59 | 57 | 4 | 0 |
| good, reads at 190 words a minute, with fades | 6.2 | 56 | 36 | 0 | 0 |
| clumsy, reads, with fades | 5.9 | 48 | 51 | 4 | 0 |
| timid, reads, with fades | 7.4 | 32 | 271 | 4 | 2 |

The goal is eight to ten minutes for a person. A bot never looks around, never tries things and takes three of the four shavings at once; that a person needs eight is a guess, not a measurement.

**Weak**
- Still short: see above. The second flight over the ditch from high up is not built; an old boat half way with a shaving of the map on its oar is there instead.
- Picture memory: not measured after the mending.
- Web build: not made anew after the mending; the last one is from before the first judge.
- Damage numbers are drawn by kit combo and stay unchanged: more than four can stand there at once, plain.
- When Mote joins, the camera moves to the two of them but does not come nearer: the camera of the kit has one size.
- With very large letters the slip at the top touches the small line over the name of the room while both are there.
- Beaten foes lie in heaps, on slopes they sink into the grass a little.
- He hides the net with the bottle while he reads the letter.
- The same bot plays the same fight almost the same way: how it feels for hands is open.

**Not checked:** a person playing it; the sound by ear, also the seven new noises; a real phone, a real controller, a weak computer; the mended state in a browser, and its film to the end (stopped at the ditch, 5 of about 7 minutes). With the block and the repel all fights must be balanced anew.

## Remi's pictures for the duel (24 December 2026)
Guard, block, ten repels, sat down, on the weapon, off the head, the final stroke, with sparks of paper, graphite and gold. In `test_remi_duel` wood meets blade within 6 px and the pencil never crosses an eye or his mouth, in a picture or between two.

**Not done: one rule for pencil and head in ALL moves.** `PntFrogRule` keeps it in the duel and on the way home from it. Switched on everywhere (`PntFrogMoves.RULES_ALL`) it took most crossings away, but the pencil went through his thighs and his hands lagged: 59 checks of `test_remi_moves` and 46 of `test_remi_face` turned red, so it is off there. Outside the duel the pencil still crosses his face between two pictures in 448 pictures of 269 moves and pairs, as before. `test_remi_hands` holds these numbers so that they can only go down; its green is no proof of the rule.

## Two partners for the duel (24 December 2026)
Odo with his stick and the toll keeper with two lamps, in `scenes/duel_trial.tscn`: go left for practice, right for the duel. Up near Odo begins a lesson, R or the back button begins again at any time, after the end one press does. New words for `pnt_make`: weapon `pole` and `stick`, hat `roof`, mask `slot`, belt `coins`, plates `boards` (`tools/pictures/pnt_pole.py`).

**Mended on the way:** the keeper stood inside Remi after a stroke, now wood on wood pushes both apart; at 17 steps from blow to blow the second lamp was faster than our own rule of 18, now 19; from the balcony of the inn Remi repelled for half a minute out of reach, there is no balcony in this scene now, and only the first repel in a leap lifts him; pole and stick no longer go into the ground.

**Proof:** `test_duel_partners` (weapon meets pencil within 6 px, two lamps, lessons, beginning again), `test_duel_bots`, `test_duel_remi`. How it looks was judged from films.

**Weak:** the inn behind the keeper is bright and busy, he is read by his outline, less by his colours; close up the smear of the pencil stays long; in the step from guard to standing Remi's hands go before his face; `cmb_duel.gd` has more than 400 lines. **Not checked:** hands of a person, a phone, a controller, the sound by ear.

## The glitch in the music (24 December 2026)
Looked for with numbers, nobody has heard it yet: whoever mended this can not hear.
- **A hole at every turn of a tune.** The limiter hands its sound out 5 ms late and stood behind the cut: 5 ms of silence at each beginning, 5 ms lost at each end. In the ten minute film at 1:12.4. The hum of the whirligig had it twice a second. Now the quietest moment there has 49 % of the loudness before it or more, it was 13 % or less.
- **False tones under the fiddle.** Its saw had overtones above half the sample rate; they came back as tones of no note and slid against the vibrato, 20 to 26 dB under the note, now 88 or more. In the film of the duel from 0:06.8 to 0:20.3 and from 0:33.8 on: no turn of a tune lies in that film, so this is the first suspect there. `tools/bow_voice.gd` draws the same saw without them.
- **The quiet tune began at its first bar after each fight**, in the marsh once for not even two seconds. `goes_on` in `data/sounds.json`: it goes on where it was, softly.
- **Two repels rang beside the tune**: the third F sharp against F, the fifth B against B flat. The ladder is now D E G A C D.
Notes, instruments and loudness of the tunes are the same. Proof: `test_map_music`; with the old files 11 of its checks are red.

**Clean before already:** tempo and pitch in slow motion, volume steps, lost notes, the limiter of the game (under 1 dB, 0.1 s of the whole duel). **Not checked:** an ear, the web build (there the browser plays the sounds itself and the limiter of the game does not work).

## What the tools can already do (tried in `proof/arcade/games/reed_yard` and `reed_village`)
Combos, launcher, air row, whirl with marks, crowds, talk, jobs, bag, crafting, shop, map, saves, painted figures, painted places with hours and weather.

## Known to be missing for this game
- Remi himself: a frog's head, legs and feet, scarf, pencil.
- Moves that no kit has yet: tongue, sticky feet on walls in the painted style, a drawn line that carries, wiping out shots.
- The nibbler of the kit is green and looks like a toad: it gets another colour and another outline here.
- The exclamation mark, damage numbers and dust of kits combo, action and feel are plain shapes from the pixel style: this game draws its own.
- Characters are too bright at night. Snow falls but does not lie. The blurred plants near the eye look like smudges on dark earth.
- Fifteen painted places would be too big for one copy of the studio (40 MB): pictures that a command can paint again are left out of such a copy, see `.gitattributes`.

## Names, searched on 24 December 2026
"Remi and the Drowned Map", "The Drowned Map", "Reedwake": no game with these names was found by a web search. That is no legal check. Other games with frogs exist (Frogsong, Frogbound, Oh Frog, Frogatto): we take nothing from them.

## To mend in the studio before big pictures go in (found 24 December 2026)
- A copy of the studio as one file is 45 MB, at most 40 are allowed (`design/source/archive.test.js` is red). Not by a higher limit: what a command makes anew from the text beside it (example places, example cast, the band tune), and the sounds of the two older example games, can stay out of the copy.
- `tools/pictures/pnt_person.py` has more than 400 lines (`design/source/pictures.test.js` is red): split it when nobody works in it.
