# Handoff: Remi 2D and 3D Studio 🐸

Written on 23 December 2026 for the session that goes on, and brought up to date the same day by the session after it (branch `claude/friendly-hamilton-xpwrse`). What is new since then is marked **new**.

**25 December: handed over to another account. How to begin, where everything is saved, every open task and the next step of each: [handoff/NEXT.md](handoff/NEXT.md). Read that first; the rest of this page is older.**

**Read in this order:** this page, then [REMI-STUDIO.md](REMI-STUDIO.md) (six stages, then the apps), then [REMI-STUDIO-STAGE-2.md](REMI-STUDIO-STAGE-2.md) (the exact fixes), and [PLAN.md](PLAN.md) for the whole studio. The folder [handoff/](handoff/) holds studies, reviews, notes and scripts: open a file there only when its part is your job.

## 1. The owner, and what they want
They are not a developer: write in short, plain words. Their wishes, in their words where it matters:
- A studio, not games: "all i want is build a system" that gives any coding AI (Ghost Code, Claude Code, Cursor) what it needs for original 2D and 3D games with the feel of the great ones. "Dont stop until it feels 10".
- "Make that godot studio on web version name it remi studio the 🐸 mascot": the workshop frog, "same design of ghost chat and pip reader but the color is same as the frog remi design".
- Remi "should have" an AI inside: stage 3.
- "Make the studio apk and mac app and ios app when everything is finished": the final step, stage 7.
- "Remi studio will be the self hosted godot 2d and 3d studio": stage 6, planned in [REMI-STUDIO-GODOT.md](REMI-STUDIO-GODOT.md).
- "Solve all problems and fix risks": the work of stage 2. "Ok build remi studio completely mate i trust you": go on without asking at each step.
- **"Limit your task to 3. Do not run a lot of task. Finished first before moving to other task."**

**Rules that hold**
- The owner merges. Nobody else merges into `main`. Open a pull request only when they ask for it.
- In Ghost Chat: at most 400 lines of code a change, tests first, money changes alone, nothing under `.github/`. PipReader is read only.
- Never weaken, skip or delete a test. Say honestly what was not checked.
- Original names, looks and tunes only. Outside code only with a clear free licence (MIT, BSD, Apache, CC0) and its notice. No GPL, no "non-commercial", nothing unclear. Running outside code needs the owner's yes; given so far for six named add-ons and for compiling Godot with emscripten.
- Private photos never go into a repository.

## 2. Where everything is
| What | Where |
|---|---|
| Repository | `GhostChatDev/remi-2d-and-3d-studio` (before: `godot-2d-et-3d-studio`; the old address still works, and in some cloud sessions only the old one does) |
| **The newest joined studio, and this page** | branch **`claude/studio-blueprint`** |
| Pull request 9, the first big part | branch `claude/studio-arcade`; open, waits for the owner |
| `main` | the studio as it was before all this |
| Remi Studio to try (only the owner can open it) | https://claude.ai/artifact/TZzJgjSqAJBJMepoZaG58d |
| The Held Moon, our golden room (only the owner) | https://claude.ai/artifact/2SLGL3FcFfcdZb7CdesHPE |
| **new** The work after this page was first written | branch **`claude/friendly-hamilton-xpwrse`**, on top of `claude/studio-blueprint` |
| **new** Ghost Chat | `GhostChatDev/ghost-chat`, branch `claude/friendly-hamilton-xpwrse`: Remi Studio as a page `/remi`, in a frame, as PipReader is. Hidden everywhere until `NEXT_PUBLIC_REMI_URL` has an address |

## 3. How to take over an unfinished part
Each part is saved as **one commit** inside the history of `claude/studio-blueprint`. It is not in the files you see; you bring it in like this:
```
git fetch origin claude/studio-blueprint && git switch -c my-work FETCH_HEAD
git cherry-pick <commit of the part>
```
Tried from a fresh copy: each alone comes in clean, except `skills` (ten files). One after the other, `road`, `remi`, `webengine` and `doors` meet in one file, `tools/studio.gd`: keep what each side adds. `new` then takes `kits=` (from `road`) and `from=remi.json` (from `remi`) together, and `web` comes from `webengine`. `git show <commit>` lists its steps.

| Part | Commit | State |
|---|---|---|
| `road` | `ddbc209efe9e` | Studio fixes A1 to A4: light copy for Ghost Code (118 MB become 23), no false red without a screen, a game that stands alone, the ready start game. **Built, tests green, not reviewed** |
| `remi` | `974e2a74a58a` | Remi Studio, the web page (`web/remi/`, read its README). **Built, tests green, not reviewed** |
| `webengine` | `d999b725a4af` | Our own small web Godot (`tools/engine`, `tools/web`): 2D 6.8 MB and 3D 8.2 MB to download, the official one 10.2. **new** Brought in on `claude/friendly-hamilton-xpwrse`, Remi Studio runs on it; review still to come |
| `doors` | `5c065fe7ce9b` | Godot tools: one shelf for all, a judge for ugly pictures, a "ready?" check. Mended after a review, not looked at again |
| `place` | `ff7eed98975e` | Painted worlds from a few pictures (`place.py`). Nearly finished, not reviewed |
| `skills` | `bb60d59922a9` | 18 skills for any coding agent. Nearly finished. Ten files clash when it is brought in; keep the meaning of both sides |
| `band` | `fc81e484f155` | Real instruments, rooms, voices. Half built |
| `ground` | `0b57991623d3` | Pixel ground, slopes, lamps. Mark 7.5 |
| `bang` | `c3f60c0162b6` | Explosions and machines. Mended once, second review open |
| `light` | `9545541e4cb1` | True colours in 3D, real glow in 2D. Half built |
| `even` | `81b5c125b6fa` | Smooth motion on fast screens, feet on stairs, springs. Half built |
| `people` | `94534bc2c6b4` | The tool that makes 3D people. Half built |
| `look2` | `42df25828bb4` | Painted look for people. Nearly finished, no mark yet |
| `look3` | `007dfabcaf64` | Ink look for people. Nearly finished, no mark yet |
| `look1` | `6ae044171e41` | Heavy and real look. Stopped; only for ideas |

Order that fits: `road`, `remi`, `webengine`, `doors`, `place`, `skills`, then the rest. After several of them expect small conflicts in shared lists (`CONTENTS.md`: make it anew with `node design/source/make-contents.js`; `tools/studio.gd`; `test_starters.gd`; `shelf.json`): keep the meaning of both sides, lose no test.

**`git merge` with these commits does nothing** ("already up to date"), because they already lie in the history. Use `cherry-pick`.

## 4. What to do next, in this order
**new** Done since: `road` and `remi` are brought in and `remi` is reviewed and mended; `tools/setup.mjs` fetches Godot and the web template, checked; `vercel.json` makes a website of Remi Studio. Remi Studio has four more tools: **Build** (the order for Ghost Gamer, Slash, Architect and Duo), **Moves** (the hero is pulled into poses, the game paints the move anew), his **dance** at the light, and **Every sound** (eleven sounds, ten kinds, four dials, dice). All of it goes into `remi.json` and into whole Godot projects.

**new, 23 December, later:** The owner wants every tool of this list, in this order, one step at a time.
- Done: "Show me" always arrives · exact numbers with a receipt and Undo · thumbs on a phone · a game as a link and as a zip · the whole Godot project in one tap · copy, delete, bring back, Undo after a reload · **what kind of game?**: Endless run is the second kind (`starters/endless-run`, and on the page with a Road of five dials) · the music no longer breaks while a move is painted.
- Next kinds: Guard the light, Run and shoot, One against hundreds, Sky shooter, Lamp puzzle, then small tries of a castle and a duel. How a kind comes onto the page: `web/remi/README.md`, line `games`.
- Then: up to five rooms · one pull for the whole move · a view for developers (hit boxes, one step, slow) · a picture and a short film · more foes, lifts, hats, signs, own pictures as the hero.
- Not checked: Safari, Firefox, a real phone, sounds by ear.

### First: finish stage 1
1. **`remi`: review it strictly.** It was built and its own tests are green, but nobody else has looked at it. The review and mending steps, with the exact words, are in `handoff/scripts/remi-studio-web-*.js` (phases Review and Mend). Then make the film and the new page for the owner. Known: in the claude.ai page the browser forbids downloads, so "Keep" as a file works only on a normal website; there it needs the "copy" way or the page's download ability.
2. **`webengine`: new, done except the review.** It was left: the two `{{...}}` places in `tools/engine/README.md` (build time: 2D about 12 minutes on 4 cores; what was tried), all example games once with the 3D template, review. Then put the small engine under Remi: `template` in `web/remi/remi.build.json`.
3. Let the owner play both, and listen.

### Then: stage 2, "solve all problems"
1. **`road`** has A1 to A4 of REMI-STUDIO-STAGE-2.md and waits for its review. Then A5 to A7, on top of `doors`, `place` and `skills`. Script: `handoff/scripts/solve-problems-studio-side-*.js`.
2. **Ghost Chat**, B1 to B6, not begun. Script ready: `handoff/scripts/solve-app-side.js`. B7 needs the template on GitHub, B8 is money: alone, and only with the owner's yes.

### After that
Stage 3 (Remi with AI), then the waiting parts of the toolbox (section 5), waves 2 and 3 in `handoff/studies/toolbox-waves.md`, stages 4 to 7.

The scripts are for Claude Code's Workflow tool. They name folders of the old machine (`/home/user/wt/<part>`, scratch folders): change those first. Without that tool, use the texts inside as orders for one builder, one strict reviewer, one mender.

## 5. The parts that wait
- **Fighters (`people`, `look2`, `look3`, `look1`).** The owner marked torn cloth, hair and beards in red and then liked the direction of the pictures in `handoff/pictures/`. Decided: finish **painted** (`look2`) and **ink** (`look3`) to a mark of 9, then build both as finishes into the people tool (`people`). `look1` (heavy and real) was stopped because its cloth tears.
- **`ground`:** review of round 1 gave 7.5; its nine findings are in `handoff/reviews/review2_ground.json`. The mending had just begun, nothing of it is saved.
- **`bang`:** mended after its first review, the second review was not finished.
- **`band`, `light`, `even`:** cut off while being built; notes in `handoff/parts/` and `handoff/studies/engine-packages.md`.
- **Packages `answers` and `hand_out`** out of the engine study: not begun.
- **The way of working as a skill** (three looks compete, one key picture, strict marks until 9): not begun.

## 6. What was checked, and what not
**Checked on 23 December**
- Joined studio (this branch): handbook links, chapters and contents green. The whole golden-room suite (61 files) was green the evening before.
- `remi`: 12 page tests green; the real game takes every change and wins 60 drawn rooms; the browser test plays it on desk and phone size, out of the saved zip, with a missing part and without storage: green, no console errors.
- `road`: `test_starters` 77 checks, `test_studio` 53, `test_template` 22, archive, contents, pictures and routing tests green. `tools/godot`: 217 of 220 green, 3 red, see below. **Not run:** its whole Godot suite.
- `webengine`: 14 engine tests and 22 Godot checks green. In Chromium both small engines start and run about as fast as the official one. The side-action start and two arcade games (blade, monsters) ran with the 2D engine without errors; no example game was played with the final 3D one. **new** All ten example games were played some seconds each with the final 3D engine in Chromium: no errors. Remi Studio's whole browser visit is green on the 2D one.
- **Known red tests of `tools/godot`, older than `road`:** (1) "the example of the help is true": the start game's room is new, so the example way in `tools/godot/lib/played.mjs` (STORY) must be found again; (2) "routes: the row of a game or a job": the row for castles now names the kits `draw` and `feel` too, so the test's pattern is behind. (3) "a game that quits, crashes, hangs" was red once on a busy machine and green alone.
- All other parts: only what their builders ran while they worked. Run their tests first.

**Not checked by anybody**
- No person has played or heard the new parts, except where the owner opened the links.
- No real phone, Windows, Mac, Safari, controller, or real graphics card. All pictures come from a computer without one, so speed on real machines is not known.
- No real AI picture was ordered and paid, no real Ghost Code sandbox was used, no publish of a game on GitHub Pages.
- Whether the name "Remi Studio" is free.

## 7. Things that cost us time
- Godot 4.7.2 is needed exactly. Pictures without a screen: `xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy ...`.
- In the Compatibility renderer the sun with a shadow is added on the screen, not as light; colours in shaders are screen values; 2D glow needs `hdr_2d`. More in `handoff/studies/pictures.md`.
- In a browser, polyphonic samples lose pitch and effects: `handoff/parts/band-notes.md`.
- Limits that tests guard: studio AGENTS.md under 6,000 characters, a game's AGENTS.md 3,000, the tool list of `tools/godot` 14,000.
- "A new game in less than a minute" in `test_starters` is a speed check: on a busy machine it fails or says "not checked". Measure it on a quiet one.
- `design/source/pictures.test.js` runs all picture tools and takes many minutes: start it in the background.
- An early commit of the shelf had a honeycomb shader with an unclear licence. It is out of all files and was never pushed. That is why the saved history is short: never look for the old one.
- A usage limit can stop agents in the middle. Commit small steps, and look again after the pause.

## 8. What only the owner can do
1. Merge pull request 9, and later the rest. **Before the big studio is merged, `road` must be in it**, or Ghost Code can not open the studio (118 MB, its limit is 60).
2. Play Remi Studio and The Held Moon, best on a real phone too, and say what feels wrong.
3. Make an empty public repository for the start game and mark it "Template" (stage 2, A4).
4. Later: a try in Ghost Code's real cloud computer, about 7 to 11 cents for one real hero picture, the Apple and Google accounts and the signing key, a check of the name.
