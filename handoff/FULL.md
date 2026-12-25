# Remi Studio, the full hand-over, saved on 25 December 2026, 05:40 UTC 🐸

All work was stopped in the middle at the owner's word (usage limit) and saved. This page is all a new session needs. Jobs older than today: `BEFORE-25-DEC.md`.

## Begin like this
Paste as the first message (both repositories, `remi-2d-and-3d-studio` and `ghost-chat`):
> Fetch the branch `claude/sweet-tu-0a1524-5ff590` of remi-2d-and-3d-studio and read `handoff/NEXT.md` first. Go on with job 1.

**The owner:** not a developer. Short, plain words, no long dashes. Loves films and pictures.
**What the owner said:** at most 3 jobs at once, finish one before the next. Pretend AI only, nothing that costs money without a yes. Save to GitHub often. No merge, no pull request before a yes. Ghost Chat: at most 400 lines of code for each pull request, title begins with "MONEY:" if it can change what people pay.

## The jobs, in this order
| | Job | State | Next step |
|---|---|---|---|
| 1 | **AI edits a game and sees it** | First faults mended and tested (Undo no longer pays twice). Second judge: 7.4. His faults were being mended | See below |
| 2 | **Settings and room pieces** | Settings done and tested. Pieces half done | See below |
| 3 | **One tap "Send to Ghost Code"** | Saving in one commit: done. Remi's side: done. Server route: half. Card: not begun | See below |
| 4 | **Our agent inside Remi** | ON HOLD. Pip's chat builds one link for both, branch `max/pip-file-bridge` in ghost-chat | Wait until it is there, read its `docs/APP-LINK.md`, add only Remi's small piece. Contract: `web/remi/ASK.md`. Never build a second link |
| 5 | **"Edit in Remi"** | Not begun, comes after 3 and 4 | Only games that began in Remi. Must never overwrite what Ghost Code did in between |
| 6 | **The invitation**, last of all | Not begun | One page on Ghost Chat for its three products (Ghost Chat with Ghost Code, Remi Studio, PipReader): film, a game to play, ideas that open with one tap, a real tutorial. Every step tried in the finished apps. The owner sees it first |

### Job 1, this branch
- Finished state: `75d253a9`, 221 page tests green, browser parts green (`reviews/remi-ai-edits-mended-*.json`).
- `dd1c1323` and the commit after it, "UNFINISHED": mending what the second judge found (`reviews/remi-ai-edits-judge-2.json`, 11 faults). Page tests 228 of 228 green. The browser parts were NOT finished on it (`ask-*`, `ask-more-*`, `ask-rest-*`): run them first, and go through the 11 faults one by one.
- Then the film (somebody types a wish, the game changes, they play it) and pictures for the owner. Then ask for the pull request.
- Order word for word: `scripts/remi-build-box-mend.js`, go on at "finish and film".

### Job 2, saved in `unfinished/remi-more.bundle`
```
git fetch handoff/unfinished/remi-more.bundle remi-more:remi-more
```
Begins at `c31b383f`. Last commit is "UNFINISHED": 245 page tests pass, 2 fail ("every beginning is a whole game of its own", "a game without a setting is the text it always was"). Not looked into; it was cut in the middle of `tools/remi.gd`, `choices.json`, `project.gd`. The settings alone were green at `376afb79`.
What was chosen: `reviews/remi-more-choice.json`. Order: `scripts/remi-more-to-build-with.js`, go on in "pieces". Joining into this branch gives conflicts in README, `builder.js`, `wish.js`, `words.js` and tests, seen on 25 December: do it when job 1 is finished.

### Job 3, Remi's side in `unfinished/remi-send.bundle`, Ghost Chat's side on its branch `claude/sweet-tu-0a1524-5ff590`
```
git fetch handoff/unfinished/remi-send.bundle remi-send:remi-send
```
Begins at `75d253a9`. 237 page tests and its browser parts green. Contract: `web/remi/SEND.md` in it. Conflicts with this branch expected in `builder.js`, README, `browser.cjs`.
Ghost Chat's branch, on main `a456e7055`: four safety fixes for Remi's order (their pull request was once agreed; the whole suite was run before the last join only and had 9 red tests, not looked into whether main has them too), then `b1de1685f` and `abbe66ffc` (the save, tested with real git on this computer), then `9f8de6253` (the game joined on the server). The route itself is not written. Order: `scripts/remi-send-to-ghost-code.js`, go on in "server route". Decisions and numbers: `studies/send-to-ghost-code.md`.
Look at with care:
- Nothing was tried with the real GitHub. One real try with the owner's yes is needed at the end.
- `tools/apps/games/test-key.pem` in the studio looks like a test key and would land in everybody's repository. GitHub may raise an alarm. Find out what needs it, and make it at test time instead.
- A second repository can only be prevented by the server; Remi's memory is this browser only.

### Job 4, what Pip's chat wrote on 25 December, 05:35 UTC
The shared link is on hold too. Pushed, unfinished: ghost-chat `max/pip-file-bridge` (`13e886c2`). Read `docs/APP-LINK.md`, but do not build on it yet: 13 faults found, their mending cut off, some about Stop and what is charged; last commit untested; prices not approved by the owner. That chat writes when there is a commit to build on.
What does not fit `ASK.md` yet: the hard price limit covers only the PDF, Excel and Slides agents (a Remi price would be only an estimate); a failed try costs half once steps ran (we want nothing); the picture check (type, 1280 by 1280, written anew) has to sit in Remi's own part.

### Known, not new
The studio is 45.1 MB packed and 40 are allowed: add no big files. `test_eyes.gd` has a limit in real time and can be red on a busy machine.

---
# Part 2: details of each job
From the reports of the builders and judges. Paths like `/home/user/wt/...` are of the old machine.

## Job 1: the 11 faults of the second judge (mark 7.4)
Some may be mended in the UNFINISHED commit. Check each one.

1. **Plain German sentences about loudness do the opposite, for free, and the card says 'Done, and it cost nothing'. 'Die Musik ist zu laut' makes it louder, and 'zu leise' makes it quieter.**
   - where: web/remi/page/words.js, the German and French words: laut and fort become 'louder', leise becomes 'quieter', so 'too louder' is read as a wish for more. named.js does not see it, because the right dial moved.
   - proof: Browser, 1440x900, inside the stand-in. Line: 'die musik ist zu laut' gives Music 6 to 8, he says '"the music is too louder": Louder.' Box: Music 8 to 10, 'It costs nothing'. In node: 'zu laut', 'es ist zu laut' and 'trop fort' raise music and sounds, 'die musik ist zu leise' gives Music 6 to 4. The Dutch 'de muziek is te hard' is right. It was the same before this work.
   - mend: Turn laut, leise and fort into loud and quiet when 'too' stands before them. Add a guard: after 'too X' the dial must go the other way. Test zu, te, trop and too with every pair of words (loud, quiet, dark, bright, hard, fast, slow, high).
   - weight: must

2. **More short wishes are done the wrong way round for free. 'foes -1' brings two foes, 'coins -3' brings six coins, 'sounds off music on' switches the music off and leaves the sounds on. In the endless run 'not many coins' gives the most coins and 'not that many spikes' the most spikes.**
   - where: web/remi/page/wish.js and exact.js (minus before a number for things, on and off side by side without a comma, 'not many'), with named.js left(), which only asks whether the thing changed and not in which direction
   - proof: Browser: 'foes -1' in Build: Foes 1 to 3, 'Done, and it cost nothing'. 'sounds off music on' in the line: 'No tune. Only steps and blows.' In node by sort(), way free: 'coins -3' Coins 10 to 16, 'music on sound off' No tune, and on the road 'not many coins' Coins 50 to 100, 'not that many spikes' Spikes 50 to 100.
   - mend: Let named.js check the direction too: minus, less, off and 'not many' must go down, else the wish is not understood. Cut 'X off Y on' into two wishes.
   - weight: should

3. **A name still swallows the rest of the wish when no word like 'make' follows. The game is called 'Emma and pink frog', nothing is pink, and the card says 'Done'.**
   - where: web/remi/page/wish.js, where the name ends, and helper.js nameless()
   - proof: Browser: 'call it Emma and pink frog' in Build gives the name 'Emma and pink frog' as the only change (judge-two/s/K-4.png). 'call it Luna and faster' in the line gives the title 'Luna and faster'. In node: 'call it Emma with more coins', 'call it emma, pink' and 'the name is Froggy and he is blue' are taken whole as the name.
   - mend: If what stands behind 'and', 'with' or a comma is a whole wish by itself (sort() says free) and is written in small letters, end the name there. 'Red Frog and Blue Bird' in capitals stays a name.
   - weight: should

4. **In run and shoot 'no foes at all' says 'All foes are gone', but the flyers and the stove stay. The builders say this is mended, and it is so only for a few wordings.**
   - where: web/remi/page/wish.js, the rule for no foes in a game with a gun
   - proof: Browser, 1440x900 dark: 'no foes at all' gives only Foes 3 to 0. 'no enemies only boss' right after it still removed Flyers 2 to 0 and Stoves 1 to 0. In node the same for 'foes 0', '0 foes', 'no more foes' and 'no monsters at all please'. 'no foes' and 'remove all foes' are right.
   - mend: Use one rule for every way to say none, and say 'All foes are gone' only when kettles, flyers and stoves are all 0.
   - weight: should

5. **Whoever taps Ask after Remi has done half of a wish loses that free half when the round is stopped or changes nothing. He then says 'Your game is as it was', which is not true, and Redo can't bring it back.**
   - where: web/remi/page/app.js askFor(): the half goes back before the ask, and nothing puts it in again at a stop, an error or an answer without a change
   - proof: Browser at 390x844: 'jump higher and more coins, and a wooden bridge' gives jump 70 and 16 coins. Ask, then Stop: jump 50, 10 coins, 'Stopped. Your game is as it was.', Redo is off. On the desk the same with a paid answer that changed nothing: 16 coins became 10, 'nothing is different. It cost 58 credits.'
   - mend: Put the half in again when the round ends without a card, or put it behind Redo and say so in one sentence. Test it for stop, credits, no and an empty answer.
   - weight: should

6. **He has just said, for 58 credits, that something is too big for here. The big green button right below still offers the same thing at the same price, and a tap pays again.**
   - where: web/remi/page/helper.js tooBig() and swap(): the big part goes back into the box, and sort() calls it a normal ask. builder.js box() shows the price and 'Change it here'.
   - proof: Browser, phone: 'put a birthday cake at the end' ends in the note 'A cake needs a new picture, so I wrote it down. It cost 58 credits.' The box holds 'a birthday cake', the price line and 'Change it here' stand there. One tap: 1 more ask, 58 more credits. The same picture for 'make the shots blue' (judge-two/s/C-7.png).
   - mend: Remember for this visit what came back as too big. While exactly that stands in the box, the main button is 'Build with ...' and nothing here is paid without a second, clear choice.
   - weight: should

7. **On a phone the paid button takes the whole width of the bubble, and the free ways are outside of the picture.**
   - where: web/remi/page/app.js askFor() and wish(): acts.unshift puts the paid button first and makes it the main one. app.css, the row of buttons in the bubble.
   - proof: 390x844, 'call it Emma and make it pink'. The bubble ends at 376. Ask Ghost Gamer lies at 125 to 363, 'The hero' at 371 to 457, 'The world' at 465 to 558, Undo at 655 to 717 (judge-two/s/H-free.png). The same at 360x740.
   - mend: Put free answers first where he asks something back, or let the buttons go onto a second line with the paid one last and quieter. Short words on a phone: 'Ask, about 60 credits'.
   - weight: should

8. **In the endless run the game runs by itself while nobody plays. After some seconds 'metres, the farthest so far!' wipes his answer and the new Ask button. It also counts as the best run.**
   - where: web/remi/page/app.js:236 (mode lost says it without looking whether somebody plays)
   - proof: Browser: 'no spikes no holes no foes', then 'the holes are too big'. Answer and Ask button were there for about 8 seconds, then '103 metres. That is the farthest so far!' with 0 buttons, and the page was not in play (judge-two/s/G-metres.png). In Build it also replaced 'Nothing was changed this time.' The line is older than this work, but the paid button now depends on the bubble.
   - mend: Say it only when a person was playing, and let such a run not count.
   - weight: should

9. **When it is already night, 'knight at night' or 'witch at night' does nothing. He says 'It is Night already.' and does not mention the knight, and the line shows no Ask button.**
   - where: web/remi/page/helper.js one(): nothing changed and all words are known, so it counts as an answer. named.js left() stops when nothing has changed.
   - proof: Browser, phone, game at night: 'knight at night' gives 'It is Night already.' with only 'Open World', and the hero stays Remi. In node 'witch at night' and 'night witch' are answers without a change too, while 'night, blue frog' works.
   - mend: Look for what was named also when nothing changed. A hero or colour that is not in the game is missing, so do it or ask.
   - weight: should

10. **'Not so many holes' and 'not so many foes' take all of them away in the endless run, and he says 'Fewer now'. 'Too many holes' goes one step, which is right.**
   - where: web/remi/page/wish.js, the road dials with 'not so many'
   - proof: Browser, phone, endless run: 'not so many holes' gives Holes 25 to 0, 'Fewer now: holes.' In node Holes 50 to 0 and Foes 50 to 0.
   - mend: Treat it like 'too many': one step down.
   - weight: nice

11. **Some words are still rough. 'Here it is, for 116 credits for 2 tries' has 'for' twice. A card that only changes the name says 'Your game has it already.' What did not fit is told in the words for the model.**
   - where: web/remi/page/builder.js card(), and the problems from hands.js that go onto the card unchanged
   - proof: judge-two/s/I-1.png and K-4.png. For 'five foes at the light' the card's list 'Not all of it did fit' got: '2 cells for "f" (foe) are inside a block. Things stand in the row above it.'
   - mend: 'Here it is. 2 tries, 116 credits.' For a name: 'That is its name now.' For the person: '2 foes had no free place.'
   - weight: nice

## Job 2: what was chosen
### Settings (built)
| Name | For | Range |
|---|---|---|
| Hearts | all three | 1 to 10, whole numbers |
| Jumps in the air | all three | 0, 1 or 2 (three buttons, not a slider) |
| Dash | Find the light, Run and shoot | 0 or 1 (on, off) |
| Hold and kick off walls | Find the light, Run and shoot | 0 or 1 (on, off) |
| Safe after a hit | all three | 0 to 100 |
| Speed of the foes | Find the light, Run and shoot (in Endless run the foes stand still) | 0 to 100 |
| Health of the foes | Find the light, Run and shoot | 0 to 100 |
| Strength of their blow | all three | 0 to 100 |
| How far they see | Find the light, Run and shoot | 0 to 100 |
| What wins | Find the light, Run and shoot | "light", "coins", "foes" |
| Clock | Find the light, Run and shoot | 0 (off) or 10 to 600 seconds |
| Words on signs | Find the light, Run and shoot | up to 8 signs, up to 40 letters each, only letters the game's own type has |

### Pieces (half built)
| Sign | Name | For | At most |
|---|---|---|---|
| H | Heart | Find the light, Run and shoot | 9 |
| S | Sign | Find the light, Run and shoot | 8 |
| F | Flag | Find the light, Run and shoot | 5 |
| s | Spring | Find the light, Run and shoot | 12 |
| K | Key | Find the light, Run and shoot | 1 (a second one moves it, like P and G) |
| D | Door | Find the light, Run and shoot | 4 |
| y | Flyer | Run and shoot has it; new in Find the light | 8 there |
| r | Stove | Run and shoot has it; new in Find the light | 6 there |
| t | Kettle | new in Find the light (in Run and shoot f is the kettle already, so t is not offered there) | 8 |
| \| | Ladder | Find the light, Run and shoot | no limit but the room |
| % | Weak block | Find the light, Run and shoot | no limit but the room |
| L | Lift | Find the light, Run and shoot | 6 |

### For later
- Platform that always moves: the kit has it (sign =), but the way is replayed as presses from a standing start and knows nothing of where the platform is at that moment. First WayBot must be able to wait for a place, then the format of `way` changes. The lift does the job until then.
- Crumbling block (falls after he stands on it): WayBot starts each leg only after he has stood still for some steps, and by then the block is gone. The weak block that breaks under a blow stands in.
- Lives as a counter: the game has hearts and begins again, no tries that run out. Hearts and flag cover the wish.
- Two or more keys, colours of doors, switches: the tour grows with every combination. One key opens all doors.
- Score and points: there is no place in the game that would use them. Coins count, and 'all coins' wins.
- Clock and what wins in Endless run: it has no end and no light. Foe speed, health and sight neither, its foes stand still.
- Pieces in Endless run: it has no drawn room, its road is laid by itself. A dial 'springs' or 'hearts' on the road would be the later way.
- Shield foe and hopping foe: the kit can do both, but no painted picture fits, and new pictures do not fit in the 40 MB.
- The big one in Find the light: made for a gun and its own door and arena.
- Size, colour and look of single foes, or settings for one foe instead of all: needs a place per foe in remi.json, better in one go with several rooms.
- Several rooms with doors (PLAN.md 4b, up to five): the most wished thing after this list, but it changes the format, the shelf, the way finder and the panel at once. Its own job.
- A climbing picture for the four heroes: painting and baking, then the ladder looks right.
- Water, ice, wind, conveyor, magnets, more weapons, parry button: less used by beginners, and each needs new moving rules in way.js.

## Job 2: the settings, as built
Session one (settings and rules, remi.json version 4) is finished and committed on remi-more in /home/user/wt/r2. Nothing was pushed.

What a person can set now:
- Hero: hearts 1 to 10, no, one or two jumps in the air, dash on or off, climbing walls on or off, and how long he is safe after a hit.
- Foes: speed, health, how hard they hit, how far they see.
- Goal: the light, all coins first, or all foes first, plus a clock of 10 to 600 seconds.
- Not every kind has all of it. The endless run has no dash, walls, foe speed, foe sight, goal or clock.

Where it works:
- Panels: Feel shows the usual four first and the rest behind "More". What wins and the clock are in Room.
- Running game: every setting changes the game live. The clock waits for the first press.
- Way finder: it respects double jump, no dash, no walls and all coins. 81 ways are walked in the real game.
- Free words: English, Dutch, German, Spanish and French, also with typing mistakes. "Slower foes" never slows the hero, and the other way round.
- The receipt, the helper's brief and its strict reading, the eyes and test player, the packed page, and the Godot project. A project with settings has a test of its own for them.

Old games: a game without settings keeps its text and version number. As a Godot project it came out the same, file by file, as the one the old remi.gd makes (6 games compared; pictures and sounds by content).

Bugs found and mended on the way:
- "Make the big one slower", "the guards should be slower" and "die Gegner sind zu schnell" slowed the hero.
- The way told a hero without a dash to press dash.
- An open Room panel raised an error when the kind of game changed.
- The clock ran down while somebody only looked at the studio.
- "TIME IS UP" lay over the hero.

Exam wishes that were too big and are small now, each with a check for the real change: slower foes, more lives, double jump. Three new big ones were added, so there are 83.

**Tests:** Last runs, on the final code after a full rebuild:
- Page tests: 235 pass, 0 fail.
- godot.js, all parts: GREEN, 333 checks. This includes settings, 81 ways in trips, and the project part with one game of each kind with its settings changed (every one in the room game, most of them in the other two).
- Browser parts, all GREEN: desk 78, phone 69, kinds 43, roofs-desk 27, eyes 34, ask 105. friend-desk (17) was run as an extra.
- proof/run-tests.sh test_from_remi: ALL PASS, 39 checks.

One failure along the way: test_eyes "a try without a way ends all the same" has a limit in real time. It failed in two runs while the machine was busy and passed in both full runs when it was quiet. I take it for machine load; I did not compare it with the old commit.

**Weak or not checked:**
- The helper's brief for run and shoot has about 6,950 letters and its test allows 7,000: version 5 has almost no room there. With a wish and a failed try it is about 7,660, far under MOST=24000
- Ways are proved only when the answer is yes. A 'no way' can be wrong in hard rooms with all coins
- All foes first: the way past them is proved, the fight is not. Remi says that it is not sure
- A clock shorter than the way is only told, not refused, and the seconds are an estimate
- The clock restarts whole at every new try, also at the big one in run and shoot
- Once a player has pressed a button and goes back to the studio view, the clock runs on there
- The line '10 COINS LEFT' is small and hard to read in the little studio picture on a phone
- Dutch 'zijn' and other small words can stay untranslated in the sentence Remi repeats; the change itself is right in all tested sentences
- 'Los enemigos son muy rapidos' is read as a wish for faster foes, though it may be a complaint
- Some files were already over 400 lines and grew a little: app.js 523, wish.js 404, hands.js 435, bridge.gd 667
- No person has played it; difficulty with changed foes was only tried by bots
- No real phone and no browser other than Chromium
- No real model saw the new brief, only the pretend helper
- The browser parts moves, odd, project, shelf, thumbs, named, tabs, inside, keyboard, friend-phone and roofs-phone were not run this time
- device.cjs was not run
- The zip for friends with settings was only looked at (no dash button in its page), not played with settings on; friend-desk plays one without them
- The words of the other languages were not read by native speakers

## Job 3: the save in one commit, as built
Part A is built and committed locally in Ghost Chat. The function saveWhole puts a whole game into a repository that was just made, as one commit, in one push, without any AI. Nothing calls it yet, so no page or answer changes.

How it works:
- It builds one git pack in code and sends it once to github.com with the person's own connection.
- The branch moves only if it still stands at GitHub's first commit.
- After sending, GitHub's own list of the branch is read back and compared both ways with the list made before (path, git name, may it be run, size). Only a full match is called done. Anything missing, extra or different is named.
- If the line is cut, it looks where the branch stands and never sends again by itself. A second call looks first. If everything is already there, it sends nothing and still runs the check.

Measured on 25 Dec with the real fixed parts of Remi's game (850 files, 23.2 MB):
- This way: 9 requests, 1 of them a write, 18.7 MB sent, about 1.4 s against the pretend GitHub on this computer.
- The other way (texts inside a git tree, the rest one by one), counted but not built: 67 writes (64 files, 1 tree, 1 commit, 1 branch move) and about 30 MB. Each extra sound or 3D model is one more write. My understanding is that GitHub allows about 80 writes a minute; I did not look that up. The pack is the better choice.

Choices to know about:
- GitHub's first README.md stays, unless the game brings its own in any spelling.
- A repository that holds anything more than that README is refused and never written over.
- Both kinds of git repository work, with short names (SHA-1) and with long ones (SHA-256).
- The live code has no setting that changes the address. The tests swap fetch inside their own process.

**Tests:** tests/whole-save.test.ts: 17 pass, 0 fail when REMI_PROJECT points at the built page's project folder. Without it, 16 pass and the real-game case is skipped. That is how it runs in CI, where a made-up game of 860 files stands in.

It uses real git (git receive-pack on a bare repository). After each finished save that is compared with a clone, git fsck --strict is clean and the clone is the same byte by byte, executable bits too. All the cases you listed are covered.

Tests first: the file was red before the code existed. Then I took out or changed 34 single pieces of the code, one at a time:
- 30 turned the test red at once.
- 2 stayed green because the test had a gap. I added the cases, and both are red now.
- 1 stayed green because the piece was not needed. I removed it.
- 1 still stays green: without the "no author" line, the call fails anyway and gives the same answer, with nothing sent.

npx tsc --noEmit: clean.

Wider run: test:affected would have started all 1,927 test files, because client.ts is reached by more than 40% of them. I ran 289 test files instead: those that name the main lib/github files or scan folders. Result: 3,145 tests, 2,449 pass, 5 fail, 691 skipped. I did not go through the reasons for the skips; many of these tests need a test database (PG_TEST_URL), which is not set here.

The same 5 fail on the commit before mine (dc01a4ef0), run side by side:
- tests/ghostdoc.test.ts: 1, a Python error in building a sample document.
- tests/media-tools.test.ts: 1, a failed database call.
- tests/mid-round-save.test.ts: 1, a failed database call.
- tests/stop-is-stop.test.ts: 2. The one I looked at is a failed database call.

Not checked: the other test files that reach client.ts, the whole suite, and the skipped tests.

**For the next builder:** import { saveWhole, WHOLE_LIMITS, type WholeFile, type WholeSaved, type NotSaved } from "@/lib/github/whole-save" (server-only)

saveWhole(gh: Github, repo: string, branch: string, message: string, files: WholeFile[]): Promise<WholeSaved>
- gh: from githubForAccount(accountId) or githubWithToken(token, login). It must have gh.git, which a GitHub client has and a GitLab one does not.
- repo and branch: makeRepo's repo.fullName and repo.defaultBranch.
- WholeFile = { path: string; bytes: Uint8Array; executable?: boolean }. path is exact: "game/play.gd", no leading "/" or "./", no spaces at the ends. executable must come from the list's mode (100755), because Remi's zips carry no modes.
- WHOLE_LIMITS = { maxFiles: 5_000, maxFileBytes: 90_000_000, maxTotalBytes: 200_000_000 }

WholeSaved =
 | { done: true; commit: string; files: number; bytes: number; sent: boolean }
   files and bytes include GitHub's README if it stayed. sent false: it was all there already and nothing was sent.
 | { done: false; why: NotSaved; message: string; missing?: string[]; extra?: string[]; different?: string[] }

why:
- "bad_files": name, size or count; nothing was asked of GitHub
- "not_there": no such repository or branch
- "not_new": it holds more than README.md, or an earlier save of another version of the game
- "moved": somebody else changed the branch; theirs stays
- "not_allowed", "limited", "no_answer": nothing was saved. "limited" can also come after a push that GitHub turned away as too fast.
- "refused": GitHub's own words
- "unclear": sent, not known if it arrived; call again with the same files
- "left_out": it is on the branch but not whole; only here the three name lists are set
message is one or two plain English sentences, ready to show. The token is taken out of everything GitHub says.

Throws only GithubError with status 401 (connection expired) before anything is sent, as makeRepo does.

For the route (B):
- The second tap must call saveWhole again with the SAME repository and the same files; it finds a save that landed late. If the game changed after a finished save, the answer is "not_new", so keep the finished repository with the game and just open it.
- After "left_out" a second call gives "left_out" again. It never repairs or overwrites by itself.
- Time: the push may take up to 180 s, and looks wait up to 15 s each time. Give the route maxDuration of about 300 s.
- Memory: roughly three times the size of the files at the peak (estimated). 270 MB for the whole test process with the real game.

New on the Github type in lib/github/client.ts: git?(repo: string, send?: Uint8Array): Promise<{ status: number; lines: string[]; said: string; whole: boolean }>. Fixed host https://github.com, no redirect followed, only whole-save.ts uses it.

Test helper: tests/pretend-github.ts. const host = await pretendGithub(login?) must run before the app modules are used. It swaps fetch for https://github.com and https://api.github.com only.
- Requests answered: GET /user, POST /user/repos, GET /repos/:r, /git/ref/heads, /git/commits, /git/trees, and the two git addresses.
- Helpers: host.make(repo, format?, files?), host.commit, host.head, host.dir, host.seen, host.pushes(), host.play (what goes wrong), host.fresh(), host.close(); also exported: cloneOf, git, hook.

**Weak or not checked:**
- The real GitHub was never asked. The sign-in form for git (user x-access-token with the token), the answer format and how fast a brand new repository can take a push are from knowledge of git and GitHub, not tried. One real try with a throwaway repository is needed before the switch goes on.
- The real-game test used the fixed parts (850 files), not the last files Remi's page writes for a person's own game (860 in all). It also runs only where REMI_PROJECT is set, so not in CI.
- Remi's tools.zip holds tools/apps/games/test-key.pem with a private key in it (it looks like a test key; I did not look into it). It would land in every person's repository and may set off GitHub's or our own secret check. Remi's build should leave it out.
- Folders that differ only in capital letters (Art/x and art/y) are let through, as no file is lost. On a Mac or Windows they become one folder.
- The top limit of 200 MB was not sent for real. The biggest tried are the real game (23 MB) and one 9 MB model. A very big game needs about 600 MB of memory on the server (estimated).
- If the person's name can't be read from GitHub, the save stops and says so, where the normal commit goes on. That is on purpose, so no private address can get in.
- The messages are in English only.

## Job 3: Remi's side, as built
Part D (Remi side) is finished and committed on the local branch remi-send in /home/user/wt/r3: 5 commits, nothing pushed, no pull request.

What a person gets, only when Ghost Chat's hello says send:true:
- In "Build", the first button is "Send to Ghost Code", with one line about the repository, the free cost and the price shown before anything is built. The order way is folded below as "I have a repository for it already".
- When Remi can change things itself, "Change it here" stays first and the new button sits in "Something bigger, with Ghost Code". It also shows on the note for wishes that are too big.
- After a small change, "Keep, and give the rest to Ghost Code" sends only the big rest.
- "Keep" has the same button as a quiet one, and no wish is needed there.
- Once the game is sent, it remembers its repository on the shelf of this browser, not in remi.json and not in a copy. The button becomes "Open in Ghost Code". The line names the repository and says later changes are not in it yet. "Send as a new repository" is the small choice.
- Without send:true, people see the old Build and Keep.

The finished project was compared file by file with the zip that "Keep" gives, in the browser, for all three kinds: 857, 865 and 888 files, no difference.

Size of the person's own files (made.files):
- 858,987 bytes with nothing painted.
- About 2.4 to 2.5 MB with all moves, sounds and tune their own.
- 3,051,773 bytes in the worst case I could make, so it stayed below 3.5 MB.
- It fits a 4.5 MB request only if sent as raw bytes or one zip (2,736,917 at worst). Base64 in JSON would make the worst case 4,069,031 bytes.
- More than 4,000,000 bytes is refused as too_big before sending. Remi then says "Keep" has the whole project as a file.

What I decided beyond the given contract, all written in SEND.md:
- `of`: one stable id until the game has a repository, so retries never make a second one.
- `before:true`: that repository was already finished at an earlier tap.
- `remi:kept`: Remi has written the address down, so Ghost Chat may leave its page.
- error `gone`: only for remi:open.
- `wish` is the box text word for word. Taking small lines out silently could lose them.
- Files that begin with #! get mode 100755, because the zips keep no modes.

**Tests:** Node, web/remi/tests/*.test.js: 237 passed, 0 failed (221 before, 16 new in send.test.js).

Mutation check: 13 pieces taken out one at a time (messages, clocks, limits, list, shelf), and send.test.js went red each time. The browser part and the builder.js/app.js wiring were not mutated.

Browser parts, all green, at most 3 processes at once (number of checks passed): send-desk 46, send-phone 40, ask-desk 58, ask-phone 47, ask-more-desk 35, ask-more-phone 35, inside 7, keyboard 36, shelf 36, tabs 14, project 15, desk 68, phone 59, small 73. I looked at the pictures of "send" on desk and phone. That made me turn the button in Keep quiet, so there is only one loud button there.

Not run: browser parts moves, odd, friend, picture, named, thumbs, eyes. Also not run: the Godot test suite on its own (no .gd file was changed), and Ghost Chat's npm test and tsc (nothing there was touched).

**For the next builder:** The full contract is /home/user/wt/r3/web/remi/SEND.md.

MESSAGES (window messages, origins checked as today)
- Ghost Chat to Remi: {type:'ghostchat:remi', agents:[...], change?, send:true}. send must be exactly true, with at least one known agent. Send it again when it changes.
- Remi to Ghost Chat, after a tap: {type:'remi:send', id, of, agent, name, wish, build, kind, files}
  - id: new per tap, up to 64 letters.
  - of: the same for all taps until this game has its repository, also after a reload, up to 64 letters.
  - agent: gamer|slash|architect|duo. name: 1 to 40 letters. wish: 0 to 4000 letters, word for word.
  - build: 20 hex. kind: side-action|endless-run|run-shoot.
  - files: object path -> Uint8Array, 1 to 100 files, together at most 4,000,000 bytes.
- Ghost Chat to Remi: {type:'ghostchat:remi-send', id, step:'waits'|'makes'|'saves'|'checks'}, then once {.., id, ok:true, repo:'owner/name', before?:true} or {.., id, ok:false, error}.
- error: sign_in | github | stopped | renewed | too_big | bad_request | gone (only for remi:open) | failed. Any other word counts as failed.
- Remi to Ghost Chat, after ok:true: {type:'remi:kept', id}. Leave the page only after it, or after 2 seconds at most.
- Remi to Ghost Chat: {type:'remi:open', id, agent, repo, wish}. Answered like remi:send, without steps. Nothing is made or written.
- Remi to Ghost Chat: {type:'remi:stop', id}, when there was no first answer. Take the card away if there was no yes yet.

CLOCK
- First answer (a step or an error) within 20 s. None from 'waits' on. 5 min after each other step. A later ok:true is still written down.

SERVER MUST
- Keep under (account, of) which repository it made. A second remi:send with the same of continues that one. If it is already finished, answer ok:true, repo, before:true.
- NOT demand a fresh tap for remi:send: packing takes 1 to 95 s, and the yes is the tap on the card. remi:open comes at once and may be checked for a tap.
- Send files on as raw bytes or one zip, never base64 in JSON.
- Check that the repo of remi:open is one this account may write to.

REMI_ORIGIN/project/list.json (230,857 bytes, about 87 KB gzipped)
{build, parts:{name:{size, sha256}}, own:[...], needs:['art/hero.png'], kinds:{kind:{parts:[...], files:[[path, size, gitBlobSha1, '100644'|'100755'], ...]}}}
Zips are at project/<part>.zip. Order of work:
1. Fetch the list from REMI_ORIGIN. Another build: renewed.
2. Check the person's paths. They must be below own (AGENTS.md, README.md, export_presets.cfg, project.godot, remi.json, art/, game/, tests/), and needs must be there. No '..' and no absolute path.
3. Fetch parts and check size and sha256.
4. Part 1 is game. If the kind has game-<kind>, lay it over the first; an empty file gone/<path> removes <path>. Put the other parts beside. Leave out studio/.
5. The result must equal kinds[kind].files exactly.
6. Lay the person's files over it. A path that is not in the list gets mode 100644.
A reference in JavaScript is asServer() in /home/user/wt/r3/web/remi/tests/browser.cjs.

REMI CODE
- Remi.ghost: sends(), send({of,agent,name,wish,build,kind,files,onStep,onRepo}), open({agent,repo,wish}) -> {ok, repo, before, error}; the extra own error 'late' means the clock ran out.
- Remi.share.bundle(now, onStep) -> {files, build, kind}; throws an error with renewed:true.
- shelf.home(id[, home|null]), kept in localStorage under 'remi.homes'.
- Remi.send: begin, on, go(anew), look, row, draw, sum.
- tools/build.js exports listed(parts, kinds, salt).

**Weak or not checked:**
- Only tested against a pretend Ghost Chat page. The real page, server and GitHub side were not checked together with this.
- That a retry never makes a second repository depends on the server keeping (account, of). Remi alone can not guarantee it, and its words promise it.
- The repository address lives only in this browser's store. With storage cleared, or on another device, Remi offers "Send to Ghost Code" again and that makes a second repository.
- The project contains tools/apps/games/test-key.pem, a test key that is already in the Keep zip today. A public repository may get a secret-scanning alert for it. Not checked against real GitHub.
- Painting many own moves took 89 to 95 s on this shared machine. The line counts them down, but it is a long wait before Ghost Chat's card appears.
- The worst size (3.05 MB) is measured from wild poses and the largest tune, not proven as an upper bound. The 4,000,000 byte limit catches anything larger.
- list.json was read back and compared by JavaScript in the test. The TypeScript server has to repeat the laying together of the parts itself, and gone/ and studio/ are the easy places to slip.
- While "Send to Ghost Code" is on offer, Keep also still shows the older "Let Ghost Code build on", which opens Build. Two similar choices there; I left it because the order way was to stay.
- The timing of remi:kept (Ghost Chat leaving after 2 s at most) is only a rule in SEND.md until the other side builds it.

## Job 3: decisions and numbers
Measured 25 Dec: a whole game from remi.json = 860 files, 26 MB (kit 13.6, tools 9.4, art 1.1, game 1.5), packed 19 MB. studio.gd takes 50 s on a busy machine; the page makes the same project in about 8 s (godot/project.gd, page/share.js join).
Idea: only art/, game/, tests/, a few top files and remi.json are the person's; kit/ and tools/ are the same for all.
1. The page hands Ghost Chat only the person's part (small). Ghost Chat's server takes the common part from Remi's own home (fixed address, checked by its sum).
2. New repository through lib/github/make-repo.ts (exists), then ONE commit. 860 files one by one through the API is slow and hits limits: write one git pack and push it once with the person's own token, or trees with text inside plus few blobs. Measure both.
3. The person's tap in Ghost Chat's own page: name, private or not, "Make it". Then /code opens with this repository picked and only the big wish in the box.
4. Back: "Edit in Remi" where a repository has remi.json; Save writes only changed files as one commit on a branch.

THE OWNER, 25 Dec: "Ghost Chat's normal commit takes at most 25 files, and only PNG, JPG, WebP and MP4 as media (PR_LIMITS and ASSET_TYPES in lib/github/pull-request.ts). A whole game needs its own save in one commit, with sounds, fonts and 3D models, and a check that nothing was left out. Making the repo is there already: lib/github/make-repo.ts." At most 400 lines for each pull request, never merge, title "MONEY:" if it can change what people pay. PR_LIMITS and the normal commit stay as they are.
PARTS
 A (ghost-chat) lib/github/whole-save.ts: many files of any known type as ONE commit on a repository that was just made; list with sizes and git names before, GitHub's own tree read back after: same count, same names, same sums, or it says what is missing and nothing is called done. No PR_LIMITS touched.
 B (ghost-chat) the route: sign-in, this site only, rate limit; takes the person's part, fetches the common part from Remi's own fixed address, checks sums; makes the repository (make-repo.ts), saves (A). A half-made one: says so, goes on with the same repository on a second tap, never makes a second.
 C (ghost-chat, MONEY: the task that follows is another one than today) the card in Ghost Chat's own page (name, private or public, Make it), then /code with that repository picked and only the big wish in the box.
 D (studio) build lays the common part with a list of sums beside the page; "Send to Ghost Code" hands over the person's part.
 E last: Edit in Remi, only for remi.json games, compares each file with what it was when opened, never overwrites, a branch and both versions side by side if both changed.
The messages of B/C use Pip's link if it is there by then.

DECIDED 25 Dec 04:35, after measuring
- The page makes the project already in the browser: page/share.js project(): fixed parts project/*.zip (18.9 MB: game, kit-*, tools; game-<kind>.zip laid over game with Remi.zip.lay; studio/ is left out) + made.files (only what differs, written by godot/project.gd). Vercel takes about 4.5 MB in a request, so only made.files travels; the server fetches the fixed parts from REMI_ORIGIN and joins exactly as Remi.zip.join does.
- tools/build.js writes project/list.json: build id (a sum over all), per kind the full list path, size, git blob sha, mode, and per part its size and sha256. Remi sends the build id with the game; another id = "Remi has been renewed, load it anew", nothing made.
- ONE commit through one git pack over smart HTTP (git-receive-pack) with the person's own token, parent = GitHub's first README commit, the branch moves only if it still stands there. git itself refuses a pack with a missing object. After that the tree is read back (recursive, not truncated) and compared path by path, sha by sha, mode by mode with the list made before. Only then "done". PR_LIMITS and ASSET_TYPES untouched.
- The answer names the repository; Remi keeps it with the game, so a second tap opens that one with only the wish and never makes or overwrites a second.
- Messages: remi:send / ghostchat:remi-send, contract web/remi/SEND.md. Offered in ghostchat:remi as send:true only with the switch on (default off).

---
# Part 3: older jobs, the hand-over from before 25 December
Where it says something else than part 1, part 1 is right.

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
These three were stopped on 24 December and have not run since. Their orders, word for word, lie in `handoff/scripts/` (they name folders of the old machine: change those first). The small scripts that filmed Remi and made the sheets of pictures lie in `handoff/parts/remi-film-tools.tar.xz (taken out for room, get it with: git show 78950e3:handoff/parts/remi-film-tools.tar.xz > film.tar.xz)` (`hands/film.sh`, `hands/sheet2.sh`, `hands/m.sh`, `ten/film.sh`).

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
