# What lay only in the builder's container on 27 December 2026
No PR, never merge this. The code of the painter is in the studio: `tools/pictures/arcade` (main, and #39).

- `sheets/<who>+.png/.json`: all 57 moves of nine heroes for side-action, in full colour, packed by `sheet.py`; the JSON has where hands and feet are. Raw paintings (6.7 GB) are not kept: they are these, unpacked.
- `bones/`: the moves as bones, input of `bake.py`. `all_hero+` = side-action with arts and dance, `du_hero` = duel (only the clips of `du_hero.clips`), `rs_hero` = run-and-shoot, `arts`, `cheer`; the foes' are there too.
- `tools/`: scripts of the desk, with paths of that container (`S=...`): change them first. Queue: `queue10.sh`, one sheet: `full9.sh`, pack: `pack.sh`, films: `filmA.gd` + `actfilm.sh` + `cutfilm.py`, browser: `cards.cjs`, `hero.cjs`, zoom on hands: `hands.py`, `key.sh`, `hz.py`.
- `leftovers/`: small unpushed changes of older branches, only to look at.

Paint one sheet (Blender 5.3.1 as Python module, 4 cores, about 10 minutes for side-action):
`python3.13 -B bake.py rook bones/du_hero.json out part=0/4 clips=$(cat bones/du_hero.clips)` (parts 0 to 3 side by side), then
`python3 sheet.py out bones/du_hero.json sheets/rook-duel`, then `python3 web/remi/tools/heroes.py rook duel sheets/rook-duel bones/du_hero.json`.

## Next, in this order, after 31 December 10:00 UTC
1. Duel and run-and-shoot for Remi, Rook, Vesper, Mira, Bram, Ysa, Tin, Nettle (none is painted; until then the page lends the Wanderer).
2. Hands with fingers for the seven others: paint side-action and arts anew.
3. New small pictures of the kinds (`web/remi/page/kinds`, `card.jpg`).
4. The arts in castle, duel, run-and-shoot, endless-run; `test_arts` and `test_magic` run only in side-action.
5. Five looks: branch `claude/five-looks`, `proof/vista`. Built-in volumetric fog and depth of field do not exist in the web renderer, so rays, haze and lens are shaders of our own. Into `adventure`, then measure on a phone.
6. adventure: foes 2 m from things, fade what stands between camera and hero, greens and a path, kit pin (ask for the hash).
7. 3D on the page: branch `claude/three-on-page`, unfinished. Then places by code, character maker, sound, phones and apps.
