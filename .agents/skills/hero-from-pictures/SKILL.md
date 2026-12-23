---
name: hero-from-pictures
description: Turns two painted pictures, or one the person has, into a hero with 25 moves, painted or pixel. Use when they say "use my picture", "here is my character", "draw me a hero", and you can make images.
---
# A hero from pictures

One picture of the whole hero and one of his pieces; Python cuts them, the kit `pic` gives him 25 moves. No picture for each move.

Calls are written for a shell in the folder of the game. `<studio>`: the folder of the studio, it stands in the game's `AGENTS.md`. `<hero>`: his name, as `sedge`. Python needs Pillow and numpy.

## Do this
1. **No tool that makes images, and no picture of the person?** Take `hero-by-code`.
2. **Order.** Who he is, in the person's words. `--cloth`: up to three things that wave. Pink or purple on him: `--key green`.
```
python3 <studio>/tools/pictures/hero.py order --who "a young courier of the salt marsh, white swept hair" --weapon "broad short sword" --cloth "long tail of hair, coat skirt, ochre scarf" --out art/<hero>
```
   They have a picture: add `--have <picture>`; then only the pieces must be made.
3. **Make the two pictures** (in Ghost Code `make_image`) with the printed texts, word for word: `art/<hero>/raw/ref.png`, then `art/<hero>/raw/pieces.png` with the first as reference. Look at the first: seen from the side, facing right, no limb hidden? Show it to the person before you go on.
4. **Cut, then look** at `art/<hero>/raw/sheet.png`: joints in the middle of the round ends, on the right he stands whole.
```
python3 <studio>/tools/pictures/hero.py cut art/<hero>/raw/pieces.png --out art/<hero>
python3 <studio>/tools/pictures/hero.py check art/<hero>
```
   Every answer ends with `next:`. Do that. One bad piece: `order --again shin --why "a foot is on it" --out art/<hero>`, make it, `cut <picture> --only shin --out art/<hero>`. A joint, a size: `joint art/<hero> thigh.from=61,40 head.size=1.08`.
5. **Bake him for a pixel game** such as our start `side-action` (half a minute):
```
node tools/godot/cli.mjs studio kit_add pic
godot --headless --import
godot --headless -s kit/pic/tools/hero.gd -- pack=res://art/<hero> out=art/<hero>_px pixel=72
godot --headless --import
```
   Wear him: in `game/hero.gd` and in `tests/test_rules.gd` the line with `SprSheet.open("res://art/hero")` gets `res://art/<hero>_px`. Leave `art/hero.png` and `game/hero_body.gd` where they are.
   **A painted game,** 1920x1080: no baking, `PicSkin.wear(hero, "res://art/<hero>")` and `skin.light(...)` in every room (43 §6).
6. **See him move.** `node tools/godot/cli.mjs look move combo`, then `run`: open `look_film/combo/film.png`. Painted, live, in a room of ours: `bash kit/look/film.sh combo stage=kit/pic pack=res://art/<hero>`.
7. `node tools/godot/cli.mjs studio check`, commit pack and sheet, show the person the film.

## Good looks like
- `check` says "no problem found by numbers", and the right half of `sheet.png` is the hero of picture 1.
- `hero.gd` says about 375 pictures of 25 moves, at most 40 colours.
- At 72 px you can tell hair, face, coat, legs and weapon apart, and his one eye is dark.
- In the film elbows and knees have no gap; hair and coat trail when he runs.
- He is brighter than the wall behind him.

## Traps
- A front view or a slant can not be cut, and no tool tells you: only your eyes. Order picture 1 anew with it as the reference.
- Cape, beard, or an arm across the body: never `split`; have the pieces made.
- Do not shorten the texts: places, size and ground colour stand in them. Do not cut or blow up a picture by hand.
- After each change of the pack: bake, import, film again.
- He has no picture for the held blow `crush`: write `"clip": "sword_final"` into its line in `MOVES`.
- A told problem that is none: `check art/<hero> --ok upper`, only after you looked at that piece.
- Say it honestly: we tried this with sample heroes painted by code, not yet with a real picture maker.

## Read more
- `handbook read "43 §3"`: from one whole picture, without new ones
- `handbook read "43 §4"`: a picture for each pose
- `handbook read "43 §5"`: faults of the pictures and answers
- `handbook read "43 §7"`: he moves and something looks wrong
