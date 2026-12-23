# Starters: what `tools/studio.gd -- new <kind>` makes a game from

`side-action/` is a whole small game without its kits. The command copies it, fills the blanks, adds the kits and tests the result; `proof/run-tests.sh test_starters` does that for every kind here.

`empty/` is no game: a green start with the Godot tools, the skills, tests and exports, for every kind that has no starter of its own. The kits stand in the command: `new empty ../my-duel "My Duel" kits=fight,rig,sound`.

**A new kind** is a new folder with:

| File | What |
|---|---|
| `starter.json` | `{"says": "one line for the list", "kits": ["action", "sound", "test"]}`. Kits that these need (their `kit.json`) come along by themselves. `"slow": ["test_x"]`: tests of a minute or more, which `check` runs only when they are named. `"long": ["test_x"]`: tests of many seconds, with which it begins. Those of a kit stand in its `kit.json`. `"without": ["three-d"]`: skills of `.agents/skills/` that this kind of game has no use for; all others come along. `"first": ["tests/"]`: the only tests that `new` runs, when those of the kits take long |
| `project.godot`, `export_presets.cfg`, `.gitignore`, `CLAUDE.md` | as in `side-action` |
| `AGENTS.md` | at most 2,950 characters with the names of the skills in it: the skills, commands, what to change where, which sections to read for the next jobs, rules |
| `game/data.gd` | every number, word and the room, in one place |
| `game/hero_body.gd`, `game/foe_body.gd`, `art/` | the look of both as data for `kit/draw`, and the sheets baked from it. `test_rules` wants them to belong together: after a change bake again (the first lines of `hero_body.gd` say how) |
| `game/tune.txt`, `game/tune.res` | the tune, and what `kit/sound/tools/make_sounds.gd` makes of it |
| `tests/test_play.gd`, `tests/test_rules.gd` | a bot reaches the goal with the buttons of a player; the rules hold however the numbers change |
| `tools/look_stage.gd`, `tools/film.gd` | the place where moves are filmed, with a foe in reach; pictures for whoever can't play |

Blanks in text files: `{{title}}` the name as typed, `{{name}}` the same for inside quotes, `{{id}}` only a-z and 0-9, `{{studio}}` the way from the game to this repo, `{{skills}}` the names of the skills that came along.

Keep it small. Somebody who has never seen it must be able to change the hero, the foe and the room at once.

Its files and tests are named in `KINDS` of `proof/arcade/tests/test_starters.gd` when it is not a whole game with a bot.

**Working on a starter:** it has no `project.godot` that runs here, because its kits are missing. Make a game (`new side-action /tmp/try "Try"`), change it there, copy `game/`, `art/`, `tests/` and `tools/` (without `studio.gd`) back, then run the test above. That test also changes what people change first (`WISHES` in `proof/arcade/tests/test_starters.gd`: a longer chain, a higher jump, a larger picture) and wants everything green: a rule may ask for good feel, never for the numbers we began with.
