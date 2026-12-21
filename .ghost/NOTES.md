# Task notes

Written by Ghost Code from the task's records after each save.

## Goal
All 5 hostile cases run and pass without changing a test; routing-cases.test.js still 11 of 11; check-links 0 broken; check_ci passed; the extra changed files are explained

## Done
- Ran hostile cases 1-5: 1 and 2 pass, 3, 4 and 5 fail

## Left
- Fix docs: px/s and seconds kept (3), no gravity until answered in PROJECT-INSTRUCTIONS (4), 'help me pick' defaults in 01 and PROJECT-INSTRUCTIONS (5) (in progress)
- Rerun all 5 hostile cases, routing-cases (11), check-links; commit; check_ci
- Explain the file-scope note plainly in the final answer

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
