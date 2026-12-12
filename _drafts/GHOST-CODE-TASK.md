# Finish the 2D Game Studio handbook (new genres, styles, recipes)

Repository: godot-2d-studio. All finished pictures are already in `design/`. The text for them is in `_drafts/`, and
the drawing code is in `design/source/`. Your job is to put the text into the handbook, finish 2 pictures, write the
missing text, fix the counts, and check every link. Work in small steps and commit after each part.

## Rules
- **Original only.** Pictures and examples may use a genre's mechanics and mood, never a real game's characters,
  names, logos, levels, HUD layout or look. Invent our own.
- **The person's idea leads** (rule 0 in PROJECT-INSTRUCTIONS.md). Keep that rule as it is.
- Match each file's existing format exactly: headings, field names, picture lines, table columns, tone and length.
- Plain, short English. Real Godot 4 names only. If you are unsure of a name, say so instead of guessing.
- Pictures are drawn with code only (HTML canvas, no image files, no AI pictures). `_drafts/BRIEF.md` explains the toolkit.
  Render from `design/source` with `node render.js g 33` (needs Node and Playwright with Chromium).
  If the sandbox cannot run Chromium, change no picture, and say "not rendered" in your report.
- Open every PNG you render and look at it. Fix overlaps, cut-off text and empty areas, then render again.

## Part 1. Merge the drafts into the handbook
Each draft says where its text goes. Follow its notes.
- `_drafts/NEW-A.md`: genres 29 (creature collector RPG) and 30 (studio management sim), and style 25 (hi-bit top-down pixel).
- `_drafts/NEW-B.md`: styles 26 (cozy chunky pixel), 27 (stylized 3D top-down) and the 04b picture (hand-drawn cartoon biomes).
  It also suggests new rows for the "Which art style" table (rows 9, 12, 13, 17, 21). Part 3's intro in 03-ART-STYLES.md says
  "every style picture shows the shared scene": reword it, because the new styles show their own scenes.
- `_drafts/NEW-D.md`: genres 31 (2D soulslike) and 32 (survival scavenger), the two new section-15 pictures
  (pixel classic, mobile cartoon) and the "Mobile controls" bullet.
- `_drafts/NEW-E.md`: the 04b arcade run-and-gun picture line, the 11b temple picture line, table rows, and
  **Recipe 05** for 18-GAME-RECIPES.md. Also change 18's intro from "Four complete plans" / "All four" to match the new total.
- Also add the picture line for `design/genres/15-fighting-game-hd.png` in section 15 if it is not there yet.

## Part 2. Write the text that has no draft
- **Style 28: Isometric pixel diorama** (`design/styles/28-isometric-pixel-diorama.png`, done): a full entry in 03,
  in the same fields as the other styles. Look: a detailed cutaway room on an isometric 2:1 pixel grid, with walls cut open,
  many small props and tiny characters, warm window light, dithered shading and a limited palette. Godot: TileMapLayer with
  an isometric TileSet, Y-sort, and walls that fade when the player walks behind them. Add its row to the style table.
- **Picture 19b** (`design/genres/19-stealth-isometric-diorama.png`, done): an isometric museum heist. Add its picture line
  to section 19 (Stealth) of 02-GENRES.md.

## Part 3. The arena bomber (new genre 33, the owner asked for it)
A grid maze where players drop timed bombs whose blast runs in a + shape along rows and columns. Blasts break crates
that may hide power-ups (more bombs, a longer blast, speed, kick). Last one standing wins, or a stage mode has enemies
and an exit door. The owner wants it **2D in play but 3D in look (2.5D)**.
1. **Finish `design/source/g33.js`** (renders to `design/genres/33-arena-bomber-2-5d.png`). The arena, bombs and
   blasts are done. Add:
   - **Our four characters**, chunky toy-like 3D-looking models, each in a strong player colour (red, blue, yellow,
     purple, to match the star markers): a fox kid in a hard hat, a frog mechanic with goggles, a round mole with a drill
     nose and a cat courier with a scarf. One drops a bomb, one runs from a blast, one kicks a bomb so it slides, and
     one is just caught (dazed, stars, no gore).
   - Power-up icons popping from broken crates.
   - A top HUD: four portraits, wins per player, a round timer and a "sudden death" hint.
   - **Do NOT draw:** a round white helmet head with a dark face slit, a ball antenna, pink mittens, a blue suit with a
     yellow belt, a "Bomber…" title, or a "B" logo with a bomb in it.
2. **Optional:** `g33b.js` renders `33-arena-bomber-retro-pixel.png` (already named in render.js). It shows the same
   game and cast as honest 16-bit pixel art (base 384x216, scaled x5), in stage mode with enemies and an exit door.
3. **Genre entry "## 33. Arena bomber (grid maze bombs)"** in 02-GENRES.md, in the same fields as genres 27 and 28:
   - grid movement with corner assist;
   - a bomb timer of about 2.5-3 s, blast length, chain reactions;
   - power-ups with caps, kick and throw;
   - a shrinking arena for sudden death;
   - 2-4 local players on one screen with gamepads;
   - CPU players that use a danger map and never stand in a future blast line.

   Godot notes for 2.5D: a 3D scene (GridMap or MeshInstance3D blocks, a fixed Camera3D) with the game logic on a 2D
   `Vector2i` grid and no physics for movement, or pre-rendered 3D sprites in a TileMapLayer. Add its overview-table
   row and its "Which art style" row.
4. **Recipe 06: 2.5D arena bomber party game** in 18-GAME-RECIPES.md, in the same fields as Recipe 04, with an
   invented example name (not containing "Bomber") and a "Build it:" ready prompt.

## Part 4. Counts, index, README
- 02-GENRES.md: the genre count (33 with the arena bomber).
- 03-ART-STYLES.md: "## Part 3. The 24 styles" becomes 28.
- 18-GAME-RECIPES.md: the intro count (6 recipes).
- 00-START-HERE.md: the table of files (00 to 19, with rows for 18 and 19), and the style and genre counts.
- PROJECT-INSTRUCTIONS.md: the chapter count and "18 recipes" wording.
- 17-GAME-IDEAS.md: its genre count.
- README.md: the gallery of genres, styles, recipes and sheets, and chapters 18-19.
- Add `design/source/README.md`: how to render (`npm i playwright`, then `node render.js g|s|r|c <ids>`, run from design/source).

## Part 5. Check and finish
- Write a small script that finds every `![...](design/...)` link in every .md file and checks that the file exists.
  Fix every broken link. Also list any PNG in `design/` that no page links to, and link it or say why not.
- Search for leftover draft notes ("NEW-", "staged", "TODO") in the handbook files.
- Delete the `_drafts/` folder at the end, once everything in it is merged.
- Report in plain English: what you merged, which pictures you rendered and looked at, the link-check result, and
  anything not checked.
