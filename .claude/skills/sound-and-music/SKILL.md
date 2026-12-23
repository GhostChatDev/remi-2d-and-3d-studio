---
name: sound-and-music
description: Makes sound effects, blows with weight and a tune of the game's own, all by code. Use when somebody says "add music", "the hits sound weak", "sound for the coin", "it is so quiet", or before a game goes out.
---
# Sound and music

Every action is heard in the step in which it happens, and the game has a tune nobody else has.

You cannot hear it, so you measure it, look at it, and ask a person to listen. Calls are for a shell in the folder of the game. In an app with tools, `node tools/godot/cli.mjs test run` is the tool `test` with `op=run`.

## Do this
1. **What is there already?** Play a fight and ask what sounded: `node tools/godot/cli.mjs game eval "SndBox.counts"` after `node tools/godot/cli.mjs game start` and some blows. Hero and foes sound by one line each: `SndLayers.listen(self)`.
2. **Test first,** `tests/test_<sounds>.gd`: do the thing, then `check(SndBox.count("<id>") == 1, "the goal hums once")`.
3. **Whose steps, whose blows?** Give `listen` a style:
   - `SndLayers.listen(self, {"ground": "wood", "land_4": "thud_4 | on_wood_2 +2 @1 | tail_3"})`. All lines: `TABLE` in `kit/sound/snd_layers.gd`.
   - A foe says what he is made of: `"material": "wood"` in `FOE` of `game/data.gd`.
4. **Look at a blow:** sharp left edge, low gold below, a fading tail:
```
godot --headless -s kit/sound/tools/hear.gd -- hit swing land weight=1,2,3,4 material=wood out=shots/hear
```
5. **A sound of your own:** two to five voices, as in `ALL` of `kit/sound/snd_fx.gd`, made when the game starts:
```
var s := SndChip.silence(0.4, SndFx.RATE)
SndChip.voice(s, SndFx.RATE, {"wave": "sine", "f0": 294.0, "f1": 587.0, "bend": 5.0, "len": 0.4, "decay": 6.0})
s = SndChip.finish(s, SndFx.RATE, 0.14)
SndBox.add("<id>", SndChip.stream(s, SndFx.RATE), linear_to_db(0.14 / SndChip.loudness(s, SndFx.RATE)))
```
   Then `SndBox.play("<id>", position)`. The 0.14 is the loudness: step 0.07, menu 0.10, middle blow 0.28, the last 0.38.
6. **The tune** is text, `game/tune.txt`. Keep its lines `voice`, `layer`, `phrase`, `sting won`, `shot finale`, and write new notes: 16 bars, a motif of 3 to 7 notes with one wide leap, each time a little further, one chord the key does not have, the highest note once. The signs: top of `kit/sound/snd_song.gd`. Bake, import, measure:
```
godot --headless -s kit/sound/tools/make_sounds.gd -- res://game/tune.txt
godot --headless --import
godot --headless --fixed-fps 60 -s kit/sound/tools/hear_band.gd -- res://game/tune.res out=shots/hear
```
   **When a layer comes:** `from` and `full` are heat, 0 to 1. The first blow that lands lifts it to 0.35, each one adds 0.10, 0.14, 0.20 or 0.30 by weight; after our chain it is 0.79, 14 s later 0. Sooner: `SndBand.heat(0.5)` when a foe wakes.
7. **A duel, 3D, an empty start:** take `starters/side-action/game/tune.txt` of the studio as the form, bake it, then `SndBand.start("res://game/tune.res")`, `SndBand.heat(0.8)` when health is low, and at each hit of the rules `SndLayers.play("hit", {"weight": 3, "material": "cloth"})`.
8. **A person listens** to `shots/hear/scene.wav`: is the tune bearable after five minutes, are blows above it? Commit `game/tune.txt` and `game/tune.res` together.

## Good looks like
- `make_sounds.gd` ends with "OK" and counts your layers.
- Calm about -19 dB, a whole fight 1 to 3 dB more. Of the peaks only the one of `scene` must be below 0.
- In the table of step 4: weight 1 is 0.1 s long with nothing low, weight 4 half a second, half of it low.
- A miss has only the swing, a hit swing and crack. Ten hits are never the same sound twice.

## Traps
- Without `sting won` and `shot finale` with its pattern the goal and the great blow stay silent, with a warning.
- `bpm` must make whole steps: 90, 100, 120, 144, 150.
- Changed the text and not baked: the old tune plays on, and nothing is red.
- The tune of a new game is ours, in many games. Nobody's song goes in, not even as a placeholder.
- Your honest words: "measured, seen as a picture, not heard."

## Read more
- `handbook read "40 §8"`: a blow in layers
- `handbook read "40 §9"`: music that reacts, what one can hum
- `handbook read "05 §1"`: the list of all sounds a game needs
- `handbook read "05 §4"`: how loud what is
