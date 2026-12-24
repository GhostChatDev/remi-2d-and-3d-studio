{
 "job": "\"Make me a game where a gardener with a big scythe cuts through paper insects in a glass house at night. It should feel like Dead Cells.\" I made the first playable step from the studio: a new game with its own hero, foe, room, tune and tests.",
 "did": "In order: AGENTS.md (5.9k characters); skill start-a-game (4.0k); `studio.gd -- list`; `handbook routes` and 01 \u00a79 (about 1.5k). After about 11,500 characters I ran `new side-action ../glasshouse \"Night Glasshouse\"` (113 s, CHECK: PASS).\nThen in the new game: its AGENTS.md (3.6k), game/data.gd (5.8k), hero_body.gd (6.8k), 01 \u00a71-10 (first 80 lines), hero-by-code (3.5k), foe_body.gd (4.9k), look-and-light (4.0k), room.gd, hero.gd and foe.gd (6.8k), 40 \u00a77 and 24 \u00a75, the shelf list, the head of drw_body.gd, foes-and-bosses and game-feel (8.4k), the heads of act_foe.gd, drw_ink.gd and drw_moves.gd, nearly all of the move library in drw_moves.gd (about 28k), act_feel.gd (preset lines) and kit/stage/places/wood.gd. By my estimate that is 110,000 to 130,000 characters before the first line of the hero stood. The skills were a small part of it; most was kit code.\nLater, when needed: 24 \u00a79 and \u00a71, stg_strokes, stg_bake, held_moon/hall.gd, rooms-and-levels, tests/bot.gd, test_play.gd and test_rules.gd, hud.gd, main.gd, fx_style.gd, fx_pieces.gd, stg_actor.gdshader, play-and-look, sound-and-music, tune.txt.",
 "result": "The game stands in /tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_a/glasshouse, two commits. The studio clone and /home/user/wt/skills are unchanged.\n\nWHAT IS THERE\n- Hero: a gardener with a straw hat, red coat, linen apron and green tapes that fly. Her scythe is as tall as she is. She has her own stand, first cut, third cut and great blow.\n- Foe: a mantis folded from paper, lit inside like a lantern. It opens its wings as a warning and falls into about 15 pieces when it is cut.\n- Room: a painted glass house with a moving moon and rays, iron ribs, palms and vines. The way is a loop: thorn ditch, climb, broken gallery, and back above the start to the last flower. The flower is visible in the first picture.\n- Tune: my own, 16 bars.\n- Papers: GAME-BRIEF.md and STYLE-LOCK.md.\n\nHOW I CHECKED\n- The last `studio check` before the commit: PASS, 71 tests, 108 s. One slow film test was not run by it.\n- test_rules: 91 checks green. The bot test: 17 checks green. My own test_glasshouse: 4 checks green.\n- The bot reaches the goal in about 13 s with 2 of 12 health left.\n- I filmed combo, run and final step by step and looked at the pictures. No faults were reported for the combo; the tool only hinted at a stiff rest pose for combo and final.\n\nCHANGE TO A SHIPPED TEST: in tests/test_rules.gd, `_again()` now sends all foes to the far end, as its comment \"without foes near\" promises. No check was removed, but it is an edit of a shipped test. I also cut the gallery four tiles shorter because of a hidden need of the same test.\n\nHONEST JUDGEMENT OF THE PICTURES\n- Good: she is found at once, and the scythe reads as a black shape. The third cut (green crescent, white flash, insect in pieces) is the moment that makes one want to do it again. It looks like this idea and not like the starter.\n- Weak: there is only one kind of insect, although the owner said \"insects\". The room is over in 13 to 30 seconds. There is no reward, no choice and no new run, so somebody who loves these games would try it two or three times and then ask for more.\n- Smaller flaws:\n  - The scraps of paper look like round bubbles.\n  - The insect's body stays as one big lump on the floor.\n  - The ferns under the floor are repeated dark humps.\n  - The right quarter of the room is bare.\n  - The gallery insect walks over the flower and hides it.\n  - The blade goes some px into the floor in the start, landing and great blow.\n- The run, jump and dash numbers are still the starter's. I only made the cuts longer and heavier. So the Dead Cells feel is mostly the kit's, not tuned by me.\n\nNOT CHECKED: nobody has played it with thumbs or heard it (sound was only measured). No export, controller or phone was tried. The second and third blows in the air were seen only as single poses.",
 "minutes": 33,
 "stumbles": [
  {
   "severity": "must",
   "where": "tests/test_rules.gd of the new game (_again, _legs, _short_pictures); skill rooms-and-levels",
   "what": "The shipped test has hidden needs about the room. No foe may come within about 35 tiles of the start, and no platform may hang above roughly the first 9 tiles, or she lands on it and 'land_hard' is missing. A livelier opening with a first foe at tile 20 turned red with 'the dash carries as far as its numbers' and 'and leaves pictures behind', which says nothing about the real cause. The skill does not mention it. I had to change the test helper and shorten my gallery.",
   "better": "Let test_rules play its leg tests in a small bare room of its own, never in ROOM. Until then, name both needs in the traps of rooms-and-levels and let the failure say 'a foe or a platform is in the way of this test'."
  },
  {
   "severity": "must",
   "where": "skills foes-and-bosses and game-feel, handbook; kit/feel/fx_pieces.gd",
   "what": "The best effect for this idea, a beaten foe flying apart into his drawn blocks (FxPieces.shatter, 2 lines), is in the game's kit, but no skill and no chapter names it: grep over .agents/skills and all chapters finds nothing. I met it by chance while listing files. Without it the insects just fall over.",
   "better": "One line in foes-and-bosses step 6 and in game-feel: 'He shall fall to pieces: f.moved.connect(... if what == \"die\": FxPieces.shatter(f, how.at, how.push))'. Or switch it on in the starter's foe.gd."
  },
  {
   "severity": "must",
   "where": "start-a-game step 7, 'Room'",
   "what": "Taken literally, the room becomes 'theirs' by changing COLOURS and SIGNS. That gives the same flat pillars in another colour, never a glass house. What really made the place (kit stage, own <place>.gd, StgRoom in room.gd) stands only in look-and-light, which step 7 does not name.",
   "better": "In step 7: 'They named a place? Colours are not enough: do look-and-light steps 5 and 6 now, about 10 minutes.' Give the starter a line in room.gd that opens a stage when art/<place> is there."
  },
  {
   "severity": "should",
   "where": "AGENTS.md of the studio, start-a-game step 7, AGENTS.md of the new game, look-and-light line 1",
   "what": "Four different orders. Studio: 'Gray boxes first. Art only after moving and hitting feel good'. start-a-game: room, hero, foe, then one feel number. The new game: 'First: give hero and foe a look of their own'. look-and-light: 'Else first game-feel'. I had to guess and took hero, foe, room.",
   "better": "One order, told once in start-a-game, and the other pages point to it. Since the starter already moves well: hero, foe, room, then feel."
  },
  {
   "severity": "should",
   "where": "skill hero-by-code; kit/draw/drw_moves.gd",
   "what": "A weapon that is not a sword needs its own stand (own_poses 'ready') and own versions of the moves that begin or end in it. The skill never says own_poses or own_moves; it says only 'longer blade: reach and box'. The game's AGENTS.md names own_moves in one line. I had to read about 28,000 characters of the move library to change a few keys.",
   "better": "A step 'He holds something else': change `ready` in own_poses, look at sword_1, sword_3, start and land, copy only the line that looks wrong. Give one worked example of a long weapon (scythe, spear, hammer) as a body to copy."
  },
  {
   "severity": "should",
   "where": "kit/draw/tools/draw.gd, look=",
   "what": "The look sheet has cells of a fixed 168 x 128 px (times body size) and silently cuts off a long weapon. My scythe blade was missing in exactly the hit pictures. It looks like an error of the body, though the bake is fine.",
   "better": "Take the cell from what is painted, or print 'cut off at the edge: sword_1 step 3, only in this sheet'."
  },
  {
   "severity": "should",
   "where": "tests/test_rules.gd 'the blade never goes into the ground'; BODY word 'tip'",
   "what": "The test measures the point `reach` on the shaft. A scythe blade hangs 35 px below it, so the blade goes visibly into the floor in start, landing and the great blow while the test is green. The same test was red for 2.6 px of shaft, limit 2.5. That BODY knows a word 'tip' is said only in a comment deep in drw_body.gd.",
   "better": "Measure the lowest painted px of the weapon group. Name 'tip' in the head of drw_body.gd and in hero-by-code."
  },
  {
   "severity": "should",
   "where": "kit/stage in a room higher than one picture; look-and-light traps",
   "what": "A front layer with depth 1.35, as in the example wood.gd, runs out of its picture at the bottom and smears its last row in long vertical streaks. It also hid the hero's feet. The trap says layers 'slide up and down', not that they smear.",
   "better": "Paint nothing below the picture of a layer (clamp to clear), or let the bake warn: 'layer leaves: 40 px missing at the bottom'. Say in the trap: front leaves in high rooms at depth 1.0."
  },
  {
   "severity": "should",
   "where": "StgRoom.light_on, kit/stage/stg_actor.gdshader",
   "what": "The step 'stage.light_on(hero)' makes hero and foe a third darker and bluer when the light is far off (far_off 0.67). My red gardener turned dull brown, against the rule that the hero is brighter than the room. No skill tells the cure; I found the shader words in_shade, far_off and edge in the source.",
   "better": "Give light_on a second word, for example light_on(hero, 0.4) for how much shade, with a gentle default, and one line in look-and-light."
  },
  {
   "severity": "should",
   "where": "kit/draw/drw_foe_moves.gd (hit_mid, jolted)",
   "what": "With each hit the head of a foe flies off, stands beside the neck, and comes back. That is right for the starter's bucket and wrong for nearly everybody else. Neither foes-and-bosses nor hero-by-code says that 'fly' does this or how to stop it.",
   "better": "Let 'fly' begin only at loose > 0.6 (the ko), or give a line 'the head stays on: own_poses jolted with loose 0.06'."
  },
  {
   "severity": "should",
   "where": "starter room.gd / ActMap, sign '-'",
   "what": "A platform is drawn as a line of 4 px. As a long gallery it looks unfinished beside a painted room. _tile gets only solid walls in the starter, so I had to find out that the painter is called for ONE_WAY too.",
   "better": "Let the starter's _tile draw '-' itself (rail, thickness, underside), so that there is a place to change it."
  },
  {
   "severity": "should",
   "where": "start-a-game steps 1 and 2; AGENTS.md table A, rows Roguelite and Castle",
   "what": "The owner named a game that everybody asks for. The skill says ask what they love about it, but not what to do when nobody answers. Table A has no skill for roguelites. Nothing translates such a wish into numbers, so I guessed: longer and heavier cuts, foes that die after one round of three cuts, foes a bit faster.",
   "better": "A small table in start-a-game: 'fast and heavy, cuts in crowds' = these lines of HERO, MOVES and FOE (cancel times, foes per picture, health in rounds of the chain). And: 'nobody answers? take these three defaults and say so'."
  },
  {
   "severity": "should",
   "where": "start-a-game 'Good looks like': one room, one foe",
   "what": "The owner said 'insects', in the plural. I obeyed 'one room, one foe', and the result is a bit monotonous: the same mantis five times. It is the main reason why one would not play it a fourth time.",
   "better": "Allow: 'one foe with a body of his own, and a second kind with the same body in other colours or size and another question (flyer, charger)', with the five lines for it from foes-and-bosses."
  },
  {
   "severity": "should",
   "where": "handbook read \"01 \u00a71-10\" (start-a-game step 5)",
   "what": "The first page it gives is mostly \u00a71b, a long legal-like text about 3D rules and contradictions, for a brief of ten lines in a 2D game. I stopped reading and wrote the brief from the headings.",
   "better": "Put an empty GAME-BRIEF.md of 15 lines into every new game, to be filled in; no chapter needed."
  },
  {
   "severity": "should",
   "where": "times told in the skills: bake 'half a minute' (start-a-game), 'about a minute' (hero-by-code), check 'a minute'",
   "what": "The hero's bake took 143 s and 150 s here, the check 108 to 117 s (shared machine). Both ran over the usual 120 s limit of a coding agent's shell.",
   "better": "Say '1 to 3 minutes, run it in the background'. Let the bake paint only the moves whose keys changed."
  },
  {
   "severity": "should",
   "where": "FxStyle debris / SndLayers materials",
   "what": "There is no paper. I took 'cloth' and recoloured it; what flies off are round balls that look like soap bubbles. Only the colours can be changed in data, not the shape.",
   "better": "A word for the shape of scraps (flat leaf that turns, splinter, ball), and 'paper' as a word for cloth."
  },
  {
   "severity": "should",
   "where": "starter SIGNS drawn by _draw_front",
   "what": "The words float in the air and cannot be read before a painted wall. In a fight they stand right behind the figures.",
   "better": "Draw a dark plate behind them in the starter (3 lines, as I did), and let them fade once their button was used."
  }
 ],
 "pictures": [
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_a/glasshouse/shots/first.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_a/glasshouse/shots/flower.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_a/glasshouse/shots/fight.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_a/glasshouse/shots/pieces.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_a/glasshouse/shots/title.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_a/glasshouse/shots/won.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_a/glasshouse/look_film/combo/film.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_a/glasshouse/look_film/final/film.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_a/glasshouse/look_film/run/film.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_a/glasshouse/shots/look.png"
 ]
}