# Upgrade log: Game Studio for Godot (2D, grid board and 3D)

One line per step, A to L. Each run does the first step that is not done.

- A. done. 07-BUILD-PLAN.md line 51 now agrees with 08 (ignore .godot/ and build/, commit .import and .uid). Added design/source/check-chapters.js: 19 chapters found, 0 broken chapter links, 0 missing from the README, 00, PROJECT-INSTRUCTIONS and index.html lists. Its test file has 8 tests (passes on the real files; fails on a broken link, on a chapter missing from all 4 lists, on one dropped from only the README or only PROJECT-INSTRUCTIONS; a bare "20 px" or filler like "22 and 23" / "04 and 08" does not count as listing a chapter). node --test design/source/*.test.js: 41 pass, 0 fail. check-links.js: 223 picture links, 0 broken, 0 unlinked, 0 draft notes. Not in CI: no workflow runs check-chapters yet (a new check file needs your yes).
