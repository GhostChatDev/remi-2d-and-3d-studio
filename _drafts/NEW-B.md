# NEW-B: staged text for 03-ART-STYLES.md (styles 26 and 27, a second style-4 picture, table rows)

Put this text in after style 25 (or after the last style entry that is there when you merge). Part 3's heading
("The 24 styles") then needs the new count. Like style 21's picture, these two pictures show their own scene,
not the shared wanderer-fox-tower scene. Our wanderer from that scene still appears in both: on the ground
with the fox in 26, and as the hero in the green ring in 27.

---

### 26. Cozy chunky pixel
![Cozy chunky pixel](design/styles/26-cozy-chunky-pixel.png)

- **Look:** a bright, busy little world you want to live in. Chunky pixel shapes, a thick dark-brown outline on everything (the ground too), a saturated teal sky and leaf greens, and a small story in every corner: someone cooking, someone fishing, a grumpy giant vegetable. Side view, built from stacked grassy ledges. Unlike 16-bit pixel (1) it is daylight-bright, outlines the terrain as well as the characters, and gives people big heads and tiny bodies.
- **Base:** 384x216 (5x) or 320x180 (6x). Tiles 16x16. Villagers 16-20 px tall, with a head about half their height. Leave 40-50 px between ledges so 3-4 layers fit on one screen.
- **Palette:** 48-80 colors in ramps of 3-5 that shift hue: shadows lean purple-brown, lights lean yellow. Teal sky `#2cc0cc`, leaf greens `#2f8e3e` `#4cb84a` `#8ade4e`, warm earth `#6e3e2a` `#97582f` `#bf7a40`, one ink color `#2b1a14`. Each prop gets one strong accent (a red roof, an orange pumpkin, a yellow machine).
- **Outline:** 1 px dark brown (`#2b1a14`), never black, around every character, prop and block of earth, plus a line where grass meets dirt. Far layers (clouds, distant mesas) have no outline and use pale, low-contrast colors.
- **Animation:** idle 2-4 (a blink and a bob), walk 4-6, actions 4-6, at 8-10 fps. Fill the world with small loops of 4-8 frames: water stripes scroll, steam puffs rise, birds hop, leaves fall.
- **Godot:** viewport 384x216, stretch mode `viewport`, scale mode `integer`, default texture filter `Nearest`. Build the ledges with a `TileMapLayer` and a terrain set, so grass caps and edges tile themselves. Waterfalls, steam and smoke are `AnimatedSprite2D` loops or `CPUParticles2D` with a pixel puff texture. Villagers walk on `Path2D` + `PathFollow2D` or run small state machines. Turn on `rendering/2d/snap/snap_2d_transforms_to_pixel` so nothing lands between pixels.
- **Style words:** "cozy chunky pixel art, bright side view, thick 1-pixel dark-brown outline on every object and on the terrain, tiny big-headed villagers, chunky rounded shapes, saturated teal sky and leaf greens, warm brown earth, hue-shifted color ramps, crisp hard pixels, no anti-aliasing, no gradients, stacked grassy ledges full of small details"
- **Example (character):** "{STYLE WORDS}. A tiny baker in a flour-dusted apron with a long loaf under one arm, head as big as the body, waving, full body, centered, 20 pixels tall, flat solid #ff00ff background."
- **Example (background):** "{STYLE WORDS}. Mid layer: a cliff village on three grassy ledges joined by ladders and a rope bridge, a waterfall, round fruit trees, small round doors in the rock, no characters, seamless left and right edges, wide 3:1 image."

### 27. Stylized 3D, top-down
![Stylized 3D, top-down](design/styles/27-stylized-3d-top-down.png)

- **Look:** the soft, toy-like 3D of many mobile action games, seen from a high camera tilted 50-60 degrees down, so you see the tops of things and a little of their fronts. Models are chunky and rounded with 2-3 cel bands per surface. There is soft ambient occlusion where things meet the ground, a contact shadow under every unit, and long, cool shadows from a warm, low sun. Pre-rendered 3D (11) is a side-view bake and low-poly flat (20) has hard facets. This style has round forms, soft occlusion and a top-down view.
- **Base:** 1920x1080, or 1080x1920 for a phone held upright. On screen: hero 70-110 px tall, common enemies 50-70 px, brutes 1.8-2.5x the hero. Hundreds of units must stay readable, so give them big heads or caps and put colored rings on the ground (green for the hero, red for elites and bosses).
- **Palette:** a gently muted world (violet-grey asphalt, sage grass, dusty blue buildings) under saturated game colors: hero ring `#62f04c`, elite rings `#ff4a36`, green and red HP bars, cyan and teal XP gems, and one bright prop color (yellow vans `#f2b632`). Warm light from the top-left. Shadows are cool blue-purple, never plain grey or black.
- **Outline:** none in real 3D. A drawn version can use a thin dark line in each part's own color (2-3 px at 1080p), on units and props only. Edges read by value: top faces lightest, faces turned away darkest, and a light bevel on top edges.
- **Animation:** smooth: run, attack, hit and die loops of 12-24 frames at 24-30 fps. Common enemies can share one shamble loop, each starting at a random frame. Hits get a 2-frame white flash and a small squash; damage numbers pop up and fade in about 0.6 s.
- **Godot (way 1, real 3D):** a `Camera3D` with `projection` set to Orthogonal (`size` about 20-30), tilted 50-60 degrees down, and one `DirectionalLight3D` with `shadow_enabled` on. For the toon look, use a `StandardMaterial3D` with `diffuse_mode` Toon and `specular_mode` Toon, or a `ShaderMaterial` (`shader_type spatial;`) whose `light()` cuts the light into 2-3 bands. Soft AO comes from SSAO in the `Environment` (Forward+ only). On Mobile and Compatibility (Web), bake AO into the textures instead and put a soft dark blob (a `MeshInstance3D` with a `QuadMesh`) under each unit. Draw big hordes with `MultiMeshInstance3D`. HP bars are `Sprite3D` with billboard on, or 2D bars placed with `Camera3D.unproject_position()`. Put the HUD and the touch joystick on a `CanvasLayer`.
- **Godot (way 2, pre-rendered sprites baked to 2D):** model and light the characters in Blender with the same tilted orthographic camera. Render 8 directions (16 for the hero) as sprite sheets, with the toon ramp and AO baked in and the contact shadow as its own sprite. In Godot each unit is an `AnimatedSprite2D` with one animation per direction, picked from the angle of its move vector. The world is 2D (`TileMapLayer` plus prop sprites), with `y_sort_enabled` on the parent `Node2D` so units and props overlap correctly. This is lighter for phones and the Web, but the camera angle can never change. (The bake-kit from style 11, when offered, does the rendering.)
- **Style words:** "stylized 3D mobile game art, top-down three-quarter view from a high orthographic camera, chunky rounded toy-like models, soft cel shading with 2-3 bands, soft ambient occlusion, soft contact shadow under every character, long cool blue-purple cast shadows, warm low sun from the top-left, gently muted world with bright gameplay colors, clean readable silhouettes"
- **Example (character):** "{STYLE WORDS}. Our own ranger: a stocky beekeeper in a mesh hat and padded jacket, holding a brass smoke-puffer, running toward the bottom-left, seen from 55 degrees above, full body, centered, no ground ring, flat solid #ff00ff background."
- **Example (background):** "{STYLE WORDS}, no characters. Ground tile of an overgrown city crossroads seen from the same camera: cracked asphalt, faded lane lines, grass in the cracks, a toppled bus shelter, rubble, square 2048x2048, edges that tile seamlessly."

---

## Add under style 4's entry (after its picture line)

![Hand-drawn cartoon: one hero, four biomes](design/styles/04-hand-drawn-cartoon-biomes.png)

Each biome gets its own color family (cold teal stone, red grass under pink clouds, fresh greens, deep night teal), while the hero and the line work stay the same, so a long game keeps feeling new without a new art style.

---

## Suggested rows for "Which style for which genre"

Every genre already has a row, so each of these replaces that genre's row: the new styles are added and the
styles already listed are kept.

| Genre (02) | Good styles | Why |
|---|---|---|
| 9. Puzzle-platformer | painterly (9), silhouette (7), papercraft (15), cozy chunky pixel (26) | calm thinking pace, strong mood; a cozy world rewards looking around |
| 12. Tower defense | isometric pixel (14), flat geometric (16), chibi (10), stylized 3D top-down (27) | clear board view from above, units readable when small |
| 13. Farming / life sim | cozy chunky pixel (26), 16-bit pixel (1), chibi (10), isometric pixel (14) | warm, cozy, many small items and villagers that read well |
| 17. Survivors-like | stylized 3D top-down (27), 16-bit pixel (1), low-res pixel horror (3), neon (8) | hundreds of units stay readable; ground rings and HP bars do the work, phone-friendly |
| 21. Party RPG | 16-bit pixel (1), chibi (10), 4-colour handheld (13), cozy chunky pixel (26) | many characters and monsters at low cost; a lively village hub |
