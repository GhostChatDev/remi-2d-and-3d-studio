# Task notes

Written by Ghost Code from the task's records after each save.

## Goal
New workflow runs check-chapters, node tests and the Relay Yard tests + 300-frame smoke on GitHub and passes; 20-3D-FOUNDATIONS.md uses only numbers measured in step B; 04 and 08 link to it; check-chapters 20/0/0; UPGRADE-LOG has the C line; check_ci passes

## Done
- .github/workflows/proof-checks.yml: chapter check, node tests, Godot proof tests + smoke
- 20-3D-FOUNDATIONS.md from step B (scale, axes, units, scenes, layers)
- Link 20 from 04 and 08; add to README, 00, PROJECT-INSTRUCTIONS, index.html lists
- UPGRADE-LOG C line, run checks, commit, check_ci

## Left
- (none)

## Decisions
- No new workflow file: the test runs through the existing node --test design/source/*.test.js if a workflow already uses that glob
- The check-chapters test goes in a new file design/source/check-chapters.test.js so the existing node --test glob runs it
- UPGRADE-LOG.md does not exist yet, so step A is the first open step

## Files touched
- .github/workflows/proof-checks.yml
- 00-START-HERE.md
- 04-FEEL-AND-MOTION.md
- 08-GODOT-TECH.md
- 20-3D-FOUNDATIONS.md
- PROJECT-INSTRUCTIONS.md
- README.md
- UPGRADE-LOG.md
- design/source/check-chapters-00.test.js
- design/source/check-chapters.js
- design/source/check-chapters.test.js
- index.html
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
- proof/relay-yard/tests/test_yard.gd.uid
