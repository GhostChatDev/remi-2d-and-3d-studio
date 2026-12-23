# Hand-over of package "doors" (branch bp/doors, from bp/all 50bac1a)

## 1. proof/arcade/CONTRACT.md, block "The shelf": put these lines in place of its text

Art and add-ons of other people, checked, with licence and credit: `tools/studio.gd -- shelf [words]`, `-- add <item> [game]`. The same in the Godot tools: `studio shelf`, `studio shelf_add`. **One item is one file**, `shelf/items/<name>.json` (`name kind says when look licence credit from commit needs files size_kb use`); older ones still stand in `shelf.json`; both are read together, and a name may stand only once. Whose work may lie there says `shelf/sources.json` (maker, licences, the one commit that was read); anything else turns `test_shelf` red. An item without a `licence` line is refused; CC-BY-4.0, also in a mixed line, needs a `credit` with maker, title, link and licence. An unfinished item file is left out and named (`NOTE left out, not finished: ...`), the rest of the shelf works on. After a change: `shelf/tools/tables.gd` writes the table of `shelf/README.md`. Moves of an animator on RigBody3: `RigClips.add(ShfCarry.rig_clips([...]))`. `shelf/kit/test` is a copy of `kit/test`; a test compares them. `proof/run-tests.sh` runs the tests of the shelf too.

New block after it:

## Is everything here, and is it ugly?
- `tools/studio.gd -- ready` (Godot tools: `studio ready`): Godot 4.7, a picture that is really drawn, Node 18; good to have: Python with Pillow and numpy, ffmpeg, export templates. `ok`, `MISSING` (needed), `not here` (what does not work without it). Exit code 1 only for MISSING. Every new game has its own `tools/ready.gd`. It installs nothing.
- `look judge picture=<png>` or `scene=<tscn> hero=<node>` (Godot tools): measures dark frame, blurred, uneven and mixed dots, bare parts, repeats, straight cuts, small and pale letters, a hero who gets lost, too many shades. In a scene also: words that do not fit into their field, are covered, or lie over each other; a smooth font in a game of hard dots; a figure cut off by its own sheet. A lamp or glow of the hero is not his body. FAULT is red, a hint is not. The answer has the picture with numbered boxes, faults pink, hints yellow. On 63 pictures of games it had never seen 18 of its 23 faults were right, 3 wrong, 2 a matter of taste, and 6 ugly things passed: look at the box before you mend, and never call a clean result beautiful.

## 2. Chapter 44

Table in section 2, two lines more:

| know if this machine has all it needs | `studio ready` | finding out by an error an hour later |
| know what a player would find ugly | `look judge`, then open the marked picture | "no fault, so it is beautiful" |

Section 3, step 6 in full:

6. **Look.** Open the picture and say in words what is there before you say that it is good. Then `look judge` with the same words: it finds what eyes pass over, a frame that does not fill, letters of 1 % of the height, two sizes of dots, a hero with the light of his wall. Open the marked picture and look at each numbered box: about one fault in five is wrong.

Section 5, one line more:

- **A clean `look judge` is no beauty.** It counts what can be counted. It does not see bad drawing, stiff poses, dull light, a boring room; it let holes in a title, a bare horizon and a strip of another picture pass.

Section 7, one line more:

- `look judge` was set on about 260 pictures of this studio and tried once on 34 others of it, then once more on 29 (7 faults: five right, two a matter of taste), all from our own hands. Nobody tried it on games of other people. `studio ready` was tried on one Linux machine without a screen, and with programs taken away; not on Windows or macOS.

## 3. AGENTS.md of the studio (under "Always")

- First on a new machine: `godot --headless -s tools/studio.gd -- ready`. What it calls MISSING comes first. After every change that can be seen: `look judge`, then your own eyes; one fault in five is wrong, and a clean result is no beauty.

## 4. Credits

Nothing of other people was added. `lights` (CC0-1.0) only moved from `shelf.json` to `shelf/items/lights.json`; `THIRD-PARTY` texts are unchanged.

## 5. For the packages that bring new things to the shelf

Kinds that are possible now: also `people`, `sounds`, `letters`. Write your own `shelf/items/<name>.json` and one entry in `shelf/sources.json`; do not touch `shelf.json`. Expect a merge conflict only in `sources.json` and in the generated table (`shelf/README.md`): run `tables.gd` again.

## 6. True findings in games that are not ours to mend here

- `held_moon` in a 1280 x 720 window stands in a dark frame (480 x 270 twice as large fills 56 %).
- `monsters`: dark frame. `net_duel`: letters of 1.0 % of the height in three pictures, one line with contrast 2.0.
- `castle`: the band of the floor repeats every 96 px (98 % alike).
- The first starter: dark frame, dots of 2 and 4 px together, letters of 1.4 %.
- A new `side-action` game of today has no fault any more, but two true hints: words in dots of 4 px beside a picture in dots of 2 px (`starters/side-action/game/hud.gd`, `_big(..., 2.0, ...)`), and 54 to 63 % of the picture with nothing drawn on it. Both belong to package `starts`.
- Every game that shows a small picture in large dots (stretch mode viewport) and writes with the plain Label of Godot gets the fault "letters with soft edges" from now on. That is right; ActText, or a font imported without antialiasing, mends it.
