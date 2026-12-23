# What the best-looking games made with Godot do, and what we lack

Study of 22 December 2026. No code in the repo. Pictures seen: the official screenshots of about 19 games and our own pictures.
**How sure is it?** `[S]` = I read the source myself (official Godot site as text on GitHub, Godot manual, open project of DOGWALK). `[W]` = from a web search summary; the page itself could not be opened here. `[seen]` = my own eyes on official screenshots. `[tried]` = I ran it here in Godot 4.7.2, Compatibility renderer, without a graphics card. `guess` = a guess.

**The one answer.** None of the loved games below tries realistic people. They win with one clear idea of what the world is made of, one warm light with cold shadows, few colours in each scene, depth by haze and dark near shapes, motion with held poses, and menus that are objects of the world. All of that can be built by code in our renderer. Realistic skin and hair cannot: the Compatibility renderer has no soft edge for hair cards (no alpha to coverage, no TAA, no FXAA) and no light under the skin (no subsurface scattering) `[S: M1]`.

## (a) The games

"Made with Godot" is proven by the official showcase page of each game (V + name = `github.com/godotengine/godot-website/blob/master/collections/_showcase/<name>.md`) or by the source named.

| Game, kind | The first ten seconds: why it looks expensive | How it was made in Godot | Cost | Tools named, licence | Sources |
|---|---|---|---|---|---|
| **DOGWALK** (Blender Studio 2025), 3D papercraft | Warm sun, blue shadows on snow, all of it cut paper with thickness; two figures readable at once `[seen]` | Godot 4.4, Forward+. AgX, one 33-step colour table for the whole world, yellow sharp sun + orange soft sun + two blue lights without shadow; 138 spot lights, 97 of them negative (they paint darkness); wind that moves about 12 times a second; near things dissolve in dots; mouths are swapped drawings; 1920 x 1080 `[S: D1]` | about 4 months planned `[S: A1]` | Blender; Lines and Trails 3D (licence not read). Project: art CC-BY 4.0 `[S]`, scripts MIT `[W]` | V dogwalk, A1, D1 |
| **Slay the Spire 2** (Mega Crit 2026, early access), cards | Dark quiet painted backs, lit figures with a rim line, one accent colour for each screen, a hero as large as the screen when you choose `[seen]` | C#, own copy of Godot 4.5; sharp letters at any size (MSDF); puppet-animated figures (Spine); goo on a boss by shader; an animator works with a striped stand-in picture `[W]` | two years moved over from Unity; a full-time animator `[W]` | Spine: paid, not open | V slay-the-spire-2, W1 |
| **Until Then** (Polychroma 2024), pixel story | Pixel people in a real 3D room, sun stripes through blinds fall over them, soft near and far, vignette `[seen]` | "Characters, landscapes, and props blend in 3D. Shadows, reflections, and lighting set the tone" `[S]`; begun in 3.1, moved to 4 for the graphics `[W]` | begun 2020, out 2024 `[W]` | none found | V until-then, W2 |
| **Cassette Beasts** (Bytten 2023), monster RPG | Pixel figures in a 3D land with real shadows, far edge soft like a model, battle menu drawn as a tape player `[seen]` | Godot 3.5, own editor add-ons, engine patches `[S: A2]`; every monster built from animated parts, so any two can be mixed `[W]` | two people `[S]` | Aseprite, Blender `[W]` | V cassette-beasts, A2, W3 |
| **Buckshot Roulette** (Mike Klubnika 2023), horror | One table, one room, 3 to 5 dirty colours, dots, black corners `[seen]` | AnimationPlayer is his favourite tool `[S: A3]`; grime on every corner: "easier to make dirty scene than clean" `[W]` | alone, about 1 month on top of 2 months of an older project; 16 small games before `[S, W]` | Blender, Paint.NET | V buckshot-roulette, A3, W4 |
| **Sovereign Tower** (Wild Wits 2026), strategy and story | Every scene is two colours of flat ink drawing; ornate frames; every panel has its own shape `[seen]` | AnimationPlayer and tweens about half and half; "a little tween with some juicy easing curves"; the artist changes and tunes scenes in Godot himself; 4.7 offset transforms for menus `[S: A4]` | 4 or 5 people `[S]` | sister game: Material Maker, MIT `[S]` | V sovereign-tower, A4 |
| **Koira** (Tolima 2025), painted 2D | Flat black figures on violet mist, one or two colours, dark leaves in front, red as the only accent `[seen]` | flat figures without outline, chosen to save drawing; body, hands, head, eyes are parts; part drawn, part moved by code; 10 drawings a second `[W]` | small team | none found | V koira, W5 |
| **Rift Riff** (2025), strategy | Small 3D world shown as large flat pixels in 3 or 4 light steps, strong vignette, sharp menus on top `[seen]` | menus "should live in hi res space instead of pixel land" `[W]` | 5 names `[S]` | none found | V rift-riff, W6 |
| **Dome Keeper** (Bippinbits 2022), pixel | Blue tones and black shapes, one pink beam `[seen]` | hired hands for animation and for effect shaders `[W]` | a couple; $1M at launch `[W]` | none found | V dome-keeper, W7 |
| **PVKK** (Bippinbits), 3D cockpit | A room full of heavy switches, a huge gun outside in haze `[seen]` | inside and outside are two separate worlds; post effects; talk on cheap mood: time of day, palette swaps `[W]` | not found | none found | V planetenverteidigungskanonenkommandant, W8 |
| **Halls of Torment** (Chasing Carrots 2023), horde action | Looks like pre-rendered 1990s figures `[seen]` | 3D bodies baked into small pictures; heavy code in C++ `[W]` | not found | Blender, Photoshop | V halls-of-torment, W9 |
| **Spooky Express** (Draknek 2025), 3D puzzle | Chunky rounded toys, one colour for each world, a warm pool of light, dark edges `[seen]` | Godot 4.5 `[W]` | not found | FMOD, paid above a limit (guess) | V spooky-express |
| **Ex-Zodiac** (Ben Hickling, early access 2021), 3D arcade | Flat polygons in bright sky colours, checker floor, haze `[seen]` | the maker loves "flat-colored polygons" `[W]` | alone at first (guess) | none found | V ex-zodiac |
| **Katanaut** (Voidmaw 2025), pixel action | not seen by me | GDScript; "combat feel" was built first; effects "reactive rather than decorative"; blood by physics `[W]` | alone, 3 to 4 years `[W]` | none found | W10 |
| **Parking Garage Rally Circuit** (Walaber 2024), 3D retro | Dots carry most of the look `[W]` | looks as a choice in the menu ("Original Hardware", "PC Port"), 20 pictures a second on purpose `[W]` | alone | none found | W11 |
| **Moldrise** (Raffaele Picca 2026), 3D horror | "grimy", retro `[W]`, not seen by me | grew out of a jam game of 2026 and was sold the same year; opens the official 2026 showreel, which people voted on `[S: A5]` | alone, under a year (guess from the dates) | none found | A5, W12 |

**3D fighters and character action:** I found **no** released, well-known one made with Godot, only small open projects. The field is empty; nobody has shown good realistic fighters in Godot.

**Our own pictures beside them.** Our pixel work (moon, castle, blade) holds up: one large shape, few colours, real light. Our 3D does not: strong light in the arena, but plain dolls; harbour and forest flat and empty; the new people have ragged hair, holes in cloth and doll faces. The owner's red marks sit on hair, beards, a skirt with holes and the edges of clothes and guards.

## (b) The 15 lessons, best gain for the effort first

Size: S = under 400 lines, M = 400 to 900, L = more.

**1. Say what people are made of, and stop chasing real skin.** Seen: DOGWALK (paper), Koira (flat ink), Spooky Express (toy). *We have:* twelve 3D looks in chapter 25, which itself says a small team loses with realism. *Missing:* the `people` package goes against it. *Build:* hair, beard and brows as one to five closed carved shapes, no see-through cards; clothes as closed shells with a thick hem, the body under them removed; colour painted into the body with light from above, warm on nose, ears and knuckles; two or three steps of light. *Size:* S, it **removes** work. *Gains:* every 3D game with people.

**2. One colour table for each place and mood.** Seen: DOGWALK; Threadbare, an open Godot game in our renderer, does it for the time of day `[S: D2]`. *We have:* contrast and saturation in two games. *Missing:* any colour table. *Build:* darks, middles and lights as three colours, made into a table of 17 steps in 2 ms, faded between moods. Works here in 3D `[tried]`. *Size:* S. *Gains:* all kinds, also 2D.

**3. Warm light, cold shadows, dark contact.** Seen: DOGWALK, Until Then, Spooky Express. *We have:* good light inside two games, not as a kit. *Missing:* cold fill lights as a rule, the darkening where things touch (SSAO, new in our renderer since 4.6), one place to change it. *Build:* `kit/mood`. SSAO and fill work `[tried]`. Trap found: two suns with shadow burn out to orange unless a colour table or another post effect is on. *Size:* M. *Gains:* all 3D.

**4. Draw faces instead of bending them.** Seen: DOGWALK (mouths are pictures that are swapped). *We have:* ten bent face shapes in work. *Missing:* eyes and mouth that read from afar. *Build:* one sheet of 8 mouths, 6 eyes and 5 brows drawn by code, laid on the face, changed in one step, held for at least 6. *Size:* S. *Gains:* fighters, story, RPG.

**5. Menus that move.** Seen: Sovereign Tower, Slay the Spire 2, Cassette Beasts. *We have:* menus that work and stand still; screen changes inside single games. *Missing:* pop, deal one after another, numbers that run up, screen changes as a kit. *Build:* `kit/show` with Godot 4.7's `offset_transform_*`, which moves a button without disturbing its row; the names exist in our 4.7.2 `[tried]`. *Size:* S to M. *Gains:* all kinds, most of all cards and strategy.

**6. Sharp letters over a coarse picture.** Seen: Rift Riff, Slay the Spire 2. *We have:* tiny built-in letters, blown up with the picture. *Missing:* a menu layer in full resolution, smooth fonts for non-pixel games. *Build:* world in a small picture, menus above it; story fonts with MSDF. *Size:* S. *Gains:* all pixel games, phones.

**7. Finish one small room before anything grows.** Seen: Buckshot Roulette (a table), Moldrise (a jam game), DOGWALK (four months). In Sovereign Tower the artist tunes the scenes himself. *We have:* a key picture step. *Missing:* a rule that the first 20 seconds of one room must look finished before the second room; a live panel for the few numbers of light and colour. *Build:* text in chapters 7 and 24, a small panel in `kit/mood`. *Size:* S. *Gains:* all.

**8. Hold the poses.** Seen: DOGWALK (body on 2s to 4s, camera at 60 `[W]`), Koira (10 a second), rally game (20). *We have:* one line of advice in the clay style; our 3D bodies glide. *Missing:* a switch. *Build:* `RigStep`: body, cloth and wind keep a pose for 3 to 5 steps, the place, camera, blows and sparks stay at 60; a blow always shows its contact pose at once. *Size:* S. *Gains:* stylised 3D; not for realistic sport.

**9. Dark near shapes and haze.** Seen: Koira, Until Then, PVKK, Cassette Beasts. *We have:* near layers in 2D and in the room kit. *Missing:* the same in 3D: something dark or soft in a front corner, three steps of haze behind. *Build:* near things as flat cards with a picture softened beforehand; height fog. Real lens blur is not needed (guess, not tried). *Size:* S. *Gains:* 3D and painted 2D.

**10. A strong few-colour look as a switch.** Seen: Buckshot Roulette, rally game, Rift Riff. *We have:* pixel 3D as a style in a chapter. *Missing:* a ready full-screen look: larger dots, 4 light steps, vignette, own colours. *Build:* one shader, four presets. Works `[tried]`, with `cull_disabled`. It also hides stripes in dark skies. *Size:* S. *Gains:* horror, retro, small teams with plain models.

**11. Pixel people in a lit 3D room.** Seen: Until Then, Cassette Beasts. *We have:* our strongest art, the pixel figures, and no way to stand them in 3D. *Build:* `kit/diorama`. A flat figure that takes lamp light and throws a real shadow works `[tried]` and looked good at once, even with a figure of ten boxes. *Size:* M. *Gains:* RPG, story, horror, monster games.

**12. Never lose the hero.** Seen: DOGWALK (near things dissolve in dots), Cassette Beasts (figure shows through walls `[W]`). *We have:* cameras that move closer. *Missing:* both effects. *Build:* two small shaders. *Size:* S. *Gains:* all 3D with a free camera.

**13. The body tells the state.** Seen: Slay the Spire 2 (tired stance at low health `[W]`). *We have:* style hook of the body, act pictures. *Missing:* tired stance, wounds, proud win. *Build:* one number `tired` from 0 to 1 in the drawn and the 3D body. *Size:* S. *Gains:* fighters, action, RPG.

**14. The world keeps traces.** Seen: DOGWALK (snow trail, wear on edges), Buckshot Roulette (grime). *We have:* dust, sparks. *Missing:* prints that stay, dirt in corners and light edges on things. *Build:* one pool of 200 ground marks; dirt and wear painted into the points of a model by code. *Size:* M. *Gains:* 3D action, horror, adventure.

**15. The big picture and the hand of cards.** Seen: Slay the Spire 2 (hero fills the screen, many effects), Sovereign Tower. *We have:* cut-ins for fights in plan. *Missing:* choice screen with a figure that breathes, a fan of cards. *Build:* second half of `kit/show`. *Size:* M. *Gains:* cards, strategy, RPG, fighters.

**Tried and weak:** negative lights (DOGWALK's trick) work here only at low strength, or rings show. A soft second shadow by `shadow_blur` was not visible; use a soft dark spot under the body instead.

## (c) What changes in the ten packages of PLAN.md

| Package | Change |
|---|---|
| 1 `place` | `place.json` gets `"grade"`: dark, middle, light. Order text asks for one dark near picture and at most five colours. |
| 2 `paint` | Uses the colour table of `mood`. Wind for grass and leaves can hold its picture (`hold: 5`). Near leaves dark, not only soft. |
| 3 `bang` | Fire and smoke take their colours after the table, so test under two moods. Smoke can hold poses too. Marks on the ground stay (lesson 14). |
| 4 `people` | **The largest change.** Goal becomes "a person made of one clear stuff", chosen by the running contest of three looks. Out: hair cards, down, pores, sweat. In: closed hair shapes, closed clothes, painted light, sheet of drawn eyes and mouths. Keep: bodies, hands, twelve people, all tests on hands and feet. New tests: **no see-through material on a body**; no hole in 12 poses; face readable at 48 pixels of head height. |
| 5 `moves` | `tired` for drawn heroes: stoop, slower breath, hand on the knee. |
| 6 `ground` | At most two lamp colours in a room, chosen from the table. |
| 7 `sound` | Sounds for menu moves: pop, deal, count, screen change. Four short sounds. |
| 8 `weight` | `RigFace.show()` keeps its words but swaps drawn pictures. Add `RigStep` (held poses) and `tired`. Films take their light from `mood`, one mood for each shot. |
| 9 `starts` | Letters in a full-resolution layer above the small picture. `kit/duel` must not bring its own light: it uses `mood`. Every starter opens on one finished room, with a screen change into the game. |
| 10 `beast` | Every creature also as a flat figure for `diorama`. Eyes and mouths from the same sheet idea. |

**Order:** `mood` belongs into wave 1, before `weight`, `paint` and `starts` build their own light. `show` into wave 2, `diorama` after `beast`.
**Card for the judge of the three looks of people** (yes or no): black shape clear? made of one stuff? no ragged edge at hair, beard or hem? face readable at 48 pixels? still good without shadow and in grey? good under three moods?

## (d) New packages

Three, not four. A fourth (rules of a card game) can wait until somebody wants one; its look is in `show`.

### 11. `mood`: light, air and colour as one choice
**Goal.** Any 3D scene has a warm light, cold shadows and its own few colours from the first minute, and the light changes with the story.
**What it makes.** `proof/arcade/kit/mood/`, prefix `Moo`: the good halves of `war_mood.gd` and `arn_stage.gd` as a kit, plus table, looks and near effects.
**Owns.** That folder; in the last step the light parts of `games/warden` and `games/arena`. **May not touch.** `kit/stage`, `kit/rig`, `kit/paint`.
**Calls.**
```gdscript
var mood := MooLight.wear(self, "late_sun")                # sun, cold fill, air, contact dark, table
mood.to("lamp_night", 120)                                 # fades in 120 steps, colours too
MooGrade.make({"dark": "1b1f3f", "middle": "a8653f", "light": "ffe9c0", "pull": 0.5})      # -> Texture3D, 17 steps
MooLook.on(camera, "print")                                # clean, print (dots, 4 steps), tube, frost
MooNear.wear(mesh, 1.2, 2.4)    MooBehind.wear(body, Color("ffb35c"))    MooSpot.under(body)
```
**Data.** `{"name": "late_sun", "sun": ["fff0b8", 1.1, [-38, 52]], "fill": [["6f8cff", 0.3, "up"]], "air": ["c9d6ee", 14, 60], "contact": [0.6, 2.0], "grade": {...}, "look": "clean"}`. Eight moods: noon, late sun, lamp night, moon, storm, cave, fire, fever.
**How.** Compatibility only. One sun with shadow; the soft second shadow is a dark spot. A table is always on, also a neutral one (see lesson 3). Contact dark is off on phones. For the fade the small table is made again every fourth step.
**Limits.** Under 0.4 ms of script a step; one full-screen pass; at most 8 lamps at one thing.
**Takes.** Nothing. **Bench.** The same grey room with two bodies in 8 moods and 4 looks, beside today's arena and forest.
**Tests.** A neutral table changes no pixel by more than 4 of 255; shadow and light differ in hue by 60 degrees or more; the hero stands out from the floor in every mood, measured; two suns without a table are refused; arena and forest look as before after the lift (picture difference); calm: no flicker.
**Steps.** 1 light and air, lifted (330). 2 table and fades (260). 3 four looks (220). 4 near, behind, spot, live panel (260). Total about 1,070.
**Feeds.** Chapters 24, 25, 27. Skill `light-a-scene`. **Outside.** Nothing.

### 12. `show`: menus, cards and changes of picture that move
**Goal.** Every button, number, card and change of screen moves with weight, and a menu looks like a thing from the world of the game.
**What it makes.** `proof/arcade/kit/show/`, prefix `Shw`. **Owns.** That folder. **May not touch.** `act_menu.gd`, `act_text.gd` (contract 9), `kit/cine` (contract 8).
**Calls.**
```gdscript
ShwMove.pop(button)    ShwMove.deal(row.get_children(), 3)    ShwMove.count(label, 120, 480, 30)
ShwChange.to("res://game/two.tscn", "iris", {"at": hero_on_screen})      # iris, wipe, ink, paper, blocks
ShwPanel.make("ticket", Vector2(420, 180), ["f2e3c0", "6b2f2a"])         # ticket, tape, stone, bone, screen: drawn by code
ShwLayer.sharp(self)                                                     # menus in full resolution over a small picture
ShwHand.make(self, cards).played.connect(rules.play)                     # fan, lift, bend, aim line, fly to the pile
ShwFigure.make(cut_out, {"breath": 1.0, "sway": 0.4})                    # one large painted figure that lives
```
**How.** `offset_transform_*` of Godot 4.7, so rows and columns stay in order; tweens started by the kit and stopped when the thing goes; clock of the picture, not of the game, so menus move in pause.
**Limits.** Moves of 6 to 16 steps; input works from the first step and is never held up by a move; 12 cards and 40 numbers at once under 0.5 ms; calm: only fades.
**Takes.** Letters (9) and menu sounds (7) if they are there. **Bench.** One film of nine pictures for each: menu opens, five cards are dealt, one is played, number runs up, all five screen changes, one hero at choice.
**Tests.** A row keeps its size while its buttons move; a press during a move counts; no tween lives on after its button; each change of screen covers every pixel at 6 window sizes; hand works with mouse, pad and thumb; calm.
**Steps.** 1 moves and sharp layer (280). 2 changes of screen (240). 3 panels (250). 4 figure and hand of cards (380). Total about 1,150.
**Feeds.** Chapter 12, 04. Skill `menus-that-move`. **Outside.** Nothing.

### 13. `diorama`: pixel or painted people in a lit 3D room
**Goal.** Our best pixel figures walk through a small real room where a lamp lights them and their shadow falls on the wall.
**What it makes.** `proof/arcade/kit/diorama/`, prefix `Dio`. **Owns.** That folder, one bench room. **May not touch.** `kit/draw`, `kit/pic`, `kit/stage`, `kit/rpg`.
**Calls.**
```gdscript
var room := DioRoom.build(DioRoom.read("res://game/rooms/kitchen.json"), mood)     # walls, floor, boxes, windows, lamps
var who := DioActor.make(skin)           # any sheet of kit/draw, kit/pic or the shelf; turns to the camera
who.go(Vector2(1, 0))                    # eight ways from the views the sheet has
DioView.make(room, who)                  # long lens, soft follow, dark near things, never through a wall
room.window("blinds", 35)                # stripes of light: the real shadow of a real blind
```
**Data.** `{"size": [8, 3, 5], "floor": "boards", "things": [{"box": [1, 0.9, 0.6], "at": [2, 0, 1], "face": "stove"}], "lamps": [...], "near": ["plant"], "mood": "late_sun"}`. One pixel is the same size on figure and wall (32 pixels a metre); the build says it when a picture breaks this.
**Limits.** 60 draw calls a room, 3 lamps with shadow, no see-through sorting: edges are cut hard.
**Takes.** `mood`. **Bench.** Kitchen by day, corridor at night, street in rain, each with two of our own figures, beside the same scene in flat 2D.
**Tests.** The figure's feet stand on the floor within one pixel; the lamp changes the figure's brightness from left to right; its shadow lies on the wall; near things never cover the hero for longer than 20 steps; pixel sizes agree.
**Steps.** 1 actor and view (320). 2 room from data (350). 3 windows, lamps, near things (250). 4 three rooms, look tool (200). Total about 1,120.
**Feeds.** Chapters 25 (style 9) and 29. Skill `pixel-people-in-3d`. **Outside.** Nothing.

## (e) Not found, not checked

- **Not found:** how Until Then builds its rooms; any technical text about Ex-Zodiac, Spooky Express or Koira's shaders; a released 3D fighter or character action hit made with Godot; a list of the 2025 Godot award winners; the inside of PVKK's graphics devlog of August 2025 and of both its talks (only the announcements).
- **Web pages:** only GitHub could be opened. Every `[W]` fact is a search summary, so look it up before quoting it to anybody. No video was watched, no game was played, no moving picture judged.
- **Licences not read:** Lines and Trails 3D (the repository did not open), FMOD, Spine. None is needed for the plan.
- **My trials** ran on a software renderer with boxes and capsules: they show that a feature works, not that it is fast or beautiful. No phone, no real graphics card. Pictures: `web/probe/probe.png`, `probe2.png`, `probe3.png` beside this file.
- **Not known:** whether held poses feel good under a fast fight (try with a player before it becomes a default); all line counts and sizes are guesses from similar kits.

**Sources.** `[S]` A1 to A5 = `github.com/godotengine/godot-website/blob/master/collections/_article/` + A1 `godot-showcase-dogwalk.md`, A2 `godot-showcase-cassette-beasts.md`, A3 `godot-showcase-buckshot-roulette.md`, A4 `godot-showcase-sovereign-tower.md`, A5 `godot-showreel-2026.md`; offset transforms: `godot-4-7-lights-camera-action.md`; Material Maker: `github.com/RodZill4/material-maker`. M1 = `github.com/godotengine/godot-docs/blob/master/tutorials/rendering/renderers.rst` and `tutorials/3d/environment_and_post_processing.rst`. D1 = `github.com/nikitalita/DOGWALK` (a mirror, `source/levels/world.tscn`). D2 = `github.com/endlessm/threadbare` (MPL 2.0, art CC-BY-SA 4.0: look, do not copy).
`[W]` W1 pcgamesn.com/slay-the-spire-2/art-direction, slaythespire2.gg/guides/mega-crit-ama-reddit-feb-2026, github.com/ptrlrd/spire-codex, megacrit.com (Neowsletters). W2 x.com/UntilThenGame/status/1805528079261122881, en.wikipedia.org/wiki/Until_Then. W3 nintendolife.com and gamedeveloper.com interviews, foro3d.com. W4 mikeklubnika.com/logs/log_4, 80.lv, mobidictum.com. W5 dualshockers.com/koira-director-reveals-art-style-origin, gamerant.com/koira-interview-studio-tolima-dontnod-text-florence-music-forest. W6 Steam news of app 2800900. W7 shacknews.com, crowfriend.com/dome, gameworldobserver.com. W8 talks.godotengine.org/godotcon-24/talk/P339BT, /godotcon-ams-2026/talk/FKW3EB. W9 polycount.com/discussion/236079, fullcleared.com. W10 80.lv/articles/voidmaw-games-on-the-development-journey-behind-cyberpunk-roguelite-katanaut, premortem.games, Steam app 3032830. W11 segabits.com interview of 22 August 2024, timeextension.com. W12 Steam app 4519130, steamdb.info/app/4519130. DOGWALK's animation: studio.blender.org/blog/animations-for-dogwalk, /playable-stop-motion-in-godot.
