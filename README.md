# 2D Game Studio for Godot

A handbook that turns Ghost Code into a small 2D game studio: one Ghost Code project, used for every 2D game you make in Godot 4 (Steam, Android, iOS and Web, with controller support). Each game gets its own repo; the studio stays the same.

**Start here:** [00-START-HERE.md](00-START-HERE.md). Paste [PROJECT-INSTRUCTIONS.md](PROJECT-INSTRUCTIONS.md) into the project's Instructions box and add files 00 to 17 as project files.

## What is inside

| File | What it is for |
|---|---|
| [00-START-HERE.md](00-START-HERE.md) | Setup, how to make a game, golden rules |
| [01-GAME-BRIEF-TEMPLATE.md](01-GAME-BRIEF-TEMPLATE.md) | The form for each new game |
| [02-GENRES.md](02-GENRES.md) | 27 genres: feeling, core loop, numbers, mistakes, how to build each in Godot |
| [03-ART-STYLES.md](03-ART-STYLES.md) | 20 art styles: sizes, palettes, outlines, picture prompts, which style suits which genre |
| [04-FEEL-AND-MOTION.md](04-FEEL-AND-MOTION.md) | Game feel with numbers |
| [05-SOUND.md](05-SOUND.md) | Sound effects, music, mixing |
| [06-STORY-AND-WORLD.md](06-STORY-AND-WORLD.md) | Story shapes, characters, world bible |
| [07-BUILD-PLAN.md](07-BUILD-PLAN.md) | Steps 0 to 16, each with a ready prompt |
| [08-GODOT-TECH.md](08-GODOT-TECH.md) | Folders, scenes, input, saves, exports |
| [09-SHIP-CHECKLIST.md](09-SHIP-CHECKLIST.md) | What Steam, the App Store and Google Play need |
| [10-ORIGINALITY-AND-SAFETY.md](10-ORIGINALITY-AND-SAFETY.md) | Style vs copy, AI art, licences, fair money |
| [11-LEVEL-DESIGN.md](11-LEVEL-DESIGN.md) | Teaching without words, pacing, difficulty, level checklist |
| [12-UI-HUD-AND-MENUS.md](12-UI-HUD-AND-MENUS.md) | HUDs, menus, controller focus, button prompts, scaling, languages |
| [13-ASSET-PIPELINE.md](13-ASSET-PIPELINE.md) | Folders, names, sprite sheets, import settings, credits |
| [14-PLAYTEST-AND-BALANCE.md](14-PLAYTEST-AND-BALANCE.md) | Running playtests, balancing with numbers |
| [15-ACCESSIBILITY.md](15-ACCESSIBILITY.md) | Remapping, colour-blind safety, subtitles, assists |
| [16-STORE-PAGE-AND-TRAILER.md](16-STORE-PAGE-AND-TRAILER.md) | Store page, trailer shot list, demo, launch week |
| [17-GAME-IDEAS.md](17-GAME-IDEAS.md) | 30 original small game pitches |

## The 27 genres

Every picture is an invented screenshot: our own characters, names and HUD, drawn with code.

|   |   |   |
|---|---|---|
| <a href="design/genres/01-precision-platformer.png"><img src="design/genres/01-precision-platformer.png" width="260" alt="Precision platformer"></a><br><b>1. Precision platformer</b> | <a href="design/genres/02-metroidvania.png"><img src="design/genres/02-metroidvania.png" width="260" alt="Metroidvania"></a><br><b>2. Metroidvania</b> | <a href="design/genres/03-action-roguelite.png"><img src="design/genres/03-action-roguelite.png" width="260" alt="Action roguelite"></a><br><b>3. Action roguelite</b> |
| <a href="design/genres/04-run-and-gun.png"><img src="design/genres/04-run-and-gun.png" width="260" alt="Run-and-gun"></a><br><b>4. Run-and-gun</b> | <a href="design/genres/05-beat-em-up.png"><img src="design/genres/05-beat-em-up.png" width="260" alt="Beat-'em-up"></a><br><b>5. Beat-'em-up</b> | <a href="design/genres/06-shmup.png"><img src="design/genres/06-shmup.png" width="260" alt="Shoot-'em-up (shmup)"></a><br><b>6. Shoot-'em-up (shmup)</b> |
| <a href="design/genres/07-endless-runner.png"><img src="design/genres/07-endless-runner.png" width="260" alt="Endless runner / auto-runner"></a><br><b>7. Endless runner / auto-runner</b> | <a href="design/genres/08-kart-racing.png"><img src="design/genres/08-kart-racing.png" width="260" alt="Kart or combat racing (2D: top-down or side view)"></a><br><b>8. Kart or combat racing (2D: top-down or side view)</b> | <a href="design/genres/09-puzzle-platformer.png"><img src="design/genres/09-puzzle-platformer.png" width="260" alt="Puzzle-platformer"></a><br><b>9. Puzzle-platformer</b> |
| <a href="design/genres/10-horror-platformer.png"><img src="design/genres/10-horror-platformer.png" width="260" alt="Atmospheric horror platformer"></a><br><b>10. Atmospheric horror platformer</b> | <a href="design/genres/11-top-down-adventure.png"><img src="design/genres/11-top-down-adventure.png" width="260" alt="Top-down action-adventure"></a><br><b>11. Top-down action-adventure</b> | <a href="design/genres/12-tower-defense.png"><img src="design/genres/12-tower-defense.png" width="260" alt="Tower defense"></a><br><b>12. Tower defense</b> |
| <a href="design/genres/13-farming-life-sim.png"><img src="design/genres/13-farming-life-sim.png" width="260" alt="Farming / life sim"></a><br><b>13. Farming / life sim</b> | <a href="design/genres/14-deckbuilder.png"><img src="design/genres/14-deckbuilder.png" width="260" alt="Deckbuilder roguelike"></a><br><b>14. Deckbuilder roguelike</b> | <a href="design/genres/15-fighting-game.png"><img src="design/genres/15-fighting-game.png" width="260" alt="Fighting game (2D, 1 vs 1)"></a><br><b>15. Fighting game (2D, 1 vs 1)</b> |
| <a href="design/genres/16-physics-puzzle.png"><img src="design/genres/16-physics-puzzle.png" width="260" alt="Physics puzzle"></a><br><b>16. Physics puzzle</b> | <a href="design/genres/17-survivors-like.png"><img src="design/genres/17-survivors-like.png" width="260" alt="Survivors-like (bullet heaven)"></a><br><b>17. Survivors-like (bullet heaven)</b> | <a href="design/genres/18-twin-stick-shooter.png"><img src="design/genres/18-twin-stick-shooter.png" width="260" alt="Twin-stick shooter"></a><br><b>18. Twin-stick shooter</b> |
| <a href="design/genres/19-stealth.png"><img src="design/genres/19-stealth.png" width="260" alt="Stealth"></a><br><b>19. Stealth</b> | <a href="design/genres/20-tactics-rpg.png"><img src="design/genres/20-tactics-rpg.png" width="260" alt="Tactics RPG (grid, turn-based)"></a><br><b>20. Tactics RPG (grid, turn-based)</b> | <a href="design/genres/21-party-rpg.png"><img src="design/genres/21-party-rpg.png" width="260" alt="Party RPG (turn-based party battles)"></a><br><b>21. Party RPG (turn-based party battles)</b> |
| <a href="design/genres/22-rhythm-action.png"><img src="design/genres/22-rhythm-action.png" width="260" alt="Rhythm action"></a><br><b>22. Rhythm action</b> | <a href="design/genres/23-tile-matching-puzzle.png"><img src="design/genres/23-tile-matching-puzzle.png" width="260" alt="Tile-matching puzzle (match-3 / falling blocks)"></a><br><b>23. Tile-matching puzzle (match-3 / falling blocks)</b> | <a href="design/genres/24-city-builder.png"><img src="design/genres/24-city-builder.png" width="260" alt="City builder / management"></a><br><b>24. City builder / management</b> |
| <a href="design/genres/25-visual-novel.png"><img src="design/genres/25-visual-novel.png" width="260" alt="Visual novel / narrative adventure"></a><br><b>25. Visual novel / narrative adventure</b> | <a href="design/genres/26-arcade-sports.png"><img src="design/genres/26-arcade-sports.png" width="260" alt="Arcade sports"></a><br><b>26. Arcade sports</b> | <a href="design/genres/27-co-op-party.png"><img src="design/genres/27-co-op-party.png" width="260" alt="Co-op party game"></a><br><b>27. Co-op party game</b> |

## The 20 art styles

Every style picture shows the same scene (a wanderer with a lantern, a fox, a ruined tower at dusk), so you can compare them side by side.

|   |   |   |
|---|---|---|
| <a href="design/styles/01-16-bit-pixel.png"><img src="design/styles/01-16-bit-pixel.png" width="260" alt="16-bit pixel art"></a><br><b>1. 16-bit pixel art</b> | <a href="design/styles/02-32-bit-pixel.png"><img src="design/styles/02-32-bit-pixel.png" width="260" alt="32-bit pixel art (detailed pixel)"></a><br><b>2. 32-bit pixel art (detailed pixel)</b> | <a href="design/styles/03-low-res-pixel-horror.png"><img src="design/styles/03-low-res-pixel-horror.png" width="260" alt="Low-res pixel horror"></a><br><b>3. Low-res pixel horror</b> |
| <a href="design/styles/04-hand-drawn-cartoon-hd.png"><img src="design/styles/04-hand-drawn-cartoon-hd.png" width="260" alt="Hand-drawn cartoon (HD)"></a><br><b>4. Hand-drawn cartoon (HD)</b> | <a href="design/styles/05-90s-cartoon-thick-outlines.png"><img src="design/styles/05-90s-cartoon-thick-outlines.png" width="260" alt="90s cartoon, thick outlines"></a><br><b>5. 90s cartoon, thick outlines</b> | <a href="design/styles/06-cut-out-vector-puppet.png"><img src="design/styles/06-cut-out-vector-puppet.png" width="260" alt="Cut-out / vector puppet"></a><br><b>6. Cut-out / vector puppet</b> |
| <a href="design/styles/07-silhouette.png"><img src="design/styles/07-silhouette.png" width="260" alt="Silhouette"></a><br><b>7. Silhouette</b> | <a href="design/styles/08-neon-synthwave.png"><img src="design/styles/08-neon-synthwave.png" width="260" alt="Neon / synthwave"></a><br><b>8. Neon / synthwave</b> | <a href="design/styles/09-painterly-watercolor.png"><img src="design/styles/09-painterly-watercolor.png" width="260" alt="Painterly / watercolor"></a><br><b>9. Painterly / watercolor</b> |
| <a href="design/styles/10-chibi-cute.png"><img src="design/styles/10-chibi-cute.png" width="260" alt="Chibi / cute"></a><br><b>10. Chibi / cute</b> | <a href="design/styles/11-pre-rendered-3d-sprites.png"><img src="design/styles/11-pre-rendered-3d-sprites.png" width="260" alt="Pre-rendered 3D sprites (Blender bake)"></a><br><b>11. Pre-rendered 3D sprites (Blender bake)</b> | <a href="design/styles/12-ink-brush-and-paper.png"><img src="design/styles/12-ink-brush-and-paper.png" width="260" alt="Ink (brush and paper)"></a><br><b>12. Ink (brush and paper)</b> |
| <a href="design/styles/13-4-colour-handheld-pixel.png"><img src="design/styles/13-4-colour-handheld-pixel.png" width="260" alt="4-colour handheld pixel"></a><br><b>13. 4-colour handheld pixel</b> | <a href="design/styles/14-isometric-pixel.png"><img src="design/styles/14-isometric-pixel.png" width="260" alt="Isometric pixel art"></a><br><b>14. Isometric pixel art</b> | <a href="design/styles/15-papercraft.png"><img src="design/styles/15-papercraft.png" width="260" alt="Papercraft"></a><br><b>15. Papercraft</b> |
| <a href="design/styles/16-flat-geometric.png"><img src="design/styles/16-flat-geometric.png" width="260" alt="Flat geometric"></a><br><b>16. Flat geometric</b> | <a href="design/styles/17-comic-halftone.png"><img src="design/styles/17-comic-halftone.png" width="260" alt="Comic book / halftone"></a><br><b>17. Comic book / halftone</b> | <a href="design/styles/18-rubber-hose-1930s.png"><img src="design/styles/18-rubber-hose-1930s.png" width="260" alt="Rubber-hose 1930s cartoon"></a><br><b>18. Rubber-hose 1930s cartoon</b> |
| <a href="design/styles/19-woodblock-print.png"><img src="design/styles/19-woodblock-print.png" width="260" alt="Woodblock print"></a><br><b>19. Woodblock print</b> | <a href="design/styles/20-low-poly-flat.png"><img src="design/styles/20-low-poly-flat.png" width="260" alt="Low-poly flat"></a><br><b>20. Low-poly flat</b> |  |

## How the pictures were made

All 47 pictures are drawn with code on an HTML canvas (no image files, no AI pictures). The code is in [design/source](design/source): `node render.js g 05` redraws genre 5, `node render.js s 12` redraws style 12 (needs Node and Playwright with Chromium).
