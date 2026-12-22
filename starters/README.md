# Starters: what `tools/studio.gd -- new <kind>` makes a game from

`side-action/` is a whole small game without its kits. The command copies it, fills the blanks, adds the kits and tests the result; `proof/run-tests.sh test_starters` does that for every kind here.

**A new kind** is a new folder with:

| File | What |
|---|---|
| `starter.json` | `{"says": "one line for the list", "kits": ["action", "sound", "test"]}`. Kits that these need (their `kit.json`) come along by themselves. `"slow": ["test_x"]`: tests of a minute or more, which `check` runs only when they are named; those of a kit stand in its `kit.json` |
| `project.godot`, `export_presets.cfg`, `.gitignore`, `CLAUDE.md` | as in `side-action` |
| `AGENTS.md` | at most 3,000 characters: commands, what to change where, which sections to read for the next jobs, rules |
| `game/data.gd` | every number, colour, word and the room, in one place |
| `tests/test_play.gd`, `tests/test_rules.gd` | a bot reaches the goal with the buttons of a player; the rules hold however the numbers change |
| `tools/look_stage.gd`, `tools/film.gd` | the place where moves are filmed, with a foe in reach; pictures for whoever can't play |

Blanks in text files: `{{title}}` the name as typed, `{{name}}` the same for inside quotes, `{{id}}` only a-z and 0-9, `{{studio}}` the way from the game to this repo.

Keep it small. Somebody who has never seen it must be able to change the hero, the foe and the room at once.

**Working on a starter:** it has no `project.godot` that runs here, because its kits are missing. Make a game (`new side-action /tmp/try "Try"`), change it there, copy `game/`, `tests/` and `tools/film.gd` back, then run the test above. That test also changes what people change first (`WISHES` in `proof/arcade/tests/test_starters.gd`: a longer chain, a higher jump) and wants everything green: a rule may ask for good feel, never for the numbers we began with.
