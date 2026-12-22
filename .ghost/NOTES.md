# Task notes

Written by Ghost Code from the task's records after each save.

## Goal
The four example rows are in 01 and give: old platformer 2D tiles side; baked sprites 2D tiles; grid arena cells with fixed 3D angle; free explorer metres with orbit; a new test file checks them and passes with the old routing tests; check_ci passes; I report that check-links checks pictures only

## Done
- Read the four example rows in 01 and check each gives the asked result
- Add a new test file that checks the four rows and runs the four cases
- Run tests and link check, re-read the diff, commit, check_ci

## Left
- (none)

## Decisions
- Docs and tests only. No Godot code and no pictures, so no image cost.
- I will not change any existing test file. New cases go in a new test file.
- I will not touch main. Work goes on a ghost-code branch with a draft pull request.
- Your message starts at item 5, so items 1 to 4 were cut off. I assume they are Rules, Look and the rest of 1b, which is already in main (commits 17a94a3 to 7739

## Files touched
- .github/workflows/routing-tests.yml
- 00-START-HERE.md
- 01-GAME-BRIEF-TEMPLATE.md
- PROJECT-INSTRUCTIONS.md
- design/source/brief-1b-items.test.js
- design/source/brief-examples.test.js
- ghost-scratch/hostile-5.test.js
