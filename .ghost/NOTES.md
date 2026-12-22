# Task notes

Written by Ghost Code from the task's records after each save.

## Goal
21 doc exists with measured jump 1.2 m / 0.4 s and is linked; jump and 90-degree-turn tests pass; 07 steps 0-5 each say shared or give 2D / grid / 3D versions; game tests (exit locked, opens, hazard loses, retry, 3x win/restart) pass; pause/save tests pass; check_ci passes

## Done
- (none)

## Left
- Read 07, UPGRADE-LOG, chapter checker, link lists (in progress)
- D code: jump + camera/input in proof game, new test file, measure
- F code: pickup, locked exit, hazard, retry, win/restart tests
- G code: pause + local save tests
- D doc: 21-3D-MOVEMENT-AND-CAMERA.md + links; E: 07 steps 0-5
- Run tests, check_ci, report

## Decisions
- Jump numbers are measured in the Godot proof game; the chapter only quotes what the tests print
- Pickup, exit and hazard are simple boxes in the yard; the hazard slides back and forth
- Save is a small JSON file in user:// with a version number; a bad file is ignored and replaced
- Work stays in this repo on the ghost-code branch; no change to locked workflow or existing tests (new test files only)

## Files touched
- 00-START-HERE.md
- 07-BUILD-PLAN.md
- 21-3D-MOVEMENT-AND-CAMERA.md
- PROJECT-INSTRUCTIONS.md
- README.md
- index.html
- proof/relay-yard/scripts/camera_rig.gd
- proof/relay-yard/scripts/input_setup.gd
- proof/relay-yard/scripts/player.gd
- proof/relay-yard/scripts/run_game.gd
- proof/relay-yard/scripts/run_game.gd.uid
- proof/relay-yard/scripts/touch_controls.gd
- proof/relay-yard/scripts/yard.gd
- proof/relay-yard/tests/test_game.gd
- proof/relay-yard/tests/test_game.gd.uid
- proof/relay-yard/tests/test_movement.gd
- proof/relay-yard/tests/test_movement.gd.uid
