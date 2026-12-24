# Chat and media: how pictures, sound and models get into a Godot game

Read-only study. App: /home/user/wt/gcmain, commit 709d238 (paths below start in `lib/`). Studio: /home/user/wt/place, all, skills.
Nothing was edited. No paid picture, sound or voice was made. "Ran" = I ran it. "Read" = I only read the code.

## The short answer
The two sides nearly fit. The studio prints orders in the exact words of the app's `make_image` tool. A drawing made
INSIDE Ghost Code can become a hero with all moves today for two pictures (about 7 to 11 cents, from the app's price tables).
A person's OWN photo or drawing cannot: the picture tool refuses it as a reference. Four things in the app and a few
lines in the studio make it one smooth way. The finished Godot web game runs with the app's own preview server,
but no code path ever gives the person that link.

## 1. The way of a picture today
| Step | Who | State |
|---|---|---|
| Person attaches a photo in Ghost Code | app | file at /tmp/ghost-attachments/picture-1.jpg (code/attached-pictures.ts:21), at most 1600 px, JPEG, clear ground turned white (chat/image-resize.ts:6, :44) |
| `hero.py order --have photo` | agent in sandbox | writes raw/ref.png and prints ONE order (hero.py:82-92). Ran: works |
| `make_image` with reference raw/ref.png | app | REFUSED: only pictures made in this task or on the branch count (code/media-tools.ts:227-243, :396) |
| Commit ref.png first, then ask | app | the commit limit is 2 MB a file (code/binary-kinds.ts:5). Ran with a made-up grainy 1600x1200 photo: ref.png is 2.28 MB, over it. The .jpg (0.28 MB) would pass, but a private photo then stands in the repository |
| Picture comes back | app | saved to the branch and synced to the sandbox; the person sees a 720 px card (media-tools.ts:254) |
| Agent looks at it | app | not sent to the model (agent.ts:3652 only passes `images`; make_image gives `look`, media-tools.ts:467). `view_image` stops at 1,000,000 bytes (code/view-image.ts:12) |
| `hero.py cut` -> check -> bake -> film | agent in sandbox | Ran cut on a 900x1200 test sheet: 12 pieces, hero 608 px high, 5 s, pack 0.25 MB |

## 2. Do the words fit? hero.py and place.py against make_image
| Studio asks | App has | Fits |
|---|---|---|
| path ending .png | path must end .png (media-tools.ts) | yes |
| aspect 1:1, 3:4 (hero), 16:9 (place) | seven aspects, these among them (media-tools.ts:87) | yes |
| reference = raw/ref.png or raw/sky.png | reference = a path made in this task or on the branch | yes for made ones, no for a person's own |
| "2K", "1500 px or more" (chapter 43); "the largest size there is" (plc_order.py:129) | no size argument; policy agents always get 1K (media-tools.ts:436) | NO |
| flat #ff00ff ground, light upper left | same ground in the app's own sprite rule (media-tools.ts:146, :179) | yes |
| light of the PLACE (one side, one hour) | style lock adds "Light: from the upper left on everything" to later pictures | NO, see 4 |
| up to 2,835 characters (ran, long words) | cut at 3,000 without a word (media-tools.ts:376) | just; the ground colour stands at the end and would be lost first |
| 2 pictures for a hero, 7 for a place | 12 a game task, 6 an app task (media-tools.ts:84-85) | yes; a second hero plus redos goes past 12 |

Size in practice (ran): a hero cut from a 900 px wide sheet stands 608 px high. The studio's own floor is 360 px
(pic_check.py:13). So 1K is enough for a hero at normal game size and 2K is only for close-ups. For a place it matters more:
`plc_read.py:155` blows up anything under 670 px and says so. A 1K 16:9 picture is said to be about 768 px high (not checked with
the real model), so it passes the test and is quietly scaled to 1080. My test accepted a 1376x768 sky as "good".

JPEG answers (ran): `hero.py cut raw/pieces.jpg` works. But when the model answers in JPEG the app saves `.jpg` (media-tools.ts:454)
and the studio's next command still says `.png`; then: "there is no picture". The agent can recover, a new person cannot.
hero.py:112 also looks only for ref.png, so the "same person?" check against picture 1 is skipped without a word.

## 3. A picture must be looked at before the next is paid for
- The studio says it (hero.py:93, place.py:91): "look at it, then make picture 2". Its Python checks find what code can find
  (pieces that touch, missing pieces, wrong ground, wrong width).
- Code cannot see "that is a different man" or "ugly". Today neither the model nor the person is asked. The model is blind to
  its own picture. The person gets a card but no question.
- Smooth: make_image returns the small copy it already makes as `images` too, and the hero skill says: after picture 1
  use `ask_choice` ("This one? / Change something / New one").

## 4. The style lock works against studio orders
Ran with the app's real code/style-lock.ts:
- ref.png does NOT set the style (its text says "no logo", a word of UI_WORDS, :15). `pieces.png` DOES (:16-20).
- So the lock is written from a sheet of body parts on pink, and every later picture of that game task gets
  "Palette: #29666B, #3A455B ... (use only these ...)", "Light: from the upper left on everything" and
  "Reference picture: art/hero/raw/pieces.png (give it as the reference ...)" (added in media-tools.ts:403).
- A place order then says two lights and two references, and a painted sky may only use the hero's eight colours.
- What a real picture model does with that: not checked. The two texts plainly disagree.
Mend: no lock is written and no rules are added when the path has a `/raw/` folder with an `order.json` (or `studio: true`):
these orders carry their own look, palette and light.

## 5. Where files land, and what gets lost
- Python 3.12, ffmpeg and Godot 4.7.2 stand in the sandbox (code/sandbox-tools.ts:47); the games image adds Web and Linux
  templates (:57-60). Pillow and numpy are NOT in the shared tools (:25; numpy only for Blender, :72). hero.py:18 fails at
  import with a Python error, not with a `next:` line. `pip install pillow numpy` is allowed there (read, not tried).
- Files made in the sandbox reach the repository only when NAMED in `commit_made_files`; the save at the end of a round leaves
  all pictures and sounds out (code/sandbox.ts:1024-1031). An unnamed hero pack is gone.
- Limits: 2 MB a file, 8 MB and 25 files a commit (github/pull-request.ts:13). Hero pack 0.25 MB: one commit.
  A place: 14 to 20 files, 7.7 to 11.4 MB in the sample places: two commits. The skill only says "commit pack and sheet".
- hero.py already keeps its `raw/` pictures out of the game with a `.gdignore` (pic_pack.py:109-112). Good.

## 6. Two rule books that disagree
- App: "One pose per picture" (media-tools.ts:179) and the sprite kit: one `make_image` per pose (code/game-kit/sprite-kit.ts). 8 poses =
  8 paid pictures.
- Studio chapter 43: 2 pictures, 25 moves, moved by code. Cheaper and the same man in each frame.
- /home/user/wt/all/PROJECT-INSTRUCTIONS.md:27 says playtest gives no pictures. It does: up to 6 (code/playtest-eyes.ts).
  :28 says "every pose from that sheet", which is the old way.
- The app also contradicts itself: GAME_FEEL_RULES_GODOT ends with "No pictures" (code/game-kit/feel-rules.ts:25, :28).

## 7. Places (backgrounds)
Same way: `place.py order` -> sky -> look -> six others -> `check` -> `cut` -> look at look.jpg. Ran `check`: it names what is
missing, one at a time, with the next command. About 35 to 39 cents for seven (from price tables, not from a bill).
Needs: point 4 first of all, then size. For flat or pixel looks the studio can draw places by code for nothing; say so first.

## 8. Tunes, sounds, voices
| What | In the app | In the studio | Verdict |
|---|---|---|---|
| Effects | make_sound, 0.2 to 6 s, 16 a task (code/sound-tool.ts:33); Gamer and Slash only | sounds by code, recorded shouts | good |
| Music | none in Ghost Code; Lyria 4 is built but off (config/music-models.ts:9); the prompt of make_sound forbids music (sound-tool.ts:58) | tunes by code (game/tune.txt) | good enough and free. Do not switch Lyria on for this |
| Voices | read-aloud only, no file | recorded announcer, speech by code | enough for "Fight!"; a talking story has nothing |
| Studio 05-SOUND.md section 10 | asks for music and voice tools that are not there | | say "only if offered" |

## 9. 3D models
`make_3d` (code/make-3d.ts) is free, the model sees four views (:124), knows Godot solids (:42) and keeps its recipe. No skin, no bones,
no moves. People with bones are the studio's side. Nothing to mend for this study.

## 10. Is there a preview, and does a Godot web game run there?
| Place | Runs a Godot export? | Why |
|---|---|---|
| Ghost Code `playtest` | YES, but only the agent sees it | exports a copy without threads and plays it in Chromium (playtest-eyes.ts:18-20, :77-91) |
| Ghost Code live link | YES technically (ran) | see below. It starts only after check_app passes (tools.ts:3005), and check_app does not look in build/web (screenshots-ci.ts:180, :227: dist, build, out, ., docs, public). It lives while the task runs |
| publish_site (GitHub Pages) | NO | the workflow knows npm builds or a ready index.html, else stops (code/pages.ts:45-54). A .wasm may not be committed (binary-kinds.ts:33) |
| Chat page preview | NO, and rightly so | one HTML text, `default-src 'none'`, `connect-src 'none'` (ui/locked-page.ts:5). Good for small canvas games |
| Download card | half | up to 25 MB, any type (give-file.ts:14); a zipped small game fits, but opened from the disk it stays black |

Ran: I took the app's real preview server text, started it on this machine and gave it two real studio exports.
- All five file kinds came with 200 and the right type: .wasm application/wasm, .js text/javascript, .pck octet-stream.
- Fight: 39.5 MB wasm + 9.1 MB pck. Arcade: 39.5 + 19.2 MB. Starter: 39.5 + 2.6 MB. No header for shared memory is needed (threads are off).
- The server does not pack files. With gzip the wasm is 11.8 MB and the starter as a whole about 14 MB instead of 42.
  So a phone waits three times longer than it must.
- Not checked: the same through the real Vercel sandbox link, on a real phone, or on GitHub Pages.

The person is told the opposite of what is true: GAMER_GODOT says "there is no playable web build of it yet"
(ai/team.ts:123), while Slash is told to export to Web and Linux (:125).

Smallest ways to a play link:
1. During the task: a tool result of `playtest` that already has the export in /tmp/ghost-eyes starts the static server on it and shows
   the same "live" card. The export and the server are both there; the join is missing. Add gzip for .wasm, .js and .pck.
2. To keep: a Godot step in the Pages workflow: project.godot found -> fetch Godot 4.7.2 and web templates by their pinned
   sums -> export -> that folder is the site. Public repositories only, as today. The exported files never enter git.

## 11. From Chat and Ghost Media to the game
- Chat makes pictures after a price button (chat/make-picture.ts), without a reference picture. They go to the Library.
- Ghost Media can take references, 2K and see-through grounds. There is no game mode and no button "use in Ghost Code"
  (components/studio/MediaViewer.tsx: Save, Share, Report only).
- The person saves the picture and attaches it by hand. It is shrunk to 1600 px JPEG and a clear ground becomes white.
- A hand-off exists for text (components/chat/BuildBriefButton.tsx). Pictures could ride the same way later.
- First mend the photo-as-reference break: without it a hand-off button leads to a refusal.

## 12. The smooth way, as it should be
1. Person attaches a drawing in Ghost Code: "make him the hero".
2. Agent: `hero.py order --who "..." --have /tmp/ghost-attachments/picture-1.jpg --out art/hero`.
3. `make_image` takes that reference from the sandbox. The words come from hero.py unchanged. No style lock on it.
4. The agent sees the picture. `hero.py cut` and its check run. One bad piece: `order --again <piece>`, one picture, not all.
5. Pack -> bake -> film. The person sees sheet and film and says yes.
6. `commit_made_files` with the list hero.py printed. The photo stays out of the repository.
7. Play link.
One picture paid (about 5.5 cents), not two, because the person brought the first.

## 13. Order of work (each part its own pull request, tests first)
| Part | Side | Lines | Rank |
|---|---|---|---|
| A. Reference from attached files and the sandbox; small copy to the model | app | ~30 | must |
| B. No style lock on studio orders | app | ~15 | must |
| C. Live play link from the playtest export, with gzip; true words in GAMER_GODOT and "No pictures" | app | ~90 | must |
| D. Godot step in the Pages workflow | app | ~60 | should |
| E. .jpg taken wherever .png is awaited; Pillow line as `next:`; list of files to commit; 2 MB ref | studio | ~50 | must/should |
| F. Pillow and numpy pinned in the sandbox image (image must be rebuilt by the owner) | app | ~6 | should |
| G. Refuse a prompt over the limit instead of cutting; ground colour first in the order | both | ~8 | should |
| H. Rules point to hero.py when the studio is in the repository; PROJECT-INSTRUCTIONS 27, 28 | both | ~20 | should |
| I. `size: "2K"` (money change, alone; a 2K Nano Banana 3 is priced at 5.8 cents before 20%, config/media-options.ts:250) | app | ~40 | nice for heroes, should for places |

Part D changes text in lib/code/pages.ts that is written into the PERSON's repository as a workflow; it adds nothing under this
repository's .github/. The owner should still read it with that in mind.

## 14. Not checked
A real picture from any model with these orders; the real pixel size and file size of a 1K answer; how the style lock text changes
a real picture; pip in the real sandbox; the preview through the real sandbox link; phones; GitHub Pages with a 40 MB wasm;
whether Privy, sign-in or billing touch any of this. No app test suite and no type check were run (nothing was changed).
Tests that would guard the parts: tests/media-tools.test.ts, style-lock.test.ts, live-preview.test.ts, pages.test.ts.
