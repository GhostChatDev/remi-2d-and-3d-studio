# Our own web engine: how the two small templates in tools/web are made

A web template is the engine itself, compiled for a browser. The official one holds everything the engine can do. `tools/web/web_2d.zip` and `web_3d.zip` are the same engine, same version, without the parts that no game of ours uses. **You need this page only to make them again**: after a step to a new engine version, or when a game wants a class that is out. To use them, see `studio.gd -- web`.

## Files
| | |
|---|---|
| `profiles.json` | What is left out, each line with its reason. After a reason may stand words that name no class but need that part too |
| `build_web.py` | Checks the tools, copies the source, compiles, packs, writes the json. Changes nothing outside `--work` and `--out` |
| `measure.cjs`, `bench/` | Compares templates in a real browser: sizes, start, steps per second; finds out which classes one lacks |
| `../web/web_2d.json`, `web_3d.json` | Made by both: version, commit, switches, sizes, and what is `gone` |

## Make them again
```
git clone --depth 1 --branch 4.7.2-stable https://github.com/godotengine/godot ../godot      # or any fork
python3 -m venv ../tools && ../tools/bin/pip install scons
git clone https://github.com/emscripten-core/emsdk ../emsdk && ../emsdk/emsdk install 4.0.20 && ../emsdk/emsdk activate 4.0.20
python3 tools/engine/build_web.py check --scons ../tools/bin/scons --emsdk ../emsdk
python3 tools/engine/build_web.py build 2d --source ../godot --work ../work --scons ../tools/bin/scons --emsdk ../emsdk
node tools/engine/measure.cjs tools/web/web_2d.zip --full <official web_nothreads_release.zip> --write
python3 -m unittest discover tools/engine/tests && proof/run-tests.sh test_web_template
```
- `--dry-run` prints the exact command and runs nothing.
- Linux and macOS. {{TIME}}
- **The version must be that of the editor that exports.** A new engine version: put the compiler its official template names at the start into `EMSCRIPTEN` in `build_web.py`.
- `LICENSE.txt` and `COPYRIGHT.txt` in `tools/web` come from the root of the source: copy them again too. The engine asks that they go along with it.

## Bring a class back
Delete its line in `profiles.json`, build both, measure with `--write`. Until then the game takes the official template: `studio.gd -- web full`.

## What was tried
{{TRIED}}
