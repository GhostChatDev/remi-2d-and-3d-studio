# Study: motion, physics, sound, input of the engine against our kits

Read: `godot-4.7.2` (the engine we use) and `godot` (the owner's fork, 4.9-dev), both MIT ("Copyright (c) 2014-present Godot Engine contributors, 2007-2014 Juan Linietsky, Ariel Manzur"). Ours: `/home/user/wt/all` at 394dfb7, the sound package in progress `/home/user/wt/band`.
Paths below: engine files from the root of `godot-4.7.2`, ours from `proof/arcade`. Trials: `/tmp/claude-0/s/718680101925/scratchpad/bp/sources/motion/` (`web`, `step`, `rig`, `spring`, `sync.py`), all in Godot 4.7.2.

## 1. In short
1. **In the browser our layered sound is wrong.** Every sound that goes through `AudioStreamPolyphonic` loses its pitch, the volume and place of its player, all bus effects, and cannot be stopped. The band plays false notes there, the hall of `SndAir` is not heard. Proven in Chrome.
2. **On every screen that is not 60 Hz (90 Hz phones, 120 and 144 Hz screens) our games judder**, and the painted hero's planted foot trembles. Proven. The engine has the cure, but it only moves nodes, not bones: turning it on alone makes a 3D foot slide worse. Proven.
3. Our action, fight, rig and net rules are sound against the engine. `RigPose` (two-bone IK) and `RigTails` need no replacing; the engine's spring bones are worth having for bodies that are not ours.
4. Nothing important for us is only in 4.9.

## 2. Sound in the browser (the gravest find)
**How the engine does it.** `audio/general/default_playback_type.web` is 1 = "Sample" (`core/config/project_settings.cpp:1755`): the browser plays the sound itself, not the engine's mixer. For an `AudioStreamPolyphonic` the engine then builds a sample playback in `scene/resources/audio_stream_polyphonic.cpp:241-263` and sets stream, offset, volume and bus, **but never the pitch** (`servers/audio/audio_stream.h:50` leaves 1.0), and takes the bus from its own argument (default "Master"), not from the player. Effects do not exist for samples (`doc/classes/ProjectSettings.xml:486`).

**Trial `web/`:** a tone of 441 Hz, asked for at double pitch, exported with the web template without threads (as ours), heard with an analyser in Chrome.

| Asked | heard with the default | heard with PLAYBACK_TYPE_STREAM |
|---|---|---|
| polyphonic, pitch 2.0 | **441 Hz, wrong** | 883 Hz, right |
| polyphonic, player at -40 dB | **full loudness** (0.526) | quiet (0.0027 instead of 0.274) |
| polyphonic, an effect of -40 dB on the master | **no effect** | works |
| polyphonic, player stopped | **sounds on** | not measured |
| plain player, pitch 2.0 | 883 Hz, right | |
| plain player, the same effect | **no effect** | |
| bus "Sfx" muted | silent | silent |

**What that breaks here** (neither `project.godot` nor any code names a playback type):
- `kit/sound/snd_band.gd:297`: notes are made from samples three half tones apart and put in tune by pitch, so in the browser a note can be a half tone off. `kit/sound/snd_layers.gd:295`: no pitch, no left and right, no quieter blade under the blow (`_make_room`), stopped voices sound on.
- in `/home/user/wt/band`: `snd_talk.gd:171` (speech all on one pitch), `snd_air.gd:188` and the reverbs of `:129` and `:155` (no hall), `snd_layers.gd:315`, `snd_band.gd:297`.
- the hard limiter on the master (`snd_layers.gd:351`) does not hold back samples.
- The loops of the band (`AudioStreamSynchronized`) are right: they cannot be a sample and go through the mixer already.

**Cure.** Give the type and the bus: `play_stream(s, from, db, pitch, AudioServer.PLAYBACK_TYPE_STREAM, player.bus)`, and `player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM` in `SndBox.make_player` so that effects hear the hall. Do it in code: a kit brings no project file.
**Price.** Trial `late.cjs`, from play() to sound, on this crowded machine: stream 30 to 83 ms, middle 71; sample 24 to 75 ms, middle 61. Two of seven streams came after 370 and 440 ms, when the machine stuck. The engine's text warns of just that (crackling). Not checked: a real phone. So keep one switch, `SndBox.browser_mixes`, on by default.
**Guard.** `proof/web-play.cjs` has a step `sound` that only knows the peak. Let it also tell the strongest pitch, and test one note of the band in the web build.

## 3. Motion on screens that are not 60 Hz
**How the engine does it.** `main/main_timer_sync.cpp:349` (`advance_core`) gives each picture 0, 1 or more steps; at 60 Hz a tolerance of half a step (`physics_jitter_fix` 0.5) keeps it at exactly one. At 90 Hz the pattern is 1,1,0; at 144 Hz 1,0,0,1,0. `Engine.get_physics_interpolation_fraction()` says where between two steps the picture is. With `SceneTree.physics_interpolation` the renderer mixes the last two places of nodes (`servers/rendering/renderer_canvas_cull.cpp:352-356`), of Camera2D (`scene/2d/camera_2d.cpp:56`) and of Camera3D with its lens (`scene/3d/camera_3d.cpp:71-77`). **Bones are not mixed** (`scene/3d/skeleton_3d.cpp:405` sends the pose of the last step; there is no word of interpolation for poses in that file).

**Ours.** Off everywhere. All actors, cameras and poses move in `_physics_process`. Only `kit/pic/pic_doll.gd:206-228` mixes, and only the shape of the hero, not his place.

**Trial `step/`** (a hero who runs 8 px a step, drawn as PicDoll does it; `--fixed-fps` gives the exact pattern of a screen):

| Screen | body, px a picture today | planted foot today | with engine interpolation |
|---|---|---|---|
| 60 | 8 8 8 8 | stands | stands, 8 8 8 |
| 90 | 0 8 8 0 8 8 | **jumps 608, 603, 605** | stands, 5 6 5 5 6 |
| 120 | 0 8 0 8 | **jumps 608, 604, 608** | stands, 4 4 4 |
| 144 | 0 8 0 0 8 | **jumps 607, 603, 608, 605, 601** | stands, 4 3 3 4 |

**Trial `rig/`** (RigBody3 walks 30 mm a step; middle jump of the planted foot from picture to picture, 90 / 144 Hz):

| | body goes on | planted foot |
|---|---|---|
| today | 0 to 30 mm, uneven | 2.8 / 1.6 mm (rolls, as the clip has it) |
| engine interpolation, nodes alone | 20 / 12.5 even | **14.9 / 14.9 mm: it skates** |
| nodes, and bones mixed by us | 20 / 12.5 even | 2.7 / 1.7 mm |

So our own advice "turn on physics interpolation if you see jitter" (`04-FEEL-AND-MOTION.md:164`, `08-GODOT-TECH.md:217`) is right for smooth 2D, wrong for step-posed 3D bodies, and doubtful for whole-pixel pictures (figure and room would be rounded apart; not tried).

**Three smaller faults in `pic_doll.gd:212`** (`_fast_screen`):
- `screen_get_refresh_rate()` answers -1 in the browser (`platform/web/display_server_web.cpp:1303`): there nothing is mixed on a fast phone.
- On Linux each call asks the display server twice over the wire (`platform/linuxbsd/x11/display_server_x11.cpp:1857, 1868`), and it is called once or twice a picture for every doll.
- The rate of the screen is not the rate of the game. Better: `Engine.get_frames_per_second() > 66`, read once a second.

**Rules for the cure**
1. Under about 66 pictures a second leave all as it is: mixing shows everything up to a step late, and at 60 Hz there is nothing to win.
2. Above: `get_tree().physics_interpolation = true` and `Engine.physics_jitter_fix = 0.0`. The engine sets the second one itself only when the project setting is on at the start (`scene/main/scene_tree.cpp:2096`), not when it is switched on later.
3. Only for smooth pictures (`ActPixelView.smooth`) and 3D. Pixel pictures stay as they are.
4. A jump (door, new round, camera cut, `ArnCamera.cut`) needs `reset_physics_interpolation()` on that node after its place is set. A node that enters the tree is reset by itself.
5. `ActBody.show_picture` writes straight to the renderer (`act_body.gd:281`): that is fine, the mixing happens in the renderer.
6. Bones: keep the last two sets of `local` and `hips_at`, and in `_process` `slerp` them by the fraction (25 lines, seed in `rig/f.gd`). Rules, `joint()` and hit data keep reading the step.

**Phantom Camera of our shelf** sets `Engine.physics_jitter_fix = 0` for the whole game when it starts (`shelf/addons/phantom_camera/.../phantom_camera_manager.gd:79`), without turning interpolation on. My Python copy of `main_timer_sync.cpp` (`sync.py`, without the delta smoother): on a screen of 59.94 Hz whose clock trembles 1 ms, 248 uneven pictures a minute instead of 4. A game that takes this add-on on 60 Hz stutters. The figures are a model, not a measurement on a screen.

**After a hitch** the engine plays up to 8 steps in one picture (`main/main.cpp:4955-4959`): in a fight that is 8 steps in which nobody sees or answers. With 3, the game waits instead; phones down to 20 pictures a second still run at full speed.

## 4. Weight of fighters: springs, feet, looks
**Spring bones** (`scene/3d/spring_bone_simulator_3d.cpp:1820-1879`), for each bone and step `d` in seconds:
```
next = tail + (tail - old) * (1 - drag) + rest_way * stiffness * d + gravity_way * gravity * d
next = limit to the length of the bone; out of balls, capsules and planes; limit again
```
- **Trap:** the middle part has no `d` in it, and the default clock is the picture (`scene/3d/skeleton_3d.h:191`, IDLE). The same ponytail swings on 0.37 m at 30 Hz, 0.33 at 60, 0.27 at 144. With `skeleton.modifier_callback_mode_process = PHYSICS`: 0.33 on every screen. Proven (`spring/n.gd`).
- Put the simulator under the skeleton first, then set bone names: before that they are not found and nothing swings, without a word (I fell into it).
- After a teleport `reset()`, or the hair is thrown.
- **Against ours.** `kit/rig/rig_tails.gd` does the same step by step (its PULL 0.0042 is gravity 0.25, its DRAG 0.90 is drag 0.10), knows thighs and floor, and is right. Cost: `RigTails` 40 to 60 us for 4 to 12 bones of a body (measured); the engine about 50 us for 96 bones, 70 with a ball (whole program, 6,000 steps, rough). So ours stays for our bodies; the engine's is for many bones (`people`: beard, long hair, skirts; `beast`: manes, ears, tails) and for shelf models with bones of their own.
- Order matters: all modifiers run once, in the order of the children, and their result is taken back before the next step (`skeleton_3d.cpp:310-331, 408-416`): `get_bone_global_pose` outside `modification_processed` gives the pose **without** springs. A trail or a hit box that asks a sprung bone gets the wrong place.

**IK.** 4.7.2 has TwoBoneIK3D, FABRIK3D, CCDIK3D, JacobianIK3D, SplineIK3D, LookAtModifier3D, AimModifier3D, BoneTwistDisperser3D, LimitAngularVelocityModifier3D; the old SkeletonIK3D is not to be used any more.
- Have: exact two-bone IK in `kit/rig/rig_pose.gd:134` (`_reach`), with soft stretch, smallest fold and pole; hands to a place (`rig_body3.gd:176`). Nothing to gain for our 27 bones.
- Missing: **feet on uneven ground.** `RigPose._leg` keeps the sole above the plane y = 0 of the body (`rig_pose.gd:151-164`), so on the steps and slopes of `games/warden` one foot hangs in the air or sinks. Our own channel LF / RF takes a height: give the body the two heights of the floor, sink the hips to the lower foot, tilt the feet to the floor. No engine node needed.
- `LookAtModifier3D` has the good rules for heads: a limit angle, a damping towards the limit, and a timed way over when the target passes behind (`look_at_modifier_3d.cpp`, "Detect flipping"). Our `PicDoll._look` uses a plain 0.15 a step; contract `people` / `weight` can take the idea.
- `beast.body3`: TwoBoneIK3D for legs, SplineIK3D along a Path3D for snakes, FABRIK3D for necks and tails. Not tried.

**Root motion, blend spaces, AnimationTree:** nothing for us. Our clips are places by phase, so frame data rules. An AnimationPlayer of a shelf model must run on MANUAL with `advance(1.0 / 60.0)` in the step, or it runs by the picture and not by `ActStep`.

**2D skeleton modifications** (`scene/resources/2d/skeleton/`): marked as experimental, in 4.9 only the jiggle file differs (not read); `FxRope`, `PicChain` and `DrwBody` are better for us.

**Easing.** Exact, `scene/animation/easing_equations.h`: Back `t*t*(2.70158*t - 1.70158)`; Elastic in `-(2^(10(t-1)) * sin((t-1 - 0.075) * 2pi / 0.3))`; Spring out `(sin(t*pi*(0.2 + 2.5 t^3)) * (1-t)^2.2 + t) * (1 + 1.2 (1-t))`. Usable in steps without a Tween node: `Tween.interpolate_value(from, change, step, steps, trans, ease)`. A Tween node itself runs by the picture unless `set_process_mode(TWEEN_PROCESS_PHYSICS)`, and never stops for `ActStep.freeze`.

## 5. Bodies: move_and_slide
Read in full, 2D and 3D. The change to 4.9 is names only. Rules that matter:
- It takes the length of the step by itself (`character_body_3d.cpp`, first lines), so a second call in one step is allowed; the own guess in `games/net_duel/haul/nh_walker.gd` does no replay, it shifts places, and is right.
- Snap to the floor happens only if the body stood on the floor before **and** does not go up. After a jump by hand (`speed.y` > 0) there is no snap: `war_actor.gd:161` is right.
- A platform is ridden with its speed at the point of the feet; the speed is added on leaving, also downwards, unless `platform_on_leave` says ADD_UPWARD_VELOCITY. Good default for jump games: ADD_UPWARD_VELOCITY.
- 2D: `ActHero` has whole-number collision of its own; the engine's floor snap and one-way margins do not touch it. Have, and better for pixels.

## 6. Input
- `Input.is_action_just_pressed` in a step is true for the first step after the event (`core/input/input.cpp:1035, 439`): a press between two pictures is never lost; `ActInput.read()` is right.
- Keys are handed over once a picture. On a slow phone two steps then share one state. `input_devices/buffering/agile_event_flushing` hands them over before each step (`main/main.cpp:4973`); the engine says "only on Android".
- `use_accumulated_input` only joins mouse and finger moves; for drawing or aiming with a finger turn it off. No kit needs it.

## 7. Sound: exact facts for the kits
- The mixer works in blocks of 512 samples = 11.6 ms (`audio_server.cpp:1531`). A sound starts at a block, so blow and sound are true to about a step.
- Layers of one blow can fall into two blocks, 11.6 ms apart, when the sound thread wakes between two `play_stream`. `AudioServer.lock()` / `unlock()` are open to scripts (`audio_server.cpp:2083`) and drivers hold the same lock while they mix: two lines around the loop in `SndLayers._physics_process`. Read, not heard.
- `AudioStreamPlayer2D/3D.play()` only starts at the next inner step (`scene/2d/audio_stream_player_2d.cpp`, NOTIFICATION_INTERNAL_PHYSICS_PROCESS); `SndBox` calls it deferred, after the step, so by the code its sounds with a place come one step later than flat ones. My trial could not show it (the dummy driver works in 93 ms pieces). `SndLayers` calls at once and is better off.
- `set_stream_volume` of a polyphonic stream jumps in 4.7.2 instead of gliding (`audio_stream_polyphonic.cpp:155` overwrites the old value that `:170` needs): it clicks. Mended in 4.9 (later). We don't use it: keep it so, fade by the player.
- `AudioStreamSynchronized` mixes the same number of samples of every layer (`audio_stream_synchronized.cpp:218`), so layers stay in step in any format if rate, length and loop points are equal. **Question of the plan for contract `sound`:** QOA is fine; IMA-ADPCM is not, it cannot be started in the middle (`audio_stream_wav.cpp:79`), and `SndBand._come_back` does that.
- Hard limiter: looks 2 ms ahead, that is its whole delay. Fine.
- `AudioServer.get_output_latency()`: 15 ms asked for on desktop, 50 in the browser (`main/main.cpp:2845-2847`), 88 measured there. A blade whose blow is known before (`SndLayers`, `touch`) can begin that much earlier; the blow itself cannot.
- Not used and not needed: AudioStreamInteractive (our band decides on bars itself), Playlist, compressor with side chain (the band ducks by rule), phaser, chorus.

## 8. Net, navigation
`NetRollback` stands well with the engine: whole numbers, own step, no engine physics. The engine's synchronizer (`games/net_duel/haul`) sends at most 1,350 bytes a packet (`modules/multiplayer/scene_replication_interface.h:93`); ours are far below. For online games the engine advises `physics_jitter_fix` 0 with interpolation on; the time sync of `NetRollback` makes that unnecessary. Navigation: nothing found that a kit does against it; not read in full.

## 9. Only in 4.9 (later)
Trail3D / LineBase3D (we have `RigTrail`), AnimationNodeObserver, BoneSpaceAdjuster3D with `set_bone_skin_scale` (one mesh for many builds of people), `AudioStreamPlaybackSynchronized.get_playback`, touch pads of controllers, the polyphonic glide.

## 10. Not checked
A real 90 / 120 / 144 Hz screen, a real phone, Safari and Firefox; any sound by ear; engine IK nodes; `SndLayers` itself in the browser (the same call in a small project instead); whether interpolation is good for whole-pixel pictures; FTI with a SubViewport of `ActPixelView` (Camera2D read only).
