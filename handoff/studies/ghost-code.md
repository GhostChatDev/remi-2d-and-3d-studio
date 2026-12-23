# Ghost Code and the studio: one task followed from message to pull request
23 December 2026. App: /home/user/wt/gcmain (709d238). Studio: /home/user/wt/skills (0791dcc) and /home/user/wt/all (394dfb7).
Words: RUN = I ran it here. READ = read in code. NOT CHECKED = nobody has seen it. No real Vercel sandbox and no model was used.
"Sandbox-like" = Godot 4.7.2, CI=1, no DISPLAY, no xvfb-run on the PATH (that is what lib/code/sandbox*.ts sets up).

## In one paragraph
The pieces fit better than expected: same Godot (4.7.2), Node 22, read-only "reference repositories", view_image, and the studio's AGENTS.md
is cut to size for Ghost Code. But the road has five holes. (1) After the joined tree is merged the studio is 118 MB packed and Ghost Code refuses
to copy more than 60 MB: no sandbox at all. (2) A new game has no place to go: the start is 701 files, Ghost Code saves 150 a message, and three
sound files can never be saved. (3) The sandbox has no hidden screen, so all eyes of tools/godot are blind and `studio check` is red for ever.
(4) In a new repository "a pixel action game" becomes an HTML page. (5) Ghost Code does not know a studio game: it tells the model to write its
own feel numbers and says "nothing can be run to verify".

## 1. "Make me a pixel action game about a lamplighter", studio repo connected
| Step | What happens | Where |
|---|---|---|
| Brief | Reads only AGENTS.md, PRODUCT.md, DESIGN.md at the top, 6,000 characters each. Studio AGENTS.md is 5,915, not cut (RUN). 85 characters are left; the studio has a test for it | project-brief.ts:21, :25; contents.test.js:79 |
| Weight of the brief | "repository's text, not Ghost Code's rules"; the person's words win. Good, no clash | project-brief.ts:35-38 |
| Skills | The app never looks for .agents/skills (grep: no hit). AGENTS.md of the skills branch names a skill per job, so read_files opens them. Enough. In tree `all` AGENTS.md has no skills yet | agent.ts:348 are the person's own Skills, another thing |
| MCP | .mcp.json of a repo is not read (grep: no hit). The shell command cli.mjs is the way | - |
| Kind of task | Any project.godot in the repo: not web, Godot rules, games tools. RUN: true for all agents | platform.ts:88, sandbox-tools.ts:165 |
| Copy into the sandbox | Tarball over 60 MB: "the repository is too big to copy", nothing runs in that round. RUN sizes: main 39 MB, all 118, skills 118, place 119, band 125 | sandbox.ts:84, :302 |
| `studio.gd new ../my-game` | Outside /vercel/sandbox. A save reads only that folder: the game is lost, or lands inside the studio | sandbox.ts:58, sandboxChanged :1125 |
| Own repo for the game | The app cannot make one (grep /user/repos: only listing) and has no link to github.com/new | - |

## 2. The same in a new repository with the studio as reference (the right shape)
- The app has it already: + menu, "Reference repositories", up to 3, copied read-only to /tmp/refs/owner/name (sandbox.ts:356-399, reference-words.ts:4). The same 60 MB limit applies (:372).
- `studio.gd` runs from a read-only copy as another user (RUN: `list`, under 1 s).
- Empty repo: refused, "Add a first commit (README)" (preflight.ts:55). Then `new .` is REFUSED because README.md is there (RUN). A circle.
- The words have no "Godot" and the repo has no project.godot: scope becomes web, tools none (RUN gameDefaultsToWeb = true for []). References are not asked.
  Tests keep it so on purpose: tests/gamer-godot.test.ts:71 "Godot is never the default". A studio reference is the missing yes; the default for all others stays.
- A game made by `new` (RUN on a game of the skills branch): 701 files, 17 MB; 503 in kit/, 121 in tools/, 34,000 lines that count as code.
  Saving: 25 files a commit (pull-request.ts:13), 6 commits a message (limits.ts:45, tools.ts:1974) = 150 files. It needs 28 commits.
- Three files can never be saved: kit/sound/parts.res (0.7 MB), kit/sound/bands/held_moon.res (3.3 MB), game/tune.res (1.4 MB). They have a NUL byte and `.res` is no known kind
  (binary-kinds.ts KINDS, tools.ts:3310). Without them (RUN): "SCRIPT ERROR ... snd_band.gd:179", `CHECK: FAIL, 2 red`.
- Pictures must be NAMED in commit_made_files; the round-end save leaves them (binary-assets.ts:6). 54 of them, 7.6 MB: fits in one or two calls.

## 3. "Add a heavy blow to my game" in a game made with `studio new`
| Step | Sandbox-like result |
|---|---|
| AGENTS.md of the game | 2,989 characters, whole. Names skills, commands, what to change where. Very good |
| `cli.mjs script check` | RUN: works, 6 s |
| `cli.mjs handbook read "36 §2"` | RUN: works only when the studio is there. In a game alone: "This needs the studio ... Set STUDIO". With STUDIO=<folder> it works |
| `cli.mjs game start pictures=none`, `input`, `until`, `stop` | RUN: works without a screen, and the keeper lives on between commands (7 s, then 0.1 s each). In the real sandbox NOT CHECKED |
| `game start`, `look moves`, `look move`, `game shot` | RUN: refused, "There is no screen here, and xvfb-run is not installed" (also `look moves`, which only lists names) |
| `studio check` | RUN with that one test: RED, "the build machine must have xvfb-run". test_look_play.gd:10 reads CI, and the app sets CI=1 for every command (sandbox.ts:112). test_look_film is slow-listed, test_look_play is not |
| the app's `playtest` | RUN its own driver on a studio game: starts, 240 frames, no error, names the actions (act_jump ...). 6 s. Works |
| `playtest` with pictures | READ: Web export of a copy in Chromium, up to 6 pictures at 640 px. The studio start is gl_compatibility with a Web preset, and a second [autoload] block is accepted by Godot (RUN). Whole way NOT CHECKED |
| look at film.png | view_image: PNG up to 1 MB, 6 a round (view-image.ts:12). 110 films of ours: middle 0.1 MB, 3 over 1 MB. Fits |
| draw.gd (paint and bake) | works headless by design; time on 2 CPUs NOT CHECKED |
| the pull request | data.gd, hero_body.gd, hero.png, a test: small, fits. A kit by `kit_add` is 40 to 120 files: split into commits by itself (tools.ts:3329) |

## 4. The sandbox
| Need | There? | Where |
|---|---|---|
| Godot 4.7.2 | yes, same version | sandbox-tools.ts:47 |
| Export templates | Linux and Web, games profile only | :59 |
| Node 22, ffmpeg | yes | :41 |
| xvfb-run | NO, in no profile (grep). Mesa and libX11 come with Blender's part | :77 |
| Python | 3.12, WITHOUT Pillow and numpy. PyPI is allowed, so `pip install pillow numpy` should do | :25, allowed-hosts.ts:5 |
| tools/pictures (hero, place) | only in the studio, not in a game | needs the reference |
| Time | 120 s a command, 240 at most; 11 min a round; 15 min of sandbox a round, 60 a message; 40 commands a task | sandbox.ts:99, limits.ts:14, :48-52 |
| Machine | 2 CPUs. Memory and disk: not written in the code, NOT CHECKED | sandbox.ts:41 |
| Network | npm, PyPI, GitHub, and few more; no asset sites. Our shelf lives in the repo: fine | allowed-hosts.ts |
| One secret-looking name | proof/relay-yard/story/lamp_key.json is taken out of the copy ("key"). Relay Yard's story test would miss it | path-rules.ts:64 (RUN) |
21 tests of `studio check` took 28 s on this machine in others' logs; on 2 CPUs NOT CHECKED, but far under 240 s.

## 5. Two teachers in one prompt
In a studio game the model gets the studio's AGENTS.md AND the app's Godot feel rules. They disagree:
| The app says | The studio says |
|---|---|
| Write FEEL.json first (feel-rules.ts:21) | numbers live in game/data.gd |
| One constant in the player script, seconds and tiles (:22) | HERO and MOVES in data.gd, steps and px |
| Hit stop 0.04-0.10 s, one number (:10); feel-pack HIT_STOP_SEC 0.08 | by weight: 2, 4, 6, 8 steps in crowds (0.03-0.13 s), 8 to 16 in duels (36 §3) |
| Shake: one trauma value | pushed along the blow, then slow waves; nothing over 4 px at 180 lines |
| Get godot-smoke and feel-pack from game_kit | kits action, feel, look; `studio check` |
| "No pictures ... print what you need to see" (:25) | film it and look |
| "There is no test bot for Godot yet" for all agents but Gamer and Slash (:29) | there are 68 tests and a bot |
| make_image: hero, foes, tiles, one pose per picture (media-tools.ts:179) | two pictures, 25 moves by hero.py; or by code |
| design/STYLE-LOCK.md (style-lock.ts:8) | STYLE-LOCK.md at the top |
| THIS REPOSITORY'S CHECKS: none ... "nothing was verified here" (repo-kind.ts:252; RUN: checksForRepo = null) | `studio.gd -- check` |
The app's kits are not bad: for a Godot game that is not ours they stay. In ours they are a poorer second set.
The app's playtest is good and complements the studio (exact frames, errors, Chromium pictures). Keep it.

## 6. Order of work
Studio (one PR each, before the joined tree is merged):
S1. .gitattributes: `export-ignore` for the pictures of design/ and of proof/arcade/games: RUN with tar, 23 MB. Only design/ = 58 MB: too near. A test: `git archive` under 40 MB. 40 lines.
    Price: a ZIP download has no example pictures, and the example games run whole only from a git clone. NOT CHECKED at GitHub, but its tarballs are made by git archive.
S2. No screen is not red: in test_look_play, test_look_film ask STUDIO_CI (set in proof-checks.yml by the owner) instead of CI; the Refusal in lib/godot.mjs names `game start pictures=none` and, in Ghost Code, `playtest` with pictures; `look moves` without a screen. 40 lines.
S3. `new` accepts a folder with only README, LICENSE, .gitignore, .git: README kept, the lines of .gitignore joined. 30 lines with test in test_starters.
S4. A game to begin with in one tap: `tools/studio.gd -- new` into a repo of its own per kind, marked "Template" on GitHub (owner's tap). Then no 28 commits, no .res problem at the start. Script and test that it is not older than the studio: 80 lines.
App (each under 400 lines, tests first, by itself):
A1. lib/code/studio.ts, one function `studioOf(paths, references)`: "game" (studio.json), "studio" (CONTENTS.md + tools/studio.gd) or none.
    - a reference that is the studio: Godot = yes (web default, tools profile), env STUDIO=/tmp/refs/...
    - in a game: STUDIO_RULES instead of GAME_FEEL_RULES_GODOT; godot-smoke and feel-pack not offered; playtest stays. In the studio itself: "a new game never goes in here".
    160 lines + tests in gamer-godot.test.ts, game-kit-offer.test.ts.
A2. repo-kind.ts checksForRepo: tools/studio.gd + project.godot gives `godot --headless -s tools/studio.gd -- check`. 25 lines. Needs S2 first, else it is red for ever.
A3. sandbox-tools.ts, games profile: xorg-x11-server-Xvfb with xvfb-run, libXinerama; Pillow and numpy pinned by hash for 3.12; the marker asks for both, so that an old image is mended. Then make-sandbox-image.ts games (owner, costs sandbox minutes). 45 lines. Package name on Amazon Linux 2023: NOT CHECKED, try in one real sandbox first.
A4. binary-kinds.ts: `res`, first bytes RSCC or RSRC (RUN: ours are RSCC), up to 5 MB like GLB. 15 lines.
A5. Later, when S4 is too stiff: tool `start_game(kind, name)`: code runs `new`, code makes ONE commit of the whole tree (commitOn already sends small text inside the tree; 57 blobs) on the work branch. The model pays nothing. 250 lines.

STUDIO_RULES, text for A1 (about 900 characters):
"THIS IS A GAME OF THE GODOT STUDIO. Its AGENTS.md decides how it is built. Before a job read .agents/skills/<name>/SKILL.md, one file. Numbers of the feel live in game/data.gd; write no FEEL.json and no second
kit; never change kit/. Facts: node tools/godot/cli.mjs (join several calls with && in one command; you have 40). Loop: test red, change one thing, script check, game until, look move or playtest with pictures, view_image, say what you see.
Handbook: handbook read \"36 §2\"; the studio is at $STUDIO when it is a reference. Before the commit: godot --headless -s tools/studio.gd -- check, by itself, with no pipe. Name pictures and .res files in commit_made_files.
A picture for the hero: tools/pictures/hero.py order gives the words for make_image, two pictures, not one a pose."

## 7. For the owner to decide
- Godot tools (playtest, Godot kits) are for Ghost Gamer and Ghost Slash only (his rule of 11 December, agent.ts:1185). In studio games all agents could use cli.mjs anyway; shall playtest follow?
- Shall "Reference: the studio" be there by itself for the two game agents? A1 leaves it to the person's tap.
- CI without .github: games have no workflow; A2 makes the sandbox check the proof. A workflow in the template repo (S4) is the owner's own file; Ghost Code never adds one.
- Never put a line "400-line review limit" into the AGENTS.md of a game: it switches on the hard limit (review-limit.ts:20) and a copied kit counts as code. Today's words do not switch it on (RUN: null).

## 8. Not checked
A real sandbox (speed, memory, Xvfb, the keeper between commands, the size of the image), hero.py and place.py there, whether make_image returns what `hero.py cut` needs, a real model on the task, playtest pictures of a studio game, `studio new` from start to end in my own copy (the queue for the machine was too long; I used a game that the skills worker made with it).
