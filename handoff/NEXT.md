# Where we stopped, and what comes next 🐸

24 December 2026, evening. The owner: "we need to pause now, ghost code chat and media is not yet finished... save all task you have we continue it next week". All running work was stopped and saved. Read this page first, then only the part of your job. The rules in [HANDOFF.md](../HANDOFF.md), section 1, hold.

## 1. Where everything is saved
| What | Where | State |
|---|---|---|
| Studio, `main` | merge `e776969c` | Everything up to 24 December, 19:00. **remi.ghostchat.tech runs from it** (Vercel) |
| Studio, new work | branch `claude/friendly-hamilton-xpwrse`, on top of `main`, no pull request | The commits below |
| Ghost Chat | branch `claude/friendly-hamilton-xpwrse`, on top of main `c5434e54`, no pull request | Four safety fixes, then two commits for the game builders (section 3) |
| Apps | sent to the owner on 24 December | Built, not tried on a real phone, Mac or Windows |

New commits in the studio, oldest first:
1. **The first ten minutes of the Drowned Map, and the duel** (`4731339`).
2. **Run and shoot** (21 commits, `cee3a50..` up to `8480c7e`).
3. **The music without its glitch** (`1104d31`). This is the last finished state.
4. **UNFINISHED: the shorter pencil and the hands** (`511c5b5`). Does it get in the way of something else, begin at `1104d31`.

## 2. The three jobs that were running
At most three at once. One is finished before the next begins. Their orders, word for word, lie in `handoff/scripts/` (they name folders of the old machine: change those first). The small scripts that filmed Remi and made the sheets of pictures lie in `handoff/parts/remi-film-tools.tar.gz` (`hands/film.sh`, `hands/sheet2.sh`, `hands/m.sh`, `ten/film.sh`).

### A. Remi's hands, the pencil as a staff, one flow. Go on here first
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
The owner, 24 December: "Build 1 completely. Those missing tools build it. Eyes and ai you say. Step 2 build it. what is your solution?.. Step 3 build it also". So: yes to building all three. **Ask again before anything that costs money** (also a test with a real model), and show the measured price before it goes live. Nothing of it is built yet.

### Step 1: say it, the AI changes it, looks at it, you play it
- **The wish:** as in Ghost Code's Playground: say what to change, the game runs again right there. Remi edits one hero, foe, room or game; Ghost Code makes whole games.
- **Hands, exist:** all of `web/remi/page/`: `Remi.choices.change(now, parts)` is the one way in, whole and inside its limits; rooms (`room.js`), moves (`moves.js`), sounds, feel, colours. To build: a short list of these for the AI, in words and with limits, made from `choices.json` and never written by hand.
- **Eyes, to build:** (1) a new word in `web/remi/godot/bridge.gd` that sends a small picture of the running game, as `moves.gd` already does for one move; (2) facts beside it: where everything stands, can the light be reached (`way.js`), what the last seconds of a test player gave (falls, hits, time). Small: about 640 px wide, one before and one after.
- **The round:** wish, change, game runs, picture and facts, at most two more mends, then "before / after" with **Keep** and **Undo**. A change that makes the light unreachable is never handed over.
- **Ghost Chat's side:** model it on the Playground's chat: `app/api/playground/chat/route.ts` hands the message to the chat's own route (`asPlay`, `lib/playground/caller.ts`), so sign-in, holds, credits and limits stay in one place. New: a pair of messages in `lib/remi/bridge.ts` (wish, game and picture in; words and parts out), a strict reader of the answer like `readAnswer` in `lib/playground/ask.ts`, the price line. The money part is a pull request of its own.
- **Without Ghost Chat around it** Remi's own word rules (`wish.js`) go on working, free.
- **Tests without paying:** a made-up model that answers from a list; 200 wishes as the exam (REMI-STUDIO.md, stage 3).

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
- **The packed studio is 45.1 MB, 40 are allowed** (`design/source/archive.test.js`, red on the branch). Before the next pull request: the tunes of the Drowned Map (4.3 MB) are made by `tools/make_sounds.gd`, and the pictures `things*.webp` of four rooms by `tools/room_sheets.py`, so they can stay out of the copy like the other pictures that a command makes. The test must then know both, each only while its source lies in the copy. Do not raise the limit.
- **The live page sometimes hangs at "loading"** in our automatic browser (not on the owner's phone). Not known whether people meet it. Once Vercel's own check stopped the browser ("Code 21").
- `test_remi_hands` runs longer than its limit of steps: split it. `test_remi_duel` leaves two bodies unfreed at its end.
- "Proof Checks" on GitHub is red: some tests are too slow for GitHub's machine (`test_starters`, `test_from_remi`, `test_kits_alone`, `test_pnt_skin`), `test_kits_alone_fights` loses its folder there. They are green here.
- Too long: `pnt_frog_solve.gd`, `pnt_frog_moves.gd`, `cmb_duel.gd`. Small things: Odo's wave looks like a salute; `CmbHero.takes()` sets health and meter back; foes can't climb a step of two tiles; the counter's points are not joined to the levels.

## 7. What only the owner can do
Listen to the music · try the apps on real devices · merge · switch Remi on in Ghost Chat · yes or no to: paid tests of the AI, paid pictures, the hand-over test · the question to the Godot Foundation about its name.
