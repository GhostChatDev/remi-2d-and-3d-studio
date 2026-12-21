# Task notes

Written by Ghost Code from the task's records after each save.

## Goal
Items 5 to 9 are each found in 01, PROJECT-INSTRUCTIONS and 00-START-HERE with the same words, or fixed where missing; sections 1 to 11 keep their numbers (and wording, except where a diff shows a needed change, which I name); a brief with no 1b stays 2D; the old routing tests and a new test file pa

## Done
- (none)

## Left
- Compare items 5 to 9 line by line with 01 (1b), PROJECT-INSTRUCTIONS and 00-START-HERE; list what is missing or different
- Check item 9: sections 1 to 11 keep their numbers and wording (diff 01 against the version before 1b was added); a brief with no 1b stays 2D
- Fix only the gaps, in the three docs, with the same words in each
- Add a NEW test file with cases for items 5 to 9; run it and the old routing tests
- Commit, run check_ci, re-read the whole change, report what was and was not checked

## Decisions
- Docs and tests only. No Godot code and no pictures, so no image cost.
- I will not change any existing test file. New cases go in a new test file.
- I will not touch main. Work goes on a ghost-code branch with a draft pull request.
- Your message starts at item 5, so items 1 to 4 were cut off. I assume they are Rules, Look and the rest of 1b, which is already in main (commits 17a94a3 to 7739

## Files touched
- 01-GAME-BRIEF-TEMPLATE.md
- design/source/brief-1b-items.test.js
