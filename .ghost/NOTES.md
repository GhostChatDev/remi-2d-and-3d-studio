# Task notes

Written by Ghost Code from the task's records after each save.

## Goal
07 line 51 agrees with 08 (commit .import/.uid, ignore .godot/ and build/); check-chapters.js passes on real files and its test shows it fails on a broken sample; check-links and all design/source tests pass; UPGRADE-LOG.md has the A line; check_ci passes

## Done
- (none)

## Left
- Read instructions, notes, 07 line 51, 08, entry lists, check-links.js (in progress)
- 07-BUILD-PLAN.md: fix line 51
- design/source/check-chapters.js + test
- UPGRADE-LOG.md with step A line; run checks; commit; check_ci

## Decisions
- No new workflow file: the test runs through the existing node --test design/source/*.test.js if a workflow already uses that glob
- The check-chapters test goes in a new file design/source/check-chapters.test.js so the existing node --test glob runs it
- UPGRADE-LOG.md does not exist yet, so step A is the first open step

## Files touched
- 07-BUILD-PLAN.md
- UPGRADE-LOG.md
- design/source/check-chapters.js
- design/source/check-chapters.test.js
