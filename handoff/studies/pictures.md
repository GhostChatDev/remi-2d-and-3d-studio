# The engine, pictures: what decides how a game looks in Compatibility

Sources: `godot-4.7.2` (stable, ed1daf0b) and the owner's fork `godot` (4.9-dev, a7f39f70), both MIT. Paths below are inside `godot-4.7.2/` unless "4.9" stands before them.
Our repo: `/home/user/wt/all`. TRIED = run in Godot 4.7.2, opengl3 on a software GPU (llvmpipe), 480x320. READ = only read. Nothing was tried on a phone, in a browser or on a real graphics card.
Trials (code and pictures): `/tmp/claude-0/s/718680101925/scratchpad/bp/sources/pictures/t1 ... t5`.

## 1. The four faults that colour every 3D picture we make

### 1.1 A light with a shadow is added on the screen, not as light. TRIED
- `drivers/gles3/shaders/scene.glsl` 2773-2798: the base pass (sky light, lamps without shadow, emission) is tone mapped and turned into screen values. 2805-3073: each light WITH shadow is worked out alone, tone mapped alone, turned into screen values alone, then added. Same in 4.9 (scene.glsl 3010-3279).
- `rasterizer_scene_gles3.cpp` 1320-1400 sorts: shadow = own pass, no shadow = base pass. 3321, 3344-3400: the first such light sits in the same draw but is still added after the conversion.
- Measured, same scene, only `shadow_enabled` switched on: grey floor 8c8c8c -> c2c2c2. Coloured scene, floor (129,80,48) -> (170,109,64), skin ball (209,126,87) -> (255,174,122): burnt out, shade next to it looks too dark.
- This is the riddle in `bp/look3d/godot-games.md` ("two suns with shadow burn out to orange"). Negative lamps leaving rings fits the same cause (read only).
- **The cure, TRIED (t3, `true_sum.gdshaderinc`)**: the material gives nothing in the base pass (`ambient_light_disabled, fog_disabled`, ALBEDO 0, no EMISSION) and the one sun with a shadow writes everything in `light()`: sky + floor light + own glow + sun * ATTENUATION, then haze. Sum is then made in light, one tone curve. Result (128,79,48), (189,39,23), (209,126,87), (55,97,42) against the truth without shadow (129,80,48), (189,38,22), (209,126,87), (54,97,42).

```glsl
varying vec3 all_but_sun;  varying vec3 paint_;          // both linear, set in fragment()
void light() {
	if (LIGHT_IS_DIRECTIONAL) {                            // exactly one sun, with shadow
		vec3 sum = all_but_sun + paint_ * LIGHT_COLOR / PI * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
		SPECULAR_LIGHT += mix(sum, haze, haze_amount);
	}
}
```
- Rules that follow: one light with shadow in the scene; other lamps either without shadow (they go to the base pass) or, better, as uniforms added into `all_but_sun` (look1 does it for its two edge lights). If the sun is hidden the material is black: the maker must see to it.
- look1 found the fault itself and mends it another way: `flesh_common.gdshaderinc:69-72` `missing(all, before)` adds the difference in screen values. Works, but carries its own tone curve (`film`), so the Environment must stay on Linear. The one-pass sum is shorter and lets the Environment's curve work. Our other shaders (rig_body, arn_world, war_stone, war_grass) and every StandardMaterial3D have the fault.
- Not solved for plain StandardMaterial3D (shelf models): either sun energy about 0.6 of what one would choose, or a converted material (`convert` step: StandardMaterial3D -> our shader). An overlay that only darkens (`blend_mul`, `material_overlay`) was tried in t1 and drew no shadow with a light of energy 0; not followed up.

### 1.2 ALBEDO and EMISSION are screen values, `source_color` does nothing. TRIED
- `scene.glsl` 2398-2399: after fragment() the engine itself does `albedo = srgb_to_linear(albedo); emission = srgb_to_linear(emission);`. Textures and uniforms are handed over as they are (`material_storage.cpp` 237-263, no conversion). t4: `uniform vec3 c`, `vec3 c : source_color`, vec4, Color or Vector3, with or without default: always the same pixel.
- In `light()` ALBEDO is linear. A **varying or uniform colour used in light() is not**. My first true sum came out pale for that reason; `to_line()` put it right.
- `shader_types.cpp:87`: the constant `OUTPUT_IS_SRGB` is true here, false in Forward+. So a portable shader writes `OUTPUT_IS_SRGB ? to_line(c) : c`.
- EMISSION 2.0 becomes about 5: strong glow colours grow with a power, weak ones vanish.
- Our faults (READ):
  - `arena/shaders/arn_world.gdshader:42,90`, `warden/shaders/war_grass.gdshader:25`, `relay-yard/art/surface.gdshader:30` do `pow(COLOR.rgb, 2.2)` before ALBEDO: turned twice, darker and more garish than the maker's colours. They were tuned by eye, so mending needs new values and new pictures.
  - look1 `flesh_skin.gdshader` / `flesh_cloth.gdshaderinc`: `texture(colour)` marked source_color goes into the light sum unconverted, though the comment says "true (linear) light". Skin gets paler and flatter than its texture. Tell whoever builds the people kit; the look must then be judged anew. Not tried there.
  - All mixing of paint in fragment() (`mix`, `*=` shade in folds) happens in screen values here. Fine for a painted look, but not the same picture in Forward+.

### 1.3 The range above 1.0 is cut before the tone curve. TRIED
- `rasterizer_scene_gles3.cpp` 2400-2420: adjustments, glow, SSAO, 3D scaling switch on a post pass; then the curve runs there. 2465-2469: the picture is stored with room up to 4.0 only when **glow is on**; otherwise it is cut at 1.0 first.
- Sun energy 5, Filmic, white 6: no post pass dedede, a ball with form. `adjustment_enabled` without glow: d5d5d5 everywhere, the ball is a flat disc. With `glow_enabled = true, glow_intensity = 0.0`: dedede, form back. With `viewport.use_hdr_2d = true`: same.
- `warden/scripts/war_quality.gd:9,27`: level "low" sets `glow_enabled = false`, adjustments stay on -> bright places cut off. Better: keep glow on, intensity 0 (cost of glow buffers stays; not measured), or adjustments off as well.
- A viewport with `transparent_bg` stores 8 bits, no range at all (`texture_storage.cpp` 2535-2571): `look_clip.gd:107`, `look_eye.gd:130`, `spr_bake.gd:50`, `bridge_frame.gd:107`: glow with threshold 1 cannot show in those pictures. READ.
- With glow the range 0..1 has a quarter of the steps of 10 bits: bands in dark skies. `use_debanding` does nothing (`Viewport.xml:467`). Cure: one line of noise in our last pass, from `sky.glsl` 134-138 (`interleaved_gradient_noise`, amplitude 1/255). READ.

### 1.4 A plain background colour gets four times too bright with glow. TRIED, mended in 4.9
- Clear colour is not scaled: `rasterizer_scene_gles3.cpp` 2788-2789; 4.9 has the missing line (2671-2673). `Color(0.1,0.1,0.15)`: 191926 without, **6c6c9c** with glow.
- Our three makers use BG_COLOR + glow (`arn_stage.gd:126,139`, `war_mood.gd:50,54`, `yard.gd:108` + `style_3d.gd:90`). arena and warden hide it behind a dome; relay-yard not checked. Cure now: background through a sky material or dome, or colour * 0.25 while glow is on.

## 2. Shadows
- `shadow_blur` does nothing. TRIED: 0.0 against 8.0, not one pixel differs. Only a default in `light_storage.cpp:88`. Set in vain in `arn_stage.gd:117` and look1 `l1_yard.gd:35`.
- What works: project setting / `RenderingServer.directional_soft_shadow_filter_set_quality` and the size of the shadow picture. Quality 0 = 1 look, 1-3 = 5 looks, 4-5 = 13 looks, always at fixed steps of 1-2 texels (`scene.glsl` 1388-1432). So **smaller atlas = softer**. TRIED: SOFT_HIGH + atlas 1024 over 30 m gives a wide soft edge, but the steps of the filter show: aim at 1-2 cm per texel for near, or a dither.
- On phones the default is quality **0, hard** (`rendering_server.cpp:3676, 3680`), atlas 2048. No game of ours sets it (`proof/arcade/project.godot`): hard steps on every phone.
- `SHADOW_ORTHOGONAL` one look-up; PSSM4 costs four looks for every pixel. Omni shadow: one look, never soft. No projector pictures, no light size (PCSS). READ.

## 3. Post pass and glow
- Order (`shaders/effects/post.glsl`): glow by SCREEN -> linear -> SSAO -> curve -> brightness -> screen -> contrast -> saturation -> colour table. The table needs `adjustment_enabled`.
- Glow: fixed 4 sizes (1/2 to 1/16). Only intensity, bloom, hdr_threshold, hdr_scale, luminance_cap count. TRIED: strength 2, additive, other levels = byte-identical picture. `arn_stage.gd:141,144` set two of them in vain. A wide halo needs own work: a blurred quarter-size picture.
- **2D glow works**. TRIED: Environment BG_CANVAS + glow + `rendering/viewport/hdr_2d` (or `viewport.use_hdr_2d = true`), colours above 1 (`Color(2.5,1.2,0.4)`): a real halo round only the hot things, and AgX over the whole 2D picture. Without hdr_2d: no glow at all, not even with threshold 0.75. Our 2D kits use painted halos and additive cards (`feel/fx_pulse.gd:19`). Look out: pixel games need the halo in the large picture, not the small one; HDR 2D blends in linear light, so half-transparent things look different. Memory 8 bytes per pixel; phone cost not measured.
- SSAO works in Compatibility ("S4AO", `shaders/s4ao*_inc.glsl`), only `ssao_enabled, radius, intensity` are read (`rasterizer_scene_gles3.cpp` 2990-2997). TRIED: radius 2, intensity 4: thin dark line at the feet, darkens sunlit places too, no blur. Good as small contact dark, no replacement for a painted one.
- Tone curves all there, AgX too (`tonemap_inc.glsl` 115-165). TRIED with the true sum: AgX keeps red red and skin skin at sun 3.0; Filmic turns it yellow. Today arena uses Filmic, warden Linear.

## 4. Limits, with numbers
| what | number | where |
|---|---|---|
| lamps per thing (omni, spot, area: each) | 8 (project setting) | `rendering_server.cpp` 3808-3810 |
| lamps in view | 32 | same |
| **2D lights per item** | **15**, the rest vanish. TRIED: 24 lamps on one wall, 9 dark | `rasterizer_canvas_gles3.cpp:860` |
| reflection probes per thing | 2 | `scene.glsl` 2446-2462 |
| 3D screen texture | one copy after the solid things, **no small copies**: `textureLod(...,4)` in a spatial shader shows it sharp. TRIED. In 2D the small copies are made and blur works. TRIED | `render_scene_buffers_gles3.cpp` 462-535, `texture_storage.cpp` 3657-3741 |
| CanvasGroup / screen texture | each group breaks the batch and clears or copies the whole picture | `rasterizer_canvas_gles3.cpp` 465-545 |
| screen texture in 2D | copied once, then kept: the second effect does not see the first without a BackBufferCopy | same, 440-452 |

2D wall in one big rect with more than 15 lamps: cut the wall in pieces. `fx_ink`, `pic_doll` build a polygon buffer on every redraw (`request_polygon` 2424): fine for a few, not for hundreds.

## 5. Does nothing in Compatibility (all silent or a line in the log once)
shadow_blur, light_angular_distance, light_size, light_projector, AreaLight shadow (error) | glow_strength, levels, normalized, mix, map, blend_mode | SDFGI, SSIL, SSR, volumetric fog, FogVolume, auto exposure, DOF | fog aerial perspective on things (only sky) | subsurface, transmittance | Decal (**later: 4.9 has it**, `scene.glsl` 2467-2544) | particle trails, sub-emitters, emit_particle, SDF colliders, vector fields (`particles_storage.cpp` 303-392, 674, 707) | GeometryInstance3D.transparency, visibility range fade | msaa_2d, FXAA/SMAA/TAA, debanding, FSR.
An agent sets them, sees no error and thinks it is done. A check of 60 lines can say it: **"shadow_blur does nothing here; use the project setting ..."**.
Works though many think not: AreaLight3D, SSAO, AgX, height and depth fog, sun scatter in fog, reflection probes, lightmaps with bicubic filter, stencil, clearcoat, anisotropy, backlight, 2D distance field, DrawableTexture2D, hdr_2d.

## 6. Built anew because the engine lacks it
- **Marks on the floor and walls** (blast, target ring, blood-free dirt, puddles). TRIED (t3 `decal.gdshader`, 25 lines): a box, `cull_front, depth_test_disabled`, reads the depth picture, turns it back into the place in the box, fades by height and by the angle of the surface (the two fades from 4.9 scene.glsl 2482-2486). Lies on floor and ball. Normal from dFdx needs `faceforward`. Limits: draws on fighters too (leave out by height or draw before them), unshaded unless multiplied, no smooth edges with MSAA at borders (not checked). Our `arn_crack` is a flat card on flat ground.
- **Traces that stay** (steps in snow, sand, scorched earth, wiped dust). TRIED: `DrawableTexture2D.setup(512,512,...)`, `blit_rect(rect, brush, colour, 0, material)` with `shader_type texture_blit; render_mode blend_sub`; the ground shader reads it. No SubViewport, no redraw of old marks. The engine calls it "experimental". 24 marks 81 ms the first time on a software GPU (with shader compile): warm it up at load.
- **2D lamp with soft shadow, light shaft and contact dark in one shader**. TRIED (t3 `sdf.gdshader`): `LightOccluder2D.sdf_collision`, `texture_sdf()`, 48 steps. Shade grows softer with distance, dark line where things meet the wall. Faults: small dark dots along the rings (step rule; needs a floor on the step or a dither), distance field limited to the screen + oversize, cost not measured. Not for our stepped pixel light (`stg_light` is better there); for painted 2D rooms.
- **Soft window light**: AreaLight3D, new in 4.7. TRIED: 0.6x2 m, warm, real long falloff on floor and boxes, no shadow. Also a long soft gleam on wet floor and metal (READ). It belongs to the base pass, so lamps + shadowed sun add on the screen (1.1).
- **Haze that takes the sky's colour**: `sky.glsl` has it, things don't (block commented out in `fog_process`). In our true sum it is one `mix` with two colours by height and the way to the sun. look1 `l1_back.gdshaderinc veiled()` has it already: share it.
- **Bicubic look-up** for small light pictures, masks, far views: `scene.glsl` 2125-2180, 4 looks, 30 lines. READ.

## 7. Faults in our kits against the engine
1. `kit/rig/rig_body.gdshader` light(): `lit` holds ATTENUATION, then the sum is multiplied by ATTENUATION again: the coloured `shadow_tint` can never show in a cast shadow, lamps fall off with the square. Cure: second factor `LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION`, or the true sum. READ.
2. `rig_body` rim and glow as EMISSION (screen values, see 1.2): `* 2.2` grows to about 5.7. READ.
3. arn_stage: shadow_blur, glow_strength, glow_blend_mode set in vain. TRIED.
4. war_quality low: glow off cuts the bright end. TRIED in the small scene, not in the game.
5. No project setting for shadows on phones. READ.
6. Chapter 27 says 8 lamps, but nothing about 1.1-1.4, the dead switches, SSAO, AreaLight3D, 2D glow.

## 8. What only comes with 4.9 ("later")
Decal nodes (8 per thing), right background colour with glow, softer smallest roughness, corrected colour of reflections. The adding of shadowed lights on the screen stays as it is, so 1.1 is worth building.

## 9. Not checked
Phones, browsers, real graphics cards, speed of anything; sky reflections above 1.0; Polygon2D skinning; MSDF text; Line2D; Parallax2D; visual shader nodes (they write the same shader text); 4.9 particle changes.
