# NEW-A: staged text (not yet in the repo)

Pictures: design/genres/29-creature-collector-rpg.png, design/genres/30-studio-management-sim.png, design/styles/25-hi-bit-top-down-pixel.png

---

## For 02-GENRES.md (after 27, before "Mixing genres safely")

## 29. Creature-collecting RPG
![Creature-collecting RPG](design/genres/29-creature-collector-rpg.png)

- **Feeling:** "Every patch of tall grass might hide a new friend. My team is mine: I picked them, named them and raised them, and we win together."
- **Core loop:** explore a route, meet a wild creature, battle it, weaken it and catch it, level up and evolve, build a team of the right types, beat the next town's boss, fill the creature log.
- **Must have:** a starter choice (3 creatures, each strong against one and weak to another), a party of up to 6 plus a storage box, turn-based battles with 4 moves per creature, types with clear strengths and weaknesses, a catch device and a catch chance you can raise (lower HP, sleep), levels, XP and evolution, healing in every town, a creature log (seen / caught), creatures visible on the map or in clear "grass zones", a run button that works.
- **Numbers:** starters at level 5; party 6, moves 4; a wild battle 30-60 s; a new species every 5-10 min early on; catch chance 25-50% at full HP, 70-90% at low HP with a status; strong hit 2x, weak 0.5x (or 1.5x / 0.66x for softer); a level every 2-3 fights early; evolutions near level 16 and 32; a town boss every 60-90 min; level cap about 50 in a small game; random encounters every 10-20 steps in grass (never on paths).
- **Mistakes:** a type chart nobody can remember (start with 6-8 types and show the arrows), grinding needed to beat a boss, starters that are clearly unequal, 150 creatures with no time to make them feel different, battle text you can't speed up, a full party with no box.
- **Scope tip:** small = 40 creatures (12 families of 3 stages + 4 rare), 8 types, 60 moves, 1 region with 5 towns and 4 bosses. Each creature needs a battle front, a battle back and a small map sprite: design the families first, on paper.
- **Godot:** species as Resources (`Species.tres`: name, types, base stats, moves by level, evolves_to, sprites) and each caught creature as a small `Creature` Resource (species, level, xp, hp, moves, nickname); a `Party` autoload with an Array (max 6) and a box, saved with `ResourceSaver.save()` or JSON; grass zones as Area2D (`body_entered`) that roll `RandomNumberGenerator.randf()` per step; the battle is its own scene that gets an encounter and returns a result; the type chart as a Dictionary (`chart[attack][defend] -> 2.0`) kept out of the visuals so a headless test can check "water on fire does 2x"; HP bars as TextureProgressBar moved with a Tween.
- **Vibe only:** Pokémon Gold and Silver, Cassette Beasts, Monster Sanctuary, Dragon Quest Monsters.

## 30. Studio / business management sim
![Studio / business management sim](design/genres/30-studio-management-sim.png)

- **Feeling:** "From a garage to a busy little studio. Every launch is a bet I planned for, and my team cheers when the reviews come in."
- **Core loop:** pick a project (topic + genre), put staff on it, watch it grow, make a choice at each milestone (more polish, more features, ship now), fix bugs, release, read reviews and sales, earn money and fans, hire and train, upgrade the office, start a bigger project.
- **Must have:** a calendar clock with pause and speed buttons (1x, 2x, 4x), staff with 3-4 skills (design, code, art, sound), a salary and a mood, a project with a progress bar and quality points per skill, a few clear stats always on screen (money, fans, hype, bugs), a review screen that says WHY a game scored what it did, money warnings before you go broke, office upgrades you can see, staff that walk around and talk (speech bubbles), autosave.
- **Numbers:** one in-game week every 5-10 s at 1x; a small project 8-16 weeks, a big one 30-50; 1-3 staff at the start, 8-15 at most; salaries paid monthly; starting cash for about 6 months of costs; hype falls 2-5% a week without marketing; sales peak in week 1-2 and drop 20-30% a week; review score 1-10 from quality against what fans expect; every unfixed bug costs about 0.1-0.3 points; a new office size every 5-10 projects.
- **Mistakes:** hidden formulas (players must see why a game flopped), staff who are only numbers (give them names, faces, likes), so many sliders that choices stop mattering, going broke with no warning, late-game money with nothing to spend it on, a speed that makes waiting the main activity.
- **Scope tip:** small = 3 office sizes, 12 staff, 8 invented topics x 6 genres, 3 milestone choices per project, 1 market that changes over 10 in-game years. Use made-up platforms and companies, never real ones.
- **Godot:** the simulation as plain data stepped by a Timer (`wait_time` = one in-game day, `timeout` signal), so speed is just a shorter `wait_time` and the rules can be tested headless; staff and projects as Resources (`Staff.tres`: skills, salary, mood; `Project.tres`: topic, genre, points per skill, bugs, progress); an isometric TileMapLayer (see style 14 in 03) with `y_sort_enabled` on the room and the staff; staff walk with `AStarGrid2D` or a NavigationAgent2D; the stats bar as a CanvasLayer with an HBoxContainer of icons and Labels and a ProgressBar; a `stat_changed` signal updates a Label only when its number changes.
- **Vibe only:** Game Dev Story, Game Dev Tycoon, Two Point Hospital, Mad Games Tycoon.

---

## For 03-ART-STYLES.md (after style 24 or wherever the new styles go)

### 25. Hi-bit top-down pixel
![Hi-bit top-down pixel](design/styles/25-hi-bit-top-down-pixel.png)

- **Look:** modern pixel art from a high 3/4 top-down camera: a big, richly detailed world, small characters on soft drop shadows, painterly light (sun shafts, leaf shadows, glowing windows). Not the side view of styles 1 and 2, and not the diamond grid of style 14: the ground is a flat square grid seen from above, and walls and roofs show their front face.
- **Base:** 640x360 (3x at 1080p) or 480x270 (4x). Ground tiles 16x16; houses and trees are big multi-tile props (6-10 tiles wide). Hero 24-32 px tall (about 2 tiles): small against the world.
- **Palette:** 48-64 colors in ramps of 4-6 with hue shift: lights go warm (gold), shadows go cool (teal, violet). Paint with clusters of color, not noise. Dither only for light shafts, soft shadow edges and water depth. One warm key light from the top-left; cast shadows fall down-right.
- **Outline:** no black outlines. Each edge uses the darkest shade of its own ramp (selective outline); characters get a 1 px warm rim on the sun side. Shapes separate by value and by their shadows.
- **Animation:** 4 directions (draw down, up and side, mirror the side); idle 4-6, walk 6, run 8 at 10-12 fps; grass and leaves sway in 3-4 frames; water ripples loop in 4-8 frames; lights flicker in 2-3 frames.
- **Godot:** Project Settings `rendering/textures/canvas_textures/default_texture_filter` = Nearest, viewport 640x360 with `display/window/stretch/mode` = `viewport` and `display/window/stretch/scale_mode` = `integer`; turn on `rendering/2d/snap/snap_2d_transforms_to_pixel` so the camera doesn't shimmer. Ground on a TileMapLayer with terrain sets (paths and water edges join by themselves). Turn on `y_sort_enabled` on the world Node2D and the prop layers so the hero walks behind houses and trees. Drop shadow: a child Sprite2D with `show_behind_parent` on. Leaf shadows: one big Sprite2D with a dappled texture and a CanvasItemMaterial with `blend_mode` Multiply, swayed slowly by a Tween. Light shafts: a Sprite2D with `blend_mode` Add (dither drawn in the art). Lamps: PointLight2D with a hard-edged pixel light texture; time of day: CanvasModulate.
- **Style words:** "hi-bit pixel art, modern top-down 3/4 view, crisp hard pixels, rich palette of about 56 colors with hue-shifted ramps, warm golden light and cool teal-violet shadows, no black outlines, selective dark outlines, small characters with soft dithered drop shadows, dappled leaf shadows, dithered sun shafts, lush detailed foliage, no anti-aliasing, no smooth gradients"
- **Example (character):** "{STYLE WORDS}. A small traveling cook with a big round backpack of pots and a wooden ladle, 2.5 heads tall, walking pose facing down, full body, centered, 28 pixels tall, flat solid #ff00ff background, no floor shadow."
- **Example (background):** "{STYLE WORDS}. A riverside market square seen from above: stone paving, three stalls with striped cloth roofs, crates of fruit, a willow tree with leaf shadows, a small canal with lily pads, warm late-afternoon light, no characters, 640x360." (Top-down games use tiles, not parallax layers: use this as a reference picture, then build it from 16x16 tiles and big props.)

---

## Suggested rows for "Which style for which genre" (03)

New rows:

| 29. Creature-collecting RPG | hi-bit top-down (25), 16-bit pixel (1), chibi (10) | many cute creatures stay cheap; small sprites in a big, readable world |
| 30. Studio / business management sim | isometric pixel (14), chibi (10), flat geometric (16) | a busy room reads at a glance; tiny staff and clear stat icons |

Optional changes to existing rows (add style 25):

| 11. Top-down adventure | hi-bit top-down (25), 16-bit pixel (1), isometric pixel (14) | tile worlds full of secrets; light and leaf shadows give each area a mood |
| 13. Farming / life sim | 16-bit pixel (1), hi-bit top-down (25), chibi (10) | warm, cozy, many small items that read well; golden light sells the mood |
| 21. Party RPG | 16-bit pixel (1), hi-bit top-down (25), chibi (10) | many characters and monsters at low cost; towns look rich |
