# {{title}}: a 3D adventure

`godot` plays it. `godot --headless -s tools/studio.gd -- check` before every pull request. A SCRIPT ERROR is red, also with exit code 0.

| You want | Change |
|---|---|
| speed, jump, blows, foes, colours, camera, words | `game/data.gd`; what each does: `GUIDE.md` |
| the land | `LAND` and `THINGS` in `game/data.gd`: rows of signs, seen from above |
| another hero or foe | a recipe: `{{studio}}/people/*.json`, then `python3 {{studio}}/tools/pictures/people.py <recipe> game=. glb=art/hero.glb` (Blender once: `node {{studio}}/tools/setup.mjs blender`) |
| another thing | a recipe: `{{studio}}/things/*.thing.json`, then `node tools/godot/cli.mjs blender make recipe=<it> to=art/<name>.glb` and a line in `THING` |
| the look | `game/toon.gd` (tones), `game/line.gdshader` (the thin line), `game/toon.gdshader` (white touches) |
| sounds | `SndBox.play`, `SndLayers.play` (kit/sound) |

Read next in the studio: `21 §1-5` moving and camera, `29 §2-4` levels, `27 §1-2` light, `36 §2-3` how a blow feels.
Rules: kits in `kit/` stay unchanged. Every number has a name. Never weaken a test. Own names and shapes only.
