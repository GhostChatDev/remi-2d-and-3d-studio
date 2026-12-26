# Start here: Remi Studio, saved on 25 December 2026, 05:40 UTC 🐸

All work was stopped in the middle at the owner's word (usage limit) and saved. This page is all a new session needs. Jobs older than today: `BEFORE-25-DEC.md`.

## Begin like this
Paste as the first message (both repositories, `remi-2d-and-3d-studio` and `ghost-chat`):
> Fetch the branch `claude/sweet-tu-0a1524-5ff590` of remi-2d-and-3d-studio and read `handoff/NEXT.md` first. Go on with job 1.

**The owner:** not a developer. Short, plain words, no long dashes. Loves films and pictures.
**What the owner said:** at most 3 jobs at once, finish one before the next. Pretend AI only, nothing that costs money without a yes. Save to GitHub often. No merge, no pull request before a yes. Ghost Chat: at most 400 lines of code for each pull request, title begins with "MONEY:" if it can change what people pay.

## Two branches since 25 December, 08:00 UTC (the owner's yes)
- **Pull request 12 is merged** (25 December, squash `af2da08` on main) and live. Its branch `claude/sweet-tu-0a1524-5ff590` is finished: never join it anywhere.
- **The frog game**, branch `claude/frog-game`: main is joined into it since that evening. `web/remi` and `starters` are main's, all 724 files of `showcase/drowned-map` are there. The packed studio is just under 40 MB here: before anything big comes in, something has to go.
- **Pull request 13 is merged and live** (25 December, `add117a`): the box Build does free what the line does free. Main is joined here. The notes of these finished jobs (`reviews/remi-ai-edits-*`, `reviews/run-and-shoot-*`, three scripts) were taken out; they lie in commit `7ae2793`. The order and the first judge of the first ten minutes went the same way: commit `e044281`.
- **After the first join of main, count:** `git ls-tree -r HEAD -- showcase/drowned-map | wc -l` was 721 and must not fall.
- **The owner's order now:** the frog game first (`BEFORE-25-DEC.md`, 2 A then 2 B). The jobs below come after it.

### Where the frog stands (25 December, 10:00 UTC)
- **Done:** the shorter pencil. All tests of Remi and of the playable game are green with it, but `test_remi_hands`, which runs longer than its limit: split it by `part=`. First staff move: after a won crowd he turns the pencil in his fingers and lays it across his shoulders (`staff` in `poses.txt`, `_twirls` in `pnt_frog_acts.gd`, sound `twirl`; nobody has listened to it).
- **Fighting, 25 December evening:** two rows of strokes that take turns (`PntFrogBlow.ROWS`): spin, eraser over the top, somersault and crash; the pencil wheels on in his fingers after the great blow and after each repel; his arms go round his body (`_elbow_out`, test in `test_remi_moves`). In the air he has two rows too (`AIR_ROWS`), and he strolls when a stick is pushed half way.
- **Combos with two ways and the stroke:** `CmbList.MOTIONS` (dash, scoop, spring, whip), lines like "dash hit" in `data/hero.json`; `test_cmb_motions`, `test_remi_moves` (`_motions`). Whirl and tongue have buttons from the start now (STORY.md gives them later: to decide). Thumbs have the motions, but no button for whirl and tongue.
- **Controllers:** `map_pads.gd` (names of PlayStation, Xbox, Switch; a guess for unknown ones; the lamp of a DualShock 4), `map_page_moves.gd` (all his moves), `test_map_pads.gd` plays the real game with events of a controller. Never tried with a real one.
- **Playable build** (25 December): `make.sh web` with `tools/web/web_3d.zip` as the release template (the 2D one leaves Remi out: his figure needs 3D), start page `tools/play/index.html`; the pack is cut in two (`split -b 17500000`) and its parts are called `.wasm`, the page host takes no `.bin`. Sizes stand in the page. Seen running with a pretended DualShock 4; never with a real one, speed on a phone unknown.
- **26 December: both stories are whole and Nerin can lead.** First pages of `showcase/drowned-map/BUILD-LOG.md`. Open: the owner plays it; their phone speed; boss music; hidden places for the tools; clothes and pencils seen on Remi; more side quests; `test_remi_hands`.
- **The whole plan to the shops, for every builder:** `showcase/drowned-map/PRODUCTION.md`.
- **Builder 2** may work beside us on branch `builder2/arena`: only new files `arena_*`, wishes in `handoff/ARENA.md`. The button on the title is ours to add.
- **Open:** sounds for the new turns and combos; right after a dart into a wall the pencil goes through him for three pictures.
- **Done, was a draft:** `unfinished/remi-flick.patch`, one quick turn after the great swing. Looks good on film, breaks 5 of 524 checks of `test_remi_moves` (his near hand goes 34 px in a picture at step 5, and both hands are home too late).
- **Done too:** block and repel in the real game: E or U, left trigger, GUARD for thumbs, in the page of buttons; the kits' own rules for small foes; a lesson with a sign in the third room (`beats.json`, broken_lamp, `repel`); `tests/test_map_guard.gd`. The old nibbler's bite still goes through: roll.
- **Built, 25 December late:** 1.8, the nets: eel hands, the riddle quest, Nerin as a mate who fights along (`showcase/drowned-map/BUILD-LOG.md`). Next: shops, items, tools, the night market.
- **Built, 25 December night:** 1.7, the toll house: lancers in the crowd, the toll keeper as a duel in the story, a boom, the job "The toll" (`showcase/drowned-map/BUILD-LOG.md` says how a duel gets into a room).
- **Next:** 1.8 nets and eels, 1.9 the mill wall, then Rusthull (`PRODUCTION.md`).

## The jobs, in this order
| | Job | State | Next step |
|---|---|---|---|
| 1 | **AI edits a game and sees it** | Faults of three judges mended and tested | Waits for the owner's yes to the pull request |
| 2 | **Settings and room pieces** | Settings done and tested. Pieces half done | See below |
| 3 | **One tap "Send to Ghost Code"** | Saving in one commit: done. Remi's side: done. Server route: half. Card: not begun | See below |
| 4 | **Our agent inside Remi** | ON HOLD. Pip's chat builds one link for both, branch `max/pip-file-bridge` in ghost-chat | Wait until it is there, read its `docs/APP-LINK.md`, add only Remi's small piece. Contract: `web/remi/ASK.md`. Never build a second link |
| 5 | **"Edit in Remi"** | Not begun, comes after 3 and 4 | Only games that began in Remi. Must never overwrite what Ghost Code did in between |
| 6 | **The invitation**, last of all | Not begun | One page on Ghost Chat for its three products (Ghost Chat with Ghost Code, Remi Studio, PipReader): film, a game to play, ideas that open with one tap, a real tutorial. Every step tried in the finished apps. The owner sees it first |

### Job 1, this branch
- Finished state: `75d253a9`, 221 page tests green, browser parts green (`reviews/remi-ai-edits-mended-*.json`).
- **Later on 25 December:** all 11 faults of the second judge proven red without the mend and green with it. A third, fresh judge (6 of 10 for a person, 5 for solid; the paid round about 9) found 13 more, mostly plain words heard wrong: all 13 mended (`tests/plain.test.js`, browser part `menu`). On a phone the tools stand in one place only, as the owner asked. Film and pictures are sent to the owner. What is left: the owner's yes to the pull request.
- `dd1c1323` and the commit after it, "UNFINISHED" (now finished): mending what the second judge found (`reviews/remi-ai-edits-judge-2.json`, 11 faults). Page tests 228 of 228 green. The browser parts were NOT finished on it (`ask-*`, `ask-more-*`, `ask-rest-*`): run them first, and go through the 11 faults one by one.
- Then the film (somebody types a wish, the game changes, they play it) and pictures for the owner. Then ask for the pull request.
- Order word for word: `scripts/remi-build-box-mend.js`, go on at "finish and film".

### Job 2, saved in `unfinished/remi-more.bundle.xz`
```
xz -dc handoff/unfinished/remi-more.bundle.xz > ../remi-more.bundle && git fetch ../remi-more.bundle remi-more:remi-more
```
Begins at `c31b383f`. Last commit is "UNFINISHED": 245 page tests pass, 2 fail ("every beginning is a whole game of its own", "a game without a setting is the text it always was"). Not looked into; it was cut in the middle of `tools/remi.gd`, `choices.json`, `project.gd`. The settings alone were green at `376afb79`.
What was chosen: `reviews/remi-more-choice.json`. Order: `scripts/remi-more-to-build-with.js`, go on in "pieces". Joining into this branch gives conflicts in README, `builder.js`, `wish.js`, `words.js` and tests, seen on 25 December: do it when job 1 is finished.

### Job 3, Remi's side in `unfinished/remi-send.bundle.xz`, Ghost Chat's side on its branch `claude/sweet-tu-0a1524-5ff590`
```
xz -dc handoff/unfinished/remi-send.bundle.xz > ../remi-send.bundle && git fetch ../remi-send.bundle remi-send:remi-send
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
