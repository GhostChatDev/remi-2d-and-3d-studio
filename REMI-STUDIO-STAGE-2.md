# The studio inside Ghost Chat: what to change, in order

23 December 2026. App: Ghost Chat, commit 709d238. Studio: the joined tree (85191c3), skills (b1a78f1), place (1490cd0), band (65af471), doors (1186bc8).
RUN = I ran it. READ = I read it in the code. STUDY = one of the three studies says it, I did not repeat it. NOT CHECKED = nobody has seen it.
Nothing was changed in any repository. No real cloud sandbox, no real picture and no real GitHub publish was used by anybody.
This is Stage 2 of REMI-STUDIO.md, worked out. At most three tasks at once; each wave is finished before the next.

## The idea in five sentences
1. The studio must first fit through the app's door: 118 MB today, 60 allowed. Two small studio changes do it, BEFORE the joined tree is merged.
2. A new game is not carried through Ghost Code file by file (734 files today, about 28 commits). It begins as a ready game that a person copies with one tap on GitHub (a template). That alone removes four of the holes found.
3. In a game made with the studio, the app's own feel rules and game kits step back. The game's AGENTS.md, skills and `studio check` lead. The app's `playtest` stays.
4. A person's own drawing may be the model for a hero, and the AI sees each picture before the next one is paid for.
5. A finished game gets a link: one that works while the task runs, and one that stays.

## What I checked of the "must" points
| Point | Verdict |
|---|---|
| Archive too big | TRUE. RUN `git archive`: main 39.1 MB, all 118.2, skills 118.3, doors 118.1, place 119.2, band 126.7. Limit 60: lib/code/sandbox.ts:84, refused at :302 (own repository) and :372 (reference). With only pictures and sounds of `design/` and `proof/arcade/games/` left out: all 23.3 MB, band 31.9 MB (RUN) |
| A new game can not be saved whole | TRUE. 25 files a commit (lib/github/pull-request.ts:13), 6 commits a message (lib/code/limits.ts:45) |
| `.res` files refused | TRUE. RUN: `kindOfPath("game/tune.res")` is undefined. Less urgent with a template: only a NEW tune needs it then |
| `studio check` red for ever | TRUE. The app sets CI=1 for each command (sandbox.ts:112), no "xvfb" anywhere in lib, app, scripts or tests. EIGHT test files of the joined tree ask `CI`, not two (list in A2) |
| No screen, no Pillow, no numpy | TRUE. sandbox-tools.ts:25 and :77. More: an image that already has the marker `games` never gets anything new (:125), so a new line in the package list alone changes nothing there |
| Pixel game becomes a browser game | TRUE, RUN: `gameDefaultsToWeb` is true, `toolsFor` is null for a repository with only a README. Goes away with the template, because then project.godot is there. So it is no longer a "must" |
| Two teachers | TRUE. game-kit/feel-rules.ts:21, :25; agent.ts:1186-1199 |
| "Nothing was verified here" | TRUE, RUN: `checksForRepo` is null for a studio game. The mend must name `node tools/godot/cli.mjs studio check`: that counts as a check today (RUN: true). `godot --headless -s tools/studio.gd -- check` does NOT count (RUN: false) |
| Own photo refused as reference | TRUE. media-tools.ts:227-243 looks in `ctx.made` and on the branch only; :396 refuses |
| The AI does not see its picture | TRUE. media-tools.ts:254 returns `look` only. The mend needs a second place: agent.ts:3652 sends every picture of an unknown tool to the web app's design check, so `make_image` must be added to that list |
| Style lock against studio orders | TRUE, RUN: `ref.png` sets no style, `pieces.png` does |
| "Only the join is missing" for a play link | NOT TRUE AS SAID. The web build that `playtest` makes holds Ghost Code's own driver: it presses the keys by itself, STOPS the game at the end (`paused = true`, playtest-eyes.ts, eyesDriver) and runs with `--fixed-fps 60`. A person would get a frozen film. A second, clean export is needed (12 s, STUDY). REMI-STUDIO.md, Stage 2 point 5 should say so |
| Prompts cut at 3,000 | Small. RUN: place orders are 1,115 to 1,764 characters; the longest hero order 2,835 (STUDY). Mended in the studio |

**Dropped:** `godot` as a counted runner (the node form does it). A new variable STUDIO_CI (A2 needs none, so no file under .github). The web default for a reference (template). View_image taking whole paths (the studio prints short ones, A5). Holding back the game's AGENTS.md (only where the repository has none: the template has one). A tool that makes one commit of 700 files (only if the template proves too stiff). Lyria songs and voices (tunes and shouts by code are enough and free).

---

# (A) The studio repository
Its own rule: one step, one pull request, about 400 lines. Tests first.

**A1. Light enough to copy. Must, before the joined tree is merged.**
- Files: new `.gitattributes`; a test in `design/source/`; one line in README.md.
- `export-ignore` for `design/**/*.png` and for `proof/arcade/games/**/*.{png,ogg,wav,res,glb}` (one line for each ending). Only pictures and sounds, never code: who works ON the studio in Ghost Code still has all scripts and tests.
- Red first: a test runs `git archive --format=tar.gz HEAD` and wants under 40 MB. Today 118.
- Price: a ZIP download has no example pictures, and the example games run whole only from a real clone. That GitHub's own copies follow this file: NOT CHECKED here; look at the size once after the merge.
- Gain: Ghost Code can open the studio at all. About 15 lines.

**A2. No screen is "not checked", not "red". Must, before the joined tree is merged.**
- Files: `kit/look/tests/test_look_play.gd`, `test_look_film.gd`, `kit/stage/tests/test_stg_screen.gd`, `kit/action/tests/test_act_fill.gd`, `kit/pic/tests/test_pic_drawn.gd`, `shelf/tests/test_pictures.gd`, `shelf/tests/test_add.gd`, `proof/arcade/games/arena/tests/test_arena_sparks.gd`.
- `get_environment("CI")` becomes `get_environment("GITHUB_ACTIONS")`. GitHub sets that word by itself, Ghost Code's sandbox does not. So our own build machine stays as strict as today and no workflow file is touched.
- Red first: a test that runs `test_look_play` with CI=1, without GITHUB_ACTIONS and without xvfb-run, and wants green with the words NOT CHECKED; and once with GITHUB_ACTIONS=true, which must be red.
- Gain: a sound game shows as sound in Ghost Code. About 10 lines and the test.
- RUN, A1 and A2 together on a scratch copy of `all`, as in Ghost Code (CI=1, two processors, no screen, no xvfb-run): the 23 MB copy unpacked; `new side-action` ready in 13 s, 734 files; `node tools/godot/cli.mjs studio check` in that game: CHECK: PASS, 73 tests, 56 s. The same `test_look_play` with GITHUB_ACTIONS=true is red. On Debian, not on Amazon Linux.

**A3. A game stands on its own feet. Depends on nothing.**
- `tools/studio.gd` `_new`: copies `tools/pictures` without its tests (0.25 MB, 23 files) into each game; the skills then say `tools/pictures/hero.py`, not `<studio>/tools/...`. Takes a folder that holds only README, LICENSE, .gitignore and .git: README and LICENSE stay, the lines of .gitignore are joined.
- `pic` goes into the start by `kits=pic` when the template is made (A4). `new` already takes `kits=` (READ, studio.gd:71).
- Red first, in `test_starters`: `new` into a folder with a README; `hero.py order` answers inside a new game with no studio beside it.
- Gain: a person's drawing becomes a hero in ANY game of ours, also when that person can not see our studio repository. About 50 lines.

**A4. The ready start game (template). Depends on A1 to A3.**
- New `tools/template.gd` or `.sh <kind> <folder>`: runs `new`, puts a README for people there (what it is, "Use this template", how to play), a file with the studio commit it came from, and checks it. It never pushes.
- Red first: the made folder has project.godot, studio.json, AGENTS.md, the .res files, is green in `studio check`, and holds no word of the studio's own path.
- One repository for each kind. Today only `side-action` exists; others follow when their start is finished.
- After each merge that changes a start: run it again and bring the result to the template by a normal pull request. The file with the commit shows how old it is.
- Gain: one tap on GitHub gives a whole game that plays, and Ghost Code's first pull request is some 23 lines, not 33,883. About 80 lines.

**A5. Hands that work without a screen.** `tools/godot`, newest on the branch bp/doors.
- `game start` without a screen goes on with pictures=none by itself and says it; the refusal (lib/godot.mjs:50) names that way and the app's `playtest` with pictures; `look moves` lists names without a screen; `list` gives one line for each tool, `list <tool>` the rest (today 11,902 characters, the app shows 6,000: STUDY); printed picture paths begin at the game's folder.
- Red first: each of these with an empty PATH for xvfb-run.
- Gain: the AI does not lose steps on refusals. About 60 lines.

**A6. Picture tools that say what comes next.** `tools/pictures`, newest on the branch bp/place.
- Where a `.png` is awaited, `.jpg`, `.jpeg`, `.webp` of the same name is taken (hero.py: the pieces and `ref.png`; place.py reads them already, but its next order still names `raw/sky.png`); the next order prints the real name.
- No Pillow or numpy: one line `next: python3 -m pip install pillow numpy`, not a Python error (hero.py:18, place.py:19).
- After the pack: lists of files ready for `commit_made_files`, each under 25 files and 8 MB. Files not named are lost (sandbox.ts:1024-1031).
- An order over 2,900 characters says so. "2K if your tool has it" in place of "the largest size there is". A place picture that must be blown up is said.
- Red first: `cut` with only `pieces.jpg` there; a pack of 12 MB gives two lists.
- Gain: a paid picture is never lost on the way. About 60 lines.

**A7. Words.** Skills, starters/side-action/AGENTS.md (at most 3,000 characters), studio AGENTS.md (85 characters left of 6,000), PROJECT-INSTRUCTIONS.md:27-28, 05-SOUND.md section 10, REMI-STUDIO.md Stage 2 point 5.
- The check is `node tools/godot/cli.mjs studio check`, "give it 240 seconds" (56 s in my run, 83 to 104 s in the trial; the app stops at 120 unless asked). In hero and place skills: after picture 1 ask the person with `ask_choice` "This one / Change something / New one". `playtest` CAN give pictures. A new game never goes into the studio's own folder. Music and voices from a tool "only if there is one".
- Gain: the AI is told one true thing, not two. About 25 lines.

Later, only if wanted: a smaller game (8.7 MB of songs and bands travel along: STUDY).

---

# (B) The app, one pull request each
At most 400 lines of code, tests first, `npm test` and `npx tsc --noEmit` before the push, nothing under `.github/`, the owner merges. Order = gain.

### B1. Ghost Code knows a game of the studio
- **Files:** new `lib/code/studio.ts`; `lib/code/repo-kind.ts` (checksForRepo, :71); `lib/code/agent.ts` (about :1141 and :1186-1199); `lib/code/media-tools.ts:179` (the line "One pose per picture"). Map line in AGENTS.md.
- **Behaviour:**
  - `studioOf(paths)`: "game" when `studio.json`, `project.godot` and `tools/godot/cli.mjs` stand at the top; "studio" when `CONTENTS.md`, `tools/studio.gd` and `proof/arcade/CONTRACT.md` do; else null.
  - "game": checksForRepo gives `node tools/godot/cli.mjs studio check`. STUDIO_RULES takes the place of GAME_FEEL_RULES_GODOT; `game_kit` is not offered; `playtest` stays for whoever has it today. Picture rule: "a hero is two pictures by tools/pictures/hero.py, never one a pose".
  - "studio": one line, "a new game never goes in here", and no feel rules.
  - Every other Godot game and every web game: letter for letter as today, only the false "No pictures" (feel-rules.ts:25) becomes "ask playtest for pictures" for the agents that have playtest.
- **STUDIO_RULES:** "THIS GAME WAS MADE WITH THE GODOT STUDIO. Its AGENTS.md decides how it is built. Before a job read the one skill for it, .agents/skills/<name>/SKILL.md. Numbers of the feel live in game/data.gd: write no FEEL.json and no second kit, never change kit/. Work with node tools/godot/cli.mjs, several calls in one command. Loop: test red, change one thing, script check, play it, look at pictures, say what you see. Before the commit: node tools/godot/cli.mjs studio check, alone, 240 seconds. Name pictures, sounds and .res files in commit_made_files. The person's idea leads; names, looks and tunes are original."
- **Red first:** `tests/studio-game.test.ts`: the three answers of studioOf; the check command is there AND `isCheckCommand` says yes to it; a run (as in gamer-godot.test.ts) whose prompt has STUDIO_RULES, no "FEEL.json", no game_kit; a Godot game without studio.json gets today's prompt unchanged.
- **Depends on:** A2 merged (else the check is red for ever). About 150 lines.
- **Gain:** The AI follows one set of rules, ours, and can prove that the game is sound.

### B2. Your own drawing becomes the hero
- **Files:** `lib/code/media-tools.ts` (madePicture :227, pictureLook :254, lock :400-403), `lib/code/agent.ts:3652`, a few words in the tool's description.
- **Behaviour:** three parts of one way.
  1. A reference may also be a picture in the sandbox: under `/tmp/ghost-attachments/` or in the app folder (`readSandboxPicture`, first bytes PNG, JPEG or WebP, at most 8 MB, never `..`). Order: made in this round, then the sandbox's file, then the branch, so an old `ref.png` on the branch never wins over the new one. The photo is never committed by this.
  2. The answer carries the small copy it already makes (720 px) as `images`, for models that can see; agent.ts puts `make_image` beside `view_image`, `playtest` and `make_3d`.
  3. When `order.json` lies beside the wanted picture (`.../raw/order.json` in the sandbox), no style lock is written and none is added: such orders bring their own light and colours. All others as today.
- **Red first:** in media-tools.test.ts: an attached picture as reference reaches the picture model with its bytes, and no commit holds it; a text file named .png and a path outside are refused before any hold; the answer has `images` and the web design check gets nothing. In style-lock.test.ts: `raw/pieces.png` with an order beside it writes no lock, without one it does as today.
- **Depends on:** nothing. Better with A6. About 120 lines.
- **To know:** the price of a picture does not change; the AI reads one more small picture, a few tokens. The safety check reads words, never the picture itself, as in Ghost Media today (lib/media/moderate.ts:16).
- **Gain:** Attach your child's drawing, pay for one picture instead of two, and the AI sees a bad picture before the next is paid for.

### B3. A link that stays
- **Files:** `lib/code/pages.ts` (workflow text :22-78, publishStep), `tests/pages.test.ts`.
- **Behaviour:** when `project.godot` is at the top and there is no package.json, the workflow that Ghost Code writes into the PERSON'S repository fetches Godot and its web template (same address and sums as sandbox-tools.ts, one constant), exports without threads, and publishes that folder with `.nojekyll`. A Ghost Pages file from before this step is replaced only after the person's tap, as today's older one is. Public repositories only, only when the person asks, as today.
- **Red first:** the workflow's shell part run in a scratch folder with a stand-in `godot`: a Godot project ends with an index.html to publish (today: "No index.html to publish"); a wrong sum stops; Vite and plain sites give the same text and result as before; publishStep offers the new file for a Godot project with an older one.
- **Depends on:** nothing. About 80 lines.
- **Note:** nothing is added under this repository's `.github/`. NOT CHECKED: a real publish of a 40 MB engine, how fast it loads on a phone.
- **Gain:** "Publish it" gives a play link that friends can open tomorrow.

### B4. A link while it is being built
- **Files:** new `lib/code/play-link.ts`; `lib/code/playtest.ts` (one argument `link`); `lib/code/live-preview.ts` (gzip); `lib/code/sandbox.ts:772` (startPreview takes a folder); `lib/ai/team.ts:123` ("there is no playable web build of it yet").
- **Behaviour:** `playtest` with `link: true`, after a play without errors and with a minute left: a CLEAN export (no driver, no fixed frames, no threads) to /tmp/ghost-play/web, the app's preview server started there, the card "Open the running app" once. The server sends .wasm, .js and .pck packed when the browser takes it, after its own secrets check (39.5 MB become 11.8: STUDY). Said to the AI: do this last, any later command of yours stops it. Failed export: one line, the facts of the play still stand.
- **Red first:** the export text holds neither the driver, `--fixed-fps` nor `paused`; the server gives .wasm packed and byte for byte the same when unpacked; no link after a play with errors; web apps start as today (live-preview.test.ts unchanged).
- **Depends on:** nothing; the preset is shared with playtest-eyes.ts. About 150 lines.
- **Limits said to the person:** works only while the task runs. Works for private repositories too.
- **Gain:** You play your game on your phone while Ghost Code is still at it.

### B5. Eyes for the sandbox
- **Files:** `lib/code/sandbox-tools.ts`, `tests/sandbox-tools-profiles.test.ts`.
- **Behaviour:** a part of its own in the games set, with a marker of its own (`screen`), so that images and sandboxes that already have `games` get it once: `xorg-x11-server-Xvfb`, `xorg-x11-xauth`, and Pillow and numpy for Python 3.12, pinned by sum like the others (the numpy sums in the file are for 3.13). When no `xvfb-run` comes along: our own small one. When it can not be installed: the reason is kept, it is not tried again each round, and the TOOLS line says "xvfb-run missing". Nothing else is held up.
- **Red first:** with the marker `games` there and `screen` not, the setup asks for these packages; with both, nothing is installed; a failed install still ends with the TOOLS line.
- **Depends on:** ONE try in a real sandbox first (are the packages there on Amazon Linux 2023, does Godot draw?): NOT CHECKED. Then the owner makes the games image anew (D3). About 60 lines.
- **Gain:** The AI sees every step of a blow in seconds, not only a few pictures after a minute.

### B6. New tunes are saved, and nothing is lost in silence
- **Files:** `lib/code/binary-kinds.ts`, `lib/github/pull-request.ts:26` (FILE_ASSET_TYPES), `lib/code/sandbox.ts:1067-1090` (LeftOut).
- **Behaviour:** `.res` is a known kind: first bytes RSRC or RSCC, at most 2 MB as all others (our tune is 1.4 MB). A save names the pictures, sounds and .res files it leaves out, eight names and a count, with "name them in commit_made_files".
- **Red first:** in commit-binary-assets.test.ts a .res with RSCC is committed byte for byte, a program named .res is refused; in the save tests a changed hero.png and tune.res are named.
- **Depends on:** nothing. About 80 lines.
- **Gain:** The music the AI wrote is still there tomorrow.

### B7. "Make me a game" finds the ready game
- **Files:** `lib/code/studio.ts`, `lib/code/agent.ts` near :1083, `lib/code/preflight.ts:55`.
- **Behaviour:** a game agent, a repository without code, and either the word Godot or our studio among the references: Ghost Code does not begin an empty game. It asks once with `ask_choice`: "Start from the ready Godot game" (a link to GitHub's page for a new repository from our template) or "Build it from nothing". No Godot word and no studio: a web game, as today (gamer-godot.test.ts:71 stays).
- **Red first:** the question comes in that case and only once; never in a repository with code; the web default is unchanged.
- **Depends on:** A4, D1, D2, and the owner's yes to D5. That GitHub's prefilled page works, and that Ghost Code's GitHub connection sees the new repository at once: NOT CHECKED. About 90 lines.
- **Gain:** A person with only an idea ends up in a game that already plays, not in an empty folder.

### B8. MONEY, ALONE: a sharper picture when it is needed
- **Files:** `lib/code/media-tools.ts:376-440`, the price list it reads, its tests.
- **Behaviour:** `make_image` takes `size: "2K"`; the hold and the shown price are those of 2K; 1K stays the default. The cheaper stand-in model is not used silently for a 2K wish.
- **Red first:** the hold and the bill of a 2K picture; an empty balance refuses before the call; without `size` all is as today to the last digit.
- **Depends on:** one real place at 1K, looked at, that shows it is needed. Heroes do not need it (608 px high at 1K, floor 360: STUDY on a test sheet). About 60 lines.
- **Gain:** Painted worlds stay sharp on a big screen.

### B9. "Use in Ghost Code" on a picture
- **Files:** `components/studio/MediaViewer.tsx`, the hand-off behind `components/chat/BuildBriefButton.tsx`, the task's attached pictures.
- **Behaviour:** a button in Ghost Media and the Library opens Ghost Code with that picture attached at full size and see-through ground kept (today the person saves and attaches by hand, shrunk to 1600 px JPEG on white: STUDY).
- **Depends on:** B2, else it leads to a refusal. About 150 lines. Read again before building: I did not follow this path in the code myself. The page has a size limit (perf-budget.json), so the button's code is loaded only when tapped.
- **Gain:** A picture made in Media stands in the game two taps later.

## Waves, three at most
| Wave | Studio | App |
|---|---|---|
| 1 | A1, A2, then the joined tree is merged | B2 |
| 2 | A3, A4 | B1 |
| 3 | A6 | B3, B4 |
| 4 | A5, A7 | B5 |
| 5 | | B6, B7 |
| 6 | | one real trial from start to end, then B8 or B9 |

B1, B2 and B5 touch different places; B3 and B4 too. B1 and B7 share a file: one after the other.

---

# (C) From an idea or a picture to a game with a link
| Step | The person | Who works | Needs |
|---|---|---|---|
| 1 | Talks about the idea in Ghost Chat, or makes a picture in Ghost Media | Chat writes the build brief (there today); Media paints | a button for the picture: B9 |
| 2 | Taps "Use this template" on GitHub, picks the new repository in Ghost Code | Studio: the ready game | A3, A4, D1; the hint: B7 |
| 3 | "A lamplighter in a flooded city. This is my hero" with the drawing | Ghost Code (Ghost Gamer or Ghost Slash) reads the game's AGENTS.md and one skill | B1 |
| 4 | Sees one picture with its price, taps "This one" | Studio's `hero.py` orders, Media's picture model paints once, the AI looks | B2, A6, A7 |
| 5 | Waits | Studio: cut, check, bake, 25 moves; place by code for nothing, or painted (7 pictures) if the person wants to pay; tune by code | there today by STUDY; Python parts sure with B5 |
| 6 | Plays while it is built, says "jump higher" | Ghost Code changes `game/data.gd`, `studio check`, `playtest`, link | A2, B1, B4 |
| 7 | Reads the pull request in plain words, merges | Ghost Code commits hero, tune and rules | B6 for the tune |
| 8 | "Publish it" | GitHub Pages builds the game; the link stays | B3 |

**Still missing when A and B are done**
- Nobody has gone this way from start to end with a real sandbox, a real AI and a real picture. That trial (wave 6) comes before any promise to people.
- Step 2 is a tap on GitHub, not in our app. Making the repository inside the app would be a later pull request with its own yes from the owner.
- A private game has no link that stays; only B4's. Stage 5 of Remi Studio (own hosting) would solve it, and it costs money.
- One kind of start game. A fighter or a 3D adventure begins with less until its start is finished.
- The first load is about 14 MB packed for the start game. Phones were not tried.
- Chat and Media do not know a game that exists: they give words and pictures INTO Ghost Code, nothing comes back. The Remi page is the place for that (REMI-STUDIO.md, Stages 2.6 and 3).
- No sung songs, no spoken story.

---

# (D) What needs you
1. **Merge order.** First A1 and A2, then the big joined studio. The other way round, Ghost Code can not open the studio.
2. **One tap for the start game.** Make an empty repository on GitHub (for example `godot-start-side-action`). We fill it by a pull request. Then: Settings, tick "Template repository". It must be public if other people shall use it. Is the studio itself to be public or private? A3 makes both possible.
3. **The games computer of Ghost Code.** One try in a real sandbox (some minutes of paid sandbox time), then the image for games must be made anew (`scripts/ghost-code-run/make-sandbox-image.ts games`) and its new number set in Vercel as GHOST_SANDBOX_SNAPSHOT_GAMES. Keys stay where they are; never write one into a chat.
4. **A little money for one honest trial.** Two hero pictures, about 7 to 11 cents; if wanted a painted place, about 35 to 39 cents (price tables, never yet a bill); the AI's own steps; sandbox minutes.
5. **Three yes or no.** (a) Shall Ghost Code offer our ready Godot game to everybody who asks for a Godot game (B7)? (b) `playtest`, and with it the link of B4, stays with Ghost Gamer and Ghost Slash only, your rule of 11 December. Keep it? The plan keeps it. (c) Web games stay the default when nobody says Godot. Keep it? The plan keeps it.
6. **Money change B8** is yours alone to approve, and only after you have seen a real 1K place.
7. **GitHub:** when you connect GitHub for chosen repositories only, the new game must be ticked there too.

# Not checked
Amazon Linux and the real cloud sandbox; GitHub's own archive with `.gitattributes`; a template tap; a real AI on any task; a real picture from an order; a publish of a Godot game; phones; other open pull requests of the app that may touch the same files; the app's test suite (nothing was changed). Line counts are my estimates, without tests.
