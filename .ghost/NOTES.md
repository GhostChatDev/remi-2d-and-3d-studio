# Task notes

Written by Ghost Code from the task's records after each save.

## Goal
proof/relay-yard opens in Godot 4 headless with no errors over a 300-frame smoke run; headless tests pass: 5 m in 1 s at full speed within 5%, diagonal no faster, wall stops the player, camera arm shortens in the corner and returns to 3 m; FEEL.json has the numbers; UPGRADE-LOG has the B line with r

## Done
- (none)

## Left
- proof/relay-yard: project.godot, main.tscn, .gitignore, FEEL.json (in progress)
- scripts: input_setup.gd, yard.gd, player.gd, touch_controls.gd
- tests/test_yard.gd: speed, diagonal, wall, camera arm, input; run + 300-frame smoke
- UPGRADE-LOG B line, handbook checks, commit, check_ci

## Decisions
- No new workflow file: the test runs through the existing node --test design/source/*.test.js if a workflow already uses that glob
- The check-chapters test goes in a new file design/source/check-chapters.test.js so the existing node --test glob runs it
- UPGRADE-LOG.md does not exist yet, so step A is the first open step

## Files touched
- UPGRADE-LOG.md
- proof/relay-yard/.gitignore
- proof/relay-yard/FEEL.json
- proof/relay-yard/main.tscn
- proof/relay-yard/project.godot
- proof/relay-yard/scripts/camera_rig.gd
- proof/relay-yard/scripts/camera_rig.gd.uid
- proof/relay-yard/scripts/input_setup.gd
- proof/relay-yard/scripts/input_setup.gd.uid
- proof/relay-yard/scripts/player.gd
- proof/relay-yard/scripts/player.gd.uid
- proof/relay-yard/scripts/touch_controls.gd
- proof/relay-yard/scripts/touch_controls.gd.uid
- proof/relay-yard/scripts/yard.gd
- proof/relay-yard/scripts/yard.gd.uid
- proof/relay-yard/tests/test_yard.gd
