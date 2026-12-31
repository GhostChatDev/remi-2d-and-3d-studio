# {{title}}: first person, two sides, rounds

`godot` plays it. `godot --headless -s tools/studio.gd -- check` before every pull request. A SCRIPT ERROR is red, also with exit code 0.

| You want | Change |
|---|---|
| weapons, prices, recoil, money, rounds, how clever they are, words | `game/data.gd`; what each does: `GUIDE.md` |
| the town | `TOWN` in `game/data.gd`: rows of signs, seen from above. `test_rules` wants: no side sees the other from where it begins |
| what a house looks like | `_front()` in `game/town.gd`; stone and wood: `python3 {{studio}}/tools/sculpt/ground.py out=art plaster` |
| the rules of a round | `_round_step()` in `game/main.gd` |
| what the others think | `game/mind.gd` |
| how a gun feels in the hand | the end of `game/player.gd`; how others hold it: `_pose()` in `game/body.gd` |
| another gun | `modern()` in `{{studio}}/tools/sculpt/things/guns.py`, then `make.py guns:<it>` and `guns:<it>-bare`, a line in `GUNS`, one in `SHOP`, one in `FORE` (`game/body.gd`), one in `SHOTS` (`game/noises.gd`) |
| another soldier | `LOOKS` in `{{studio}}/tools/sculpt/people/squad.py`, then `make.py squad:<it>` |
| words over the picture | `game/hud.gd` |

Tools for all of it: `node tools/godot/cli.mjs help`. See it without playing: `tools/film.gd`. Who wins, in numbers: `tools/balance.gd`, before and after every change of town, guns or rounds.

## Next jobs
| Job | Sections (in the studio: `{{studio}}`) |
|---|---|
| Light, look | 27 §1-2, 25 §1-3 |
| Levels | 29 §2-4 |
| Sound, menus | 30 §1-2 |
| Playtest, balance | 14 §1-4 |

Rules: kits in `kit/` stay unchanged. Every number has a name. Never weaken a test. Own names, maps, guns and looks only: games people name are for the feeling.
- Big job: `TEAM.md`.
