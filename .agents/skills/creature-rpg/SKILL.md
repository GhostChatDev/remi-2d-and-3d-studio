---
name: creature-rpg
description: Builds a small RPG where you meet, win over and raise your own creatures, with turn battles, maps and drawn sprites. Use when they say "monster collecting", "turn-based battles", "catch and train", "a creature game".
---
# Make a creature RPG

Three small families you could love, battles that are fair by proof, one map to walk. Everything is your own: names, looks, words, the way you win a creature over.

Step 3 is for a shell in the studio folder, all others for one in the folder of the game; `<studio>` stands in its `AGENTS.md`. In an app with tools `node tools/godot/cli.mjs game start` is the tool `game` with `op=start`.

## Do this
1. **First the law** (39 §1). You win a creature by menu, inside the battle, with a song. Nothing is aimed or thrown in the field. Tell the person now: before selling, a lawyer looks at it.
2. **One idea for all creatures,** in five words each: "a mitten that waves", "a sly umbrella". Say them to the person before you draw. 3 families of 2 forms, 5 to 7 types.
3. **An empty game** beside the studio, then go on in its folder:
```
godot --headless -s tools/studio.gd -- new empty ../my-creatures "My Creatures" kits=rpg,sound
```
4. **The book of rules,** `game/<book>.json`: `types`, `moves`, `items`, `songs`, `creatures` in the form of `kit/rpg/tests/mon_small.gd`, read with `MonData.from_files()`. A move named `flail` must be there.
5. **1,000 battles without a picture,** as a test: `problems()` is empty; each type beats as many as beat it; somebody learns every move; `MonBattle.new(a, b, number)` and `turn(MonAi.choose(battle, 0, 2), MonAi.choose(battle, 1, 2))` until `MonBattle.Phase.OVER`. When `needs_new(who)`, call `replace(who, MonAi.next_one(battle, who, 2))`. Families one against one, then the same three against the same three: thinking (2) against not thinking (0).
6. **Draw them** with `MonPaint.creature(recipe, 64, from_behind, frame)`: balls, tubes and plates on 64 x 64, ground at y 60, all look left. Front, back and a second picture come from the one list; the words stand on top of `kit/rpg/mon_paint.gd`. Save all of them four times as big, with a black shape of each, in one picture (`save_png`, no screen needed). Look, mend, again.
7. **Maps are text:** letters and a `legend`, read by `MonMap`: `step()`, `warp_at()`, `wild()`. `MonMap.problems(maps)` in a test. Tile 16 px, picture 240 x 160, walk 1 px a step, a meeting on 11 of 100 grass tiles, none for 4 tiles after the last.
8. **The battle on the screen:** `turn()` gives a list of events; show them one after another. Then play it: `game until "<node>.battle != null"`, `game strip count=9 every=36 to=shots/song.png`.
9. **Then** `MonTeam`, `MonSave`, stories with `MonStory` (`story-and-talk`), `menus-and-saves`, `sound-and-music`. Ours to look at, in `<studio>/proof/arcade`: `games/monsters/scripts/mur_world.gd`, `games/monsters/scripts/mur_battle_view.gd`.

## Good looks like
- Every family wins 35 to 65 % on low, middle and high levels.
- Thinking wins about 90 % against not thinking, teams of three, some 12 turns.
- A weak common creature comes along after 1 to 2 fitting songs.
- As black shapes you tell all creatures apart at once.
- A button ends every line of text at once.

## Traps
- "50 % for everybody" may mean that the type alone decides: in our trial every pair was 0 or 100 %. One against one that is so; the choice lies in teams, so give three creatures early.
- After `turn()` the rules stand at its end. A bar that reads `hp` falls before the blow is told. Use `from`, `hp` and `max` of the event.
- Do not guess event names: they are the `_say` lines in `kit/rpg/mon_battle.gd`.
- 40 creatures before 6 are loved. Four moves each are enough.

## Read more
- `handbook read "39 §1"`: legal care
- `handbook read "39 §4"`: balance, with the numbers of ours
- `handbook read "39 §5"`: maps and walking
- `handbook read "39 §7"`: drawing without an artist
