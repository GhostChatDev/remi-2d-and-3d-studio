# Start here: Remi Studio, handed over on 25 December 2026 🐸

The owner goes on with another account. All work was stopped and saved. This page is all a new session needs; read only the part of your job after it.

## 0. Begin like this
**Paste this as the first message** (the session needs both repositories, `GhostChatDev/remi-2d-and-3d-studio` and `GhostChatDev/ghost-chat`):
> Fetch the branch `claude/friendly-hamilton-xpwrse` of remi-2d-and-3d-studio and read `handoff/NEXT.md` first. Go on with job 1. At most 3 jobs at once, finish one before the next. Use the pretend AI only: nothing that costs money without my yes. Save to GitHub often and send me films and pictures. Don't merge and don't open a pull request before I say so.

```
git fetch origin claude/friendly-hamilton-xpwrse && git switch -c <your branch> FETCH_HEAD
node tools/setup.mjs godot
```
Only one account works on this branch at a time.

**The owner:** not a developer. Short, plain words, no long dashes. Loves pictures and films. Games they name are for the feel only: never write such a name into a file. No paid calls, no paid pictures, no paid tests without their clear yes. They merge. 3D waits until all 2D is done. The other rules: [HANDOFF.md](../HANDOFF.md), section 1.

### The jobs, in this order
| | Job | State | Next step |
|---|---|---|---|
| 1 | **AI edits a game and sees it** (section 4, step 1) | Remi's half is built, tests green, two judges had just begun | Two strict judges, mend, second look, then ask the owner for a pull request |
| 2 | **Remi's hands, pencil as a staff, the duel** (2 A) | Music done, hands half done | Finish hands, then staff play, duel, judge, films |
| 3 | **First ten minutes of the Drowned Map** (2 B) | Playable, mended once | Film to the end, web build, second judge |
| 4 | **Run and shoot** (2 C) | Built, mended once | Second judge. After job 1, both touch `web/remi` |
| 5 | Ghost Chat: four safety fixes (section 3) | Built, near tests green | Move onto the newest main, all tests, pull request (the owner said yes) |
| 6 | Steps 2 and 3 of the AI (section 4) | Planned | After job 1 |
| 7 | Everything else (section 5) | Not begun | In that order |

**The order for job 1**, word for word, is `scripts/remi-ai-edits-and-sees.js`: the builders are done, go on at "judge 1". What the builders said, with what is weak and not checked: `reviews/remi-ai-edits-built.json`. Without the Workflow tool: give the judge's text to one helper, the attacker's to another, and what they find to a third who mends.

## 1. Where everything is saved
| What | Where | State |
|---|---|---|
| Studio, `main` | merge `89b3abb` | Everything up to 24 December, 19:00, and the button "Take a picture" (pull request 11, begun by Ghost Architect). **remi.ghostchat.tech runs from it** (Vercel) |
| Studio, new work | branch `claude/friendly-hamilton-xpwrse`, on top of `main`, no pull request | The commits below |
| Ghost Chat | branch `claude/friendly-hamilton-xpwrse`, on top of main `c5434e54`, no pull request | Four safety fixes, then two commits for the game builders (section 3) |
| Apps | sent to the owner on 24 December | Built, not tried on a real phone, Mac or Windows |

New commits in the studio, oldest first:
1. **The first ten minutes of the Drowned Map, and the duel** (`4731339`).
2. **Run and shoot** (21 commits, `cee3a50..` up to `8480c7e`).
3. **The music without its glitch** (`1104d31`). This is the last finished state.
4. **UNFINISHED: the shorter pencil and the hands** (`511c5b5`). Does it get in the way of something else, begin at `1104d31`.
5. **Main joined in** (`22040e5`), then **the AI's hands and eyes, and the box Build** (the commit after it).

## 2. The three jobs that were running
These three were stopped on 24 December and have not run since. Their orders, word for word, lie in `handoff/scripts/` (they name folders of the old machine: change those first). The small scripts that filmed Remi and made the sheets of pictures lie in `handoff/parts/remi-film-tools.tar.gz` (`hands/film.sh`, `hands/sheet2.sh`, `hands/m.sh`, `ten/film.sh`).

### A. Remi's hands, the pencil as a staff, one flow
Order: `scripts/remi-staff-hands-flow.js`. The wish: `showcase/drowned-map/GAME.md`, "The owner after the first duel film".
- **Done:** the music. What was found: `reviews/drowned-map-music-glitch.json`. Nobody has listened yet: the owner should.
- **Half done, step "pencil and hands":** the pencil is shorter and slimmer, a grip rule (`kit/paint/pnt_frog_grip.gd`), new hand pictures, stand, walk, run and turn on the new grip. `test_remi_figure` and `test_remi_moves` were green shortly before the stop. **`test_remi_duel` had 10 red lines:** the short pencil comes too late before his chest, and crosses his eyes or mouth on the way into `high_2`, `back_1`, `middle_2`. The last change (guard poses in `poses.txt`, the bow round his face in `pnt_frog_guard.gd`) was not tried.
- **Look at with care:** some lines of `test_remi_figure` and `test_remi_moves` were changed to follow the new wish (pencil level instead of on the shoulder, one hand free while he stands and runs). Are they as strict as before?
- **Then:** the same step's film (`hands.mp4`), staff play and flow, the duel with the staff (fighters stay a staff's length apart, never inside each other), a judge, mending, a second judge. Then the owner sees `hands.mp4`, `staff_moves.mp4`, `duel.mp4`, `repel.mp4`. Aim: 9.5 of 10.

### B. The first ten minutes of the Drowned Map
Order: `scripts/first-ten-minutes-playable.js`. First judge: fun 5.5, feel 7.8, look 8.7, story 8.4, sound 7, clear 4.5 (`reviews/drowned-map-ten-minutes-judge-1.json`).
- **Done:** nearly all he found is mended; the list and the numbers of the bots are in `showcase/drowned-map/BUILD-LOG.md`. All tests of the game are green, also together with the Remi of the duel (state `1104d31`), and a good bot plays it to the end.
- **Left:** the film stopped at the ditch; the web build is still the one from before the mending; the second judge; the picture memory. The block and repel button and the duels are not in this game yet, afterwards its fights must be balanced anew. For a person it is perhaps six to eight minutes, not ten.

### C. Run and shoot, the third kind of game on Remi's page
Order: `scripts/remi-kind-run-and-shoot.js`. First judge: 7 (`reviews/run-and-shoot-judge-1.json`), mended (`reviews/run-and-shoot-mended-1.json`, with what is weak and not checked).
- **Left:** the second judge. Then it can go to `main` and with it onto the live page. Build the apps anew after that.

## 3. Ghost Chat: the four safety fixes, then Remi can be switched on
The owner said yes to this pull request once it is tested. It waits because Ghost Code, Chat and Media are being finished first.
- `8fdc021a` an order counts only after a tap · `7b6a5abb` a kept profile stays · `d56c1b68` an order is never lost · `6bc03008` a long order says how many lines it has. About 95 lines of code, the rest are tests.
- **Checked:** types clean, 57 near tests green. **Not yet:** the whole `npm test`, build and page sizes, a second pair of eyes.
- **Next week:** move them onto the main of that day, check, open the pull request with these four only, tell the reviewer. The owner merges, then sets `NEXT_PUBLIC_REMI_URL` to `https://remi.ghostchat.tech/`.
- The two commits above them (`41bce004`, `2a6b0afb`: Ghost Code's game builders know the studio's tools and get a screen that isn't there) are a pull request of their own. Ask the owner first.

## 4. The big one: AI that edits the game and sees it
The owner, 24 December: "Build 1 completely. Those missing tools build it. Eyes and ai you say. Step 2 build it. what is your solution?.. Step 3 build it also". So: yes to building all three. **Ask again before anything that costs money** (also a test with a real model), and show the measured price before it goes live. **Remi's half of step 1 is built (25 December). Steps 2 and 3 are not.**

### Step 1: say it, the AI changes it, looks at it, you play it
- **The wish:** as in Ghost Code's Playground: say what to change, the game runs again right there. Remi edits one hero, foe, room or game; Ghost Code makes whole games.
- **Built in `web/remi`:** `page/hands.js` (what the agent may change, and a strict reader of its answer), `page/eyes.js` with `godot/eyes.gd` and `godot/behind.gd` (picture, facts and a test player in a hidden room, so the person's own game is never disturbed), `page/helper.js` (the round), the box in `page/builder.js`, the talk with Ghost Chat in `page/ghost.js`. More in `web/remi/README.md`.
- **How it goes:** what Remi understands by himself he does at once and free. The rest goes to the agent, is tried in the hidden room, looked at and mended (three tries at most), and only then changes the game, as one step for Undo. Then before and after, **Keep** or **Undo**. What stays broken is taken back. Big wishes become an order for Ghost Code.
- **Numbers:** of 80 wishes of beginners (`tests/exam.json`) 38 cost nothing, 5 are big, 37 need the agent. The agent in all tests is a pretend one (`tests/pretend.js`).
- **Tests:** 194 page tests green, run again before the hand-over. The builder also had the browser parts and the Godot tests green; those were not run again.
- **Ghost Chat's side is not built.** The contract for whoever builds it: [web/remi/ASK.md](../web/remi/ASK.md). Model: their Playground's chat, whose one route keeps sign-in, holds and credits. The money part is a pull request of its own. First try with a real model only with the owner's yes, with the 80 wishes as the exam.
- **On remi.ghostchat.tech alone** the box does the free wishes here and copies the order for the rest, as before.

### Step 2: a game of Ghost Code opens in Remi, and goes back
**The solution:** Ghost Code starts every game from our starters (`tools/studio.gd new <kind>`). So hero, foes, rooms, feel and tune always lie in the same few files (`game/data.gd`, `game/hero_body.gd`, `game/foe_body.gd`, `game/place.gd`, `remi.json`), and Remi knows them.
1. "Edit in Remi" beside such a game reads only these files. Remi shows the hero, the foes and the rooms as cards; one card is edited at a time.
2. "Save" writes only the changed ones back, as one commit on a branch of the game. Ghost Code's own code is never touched. Was the same file changed meanwhile, both versions stand side by side.
3. "Build more with Ghost Code" goes the other way: the order is written and waits for the person's tap (this exists).
4. A game that was not made from our starters gets an honest "I can't open this one", with "ask Ghost Code" beside it.
- To build first: the way back, from a game folder to `remi.json` (`tools/remi.gd` only goes forward). Test: there and back gives the same game, for every kind.

### Step 3: the AI writes new behaviour, and it runs at once
- **The idea:** a small script (a foe that throws bombs) is handed to the running web game, compiled there and put in, without a new export. **To be tried first, not promised:** does our small web Godot compile a script at run time, how fast, and what happens with a faulty one.
- **Safety before anything else:** a script in a web game can reach the page. So it may only use a short list of words of ours, is checked before it is compiled, and runs in a frame of its own address without sign-in or saved games.
- **If the try fails:** a list of building blocks (moves, waits, throws, calls) that the AI joins and the game reads as data. Less free, safe, and it surely works.

## 5. All other tasks, in the owner's order
From PLAN.md, section 4b, and earlier wishes. None of these has begun unless it says so.
1. More kinds on the page: One against hundreds · Sky shooter · Lamp puzzle · Guard the light · small tries of a castle and of a duel as films.
2. The seven painted arts (`kit/art`, built) as templates to pick from on the page.
3. More to build with: up to five rooms with doors · one pull for a whole move · a view with hit boxes and single steps · a picture and a short film of a game · more foes, lifts, double jump, hats, signs with words.
4. An own picture as the hero: the free way first, drawn by AI only after the owner's yes.
5. A person's games on all their devices. 6. A wall of games, with reporting and taking down from the first day.
7. The Drowned Map: the other foes and bosses of story 1, story 2, then the hand-over test with Ghost Code (costs money, only with a clear yes; count how often it mends and how often it starts over).
8. Our own Godot studio in the browser: [REMI-STUDIO-GODOT.md](../REMI-STUDIO-GODOT.md).
9. Apps: wait for the owner's word from real devices; build anew after the page changes; in the web app the music goes on in the background.
10. A handbook chapter for `kit/world` and `kit/art`, and `art` in the table of AGENTS.md.
11. 3D (night street, low poly people) rests until all of 2D is done.

## 6. Known faults
- **The packed studio is 45.1 MB, 40 are allowed** (`design/source/archive.test.js`, red on the branch). Before the next pull request: the tunes of the Drowned Map (4.3 MB) are made by `tools/make_sounds.gd`, and the pictures `things*.webp` of four rooms by `tools/room_sheets.py`, so they can stay out of the copy like the other pictures that a command makes. **Measured: that gives about 41 MB, so about 1 MB more must be found.** The test must then know both, each only while its source lies in the copy. Do not raise the limit.
- **Ghost Code's "done gate"** counts tests that were red on `main` before the task as the agent's own (`lib/code/finish-gate.ts` in ghost-chat), so an agent goes round and round and spends credits. The owner: others handle it. Until then give Ghost Code no task in this repository without the words "Proof Checks is red on main already, do not chase it".
- **The live page sometimes hangs at "loading"** in our automatic browser (not on the owner's phone). Not known whether people meet it. Once Vercel's own check stopped the browser ("Code 21").
- `test_remi_hands` runs longer than its limit of steps: split it. `test_remi_duel` leaves two bodies unfreed at its end.
- "Proof Checks" on GitHub is red: some tests are too slow for GitHub's machine (`test_starters`, `test_from_remi`, `test_kits_alone`, `test_pnt_skin`), `test_kits_alone_fights` loses its folder there. They are green here.
- Too long: `pnt_frog_solve.gd`, `pnt_frog_moves.gd`, `cmb_duel.gd`. Small things: Odo's wave looks like a salute; `CmbHero.takes()` sets health and meter back; foes can't climb a step of two tiles; the counter's points are not joined to the levels.

## 7. What only the owner can do
Listen to the music · try the apps on real devices · merge · switch Remi on in Ghost Chat · yes or no to: paid tests of the AI, paid pictures, the hand-over test · the question to the Godot Foundation about its name.
