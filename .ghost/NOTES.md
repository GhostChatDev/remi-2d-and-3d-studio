# Task notes

Written by Ghost Code from the task's records after each save.

## Goal
Only 01-GAME-BRIEF-TEMPLATE.md changed; existing numbering 1–11 and answers kept; the 4 cases give: old platformer → 2D tiles side, baked sprites → 2D tiles, grid arena → 2.5D grid cells fixed 3D camera, free explorer → 3D metres orbit camera; '3D style' alone asks one question; check-links.js still

## Done
- (none)

## Left
- Try the 4 sample briefs against the current form; write down what is unclear
- Edit 01-GAME-BRIEF-TEMPLATE.md: add optional section 1b (rules, visuals, camera, units, fallback) and a 'help me pick' rule for '3D style' only
- Add 4 short routing examples to 01 (old platformer, baked sprites, grid arena, free explorer) and repeat the cases after the edit
- Run node design/source/check-links.js, re-read the full diff once, commit, check_ci

## Decisions
- Old briefs with no new fields stay 2D. 'Camera' stays as is; the new fields add rules, visuals and units.
- Phase 1 means step 1 of the plan: only 01-GAME-BRIEF-TEMPLATE.md changes. Steps 2–12 wait for your review.
- The four sample cases are written into the template as short worked checks, not a code selector.
- The new section is optional and sits after section 1, with a new number like 1b, so existing numbering 1–11 stays.

## Files touched
- .github/workflows/ghost-screenshots.yml
- 01-GAME-BRIEF-TEMPLATE.md
