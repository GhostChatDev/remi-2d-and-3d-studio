# Task notes

Written by Ghost Code from the task's records after each save.

## Goal
Only PROJECT-INSTRUCTIONS.md and 00-START-HERE.md change; both say rules come from brief section 1b and old briefs stay 2D; the four cases route the same as in 01 (old platformer → 2D tiles, baked sprites → 2D tiles, grid arena → 2.5D cells, free explorer → 3D metres); '3D style' alone gives one que

## Done
- PROJECT-INSTRUCTIONS.md: routing rule, units, 3D-not-covered note
- 00-START-HERE.md: intro, 01 row, pick-your-rules step, limits
- Route the 4 cases + '3D style' alone (text tests), check-links.js
- Re-read diff, commit, check_ci

## Left
- (none)

## Decisions
- Old briefs with no new fields stay 2D. 'Camera' stays as is; the new fields add rules, visuals and units.
- Phase 1 means step 1 of the plan: only 01-GAME-BRIEF-TEMPLATE.md changes. Steps 2–12 wait for your review.
- The four sample cases are written into the template as short worked checks, not a code selector.
- The new section is optional and sits after section 1, with a new number like 1b, so existing numbering 1–11 stays.

## Files touched
- .github/workflows/ghost-screenshots.yml
- 00-START-HERE.md
- 01-GAME-BRIEF-TEMPLATE.md
- PROJECT-INSTRUCTIONS.md
- design/source/routing-cases.test.js
- ghost-scratch/hostile-1.test.js
- ghost-scratch/hostile-2.test.js
- ghost-scratch/hostile-3.test.js
- ghost-scratch/hostile-4.test.js
- ghost-scratch/hostile-5.test.js
- ghost-scratch/hostile-lib.js
- ghost-scratch/step2-routing.test.js
- ghost-scratch/step2b-answers.test.js
