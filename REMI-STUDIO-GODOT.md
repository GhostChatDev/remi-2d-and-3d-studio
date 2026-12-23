# Remi Studio as our own Godot studio for 2D and 3D 🐸

The plan for stage 6 of [REMI-STUDIO.md](REMI-STUDIO.md). State: 23 December 2026, **planned, nothing of it built**. For the owner and for those who build it.

## In one line
Open one address, without installing anything, and make a whole 2D or 3D Godot game there: scenes, models, moves, code, sound, play, and a download for every system. All of it runs from our own address; no part depends on somebody else's website.

## The decision: three doors into one game
| Door | For whom | What it is |
|---|---|---|
| **1. Remi's simple tools** | everybody, also on a phone | Today's page, grown: place things, paint, animate, light, all with big plain tools |
| **2. Ask the builders** | everybody | Ghost Gamer, Ghost Slash, Ghost Architect and Ghost Duo work on the same game |
| **3. The whole Godot editor** | people who know Godot, on a computer | Godot's own editor in a tab of its own, served by us, with the same game open |

Behind all three stands **one game folder**: a normal Godot project. Whatever one door changes, the others see. Nobody is locked in: the folder can be taken away and opened in Godot at home.

A fourth part has no door: **the workshop**, a computer of ours that switches on for a job a browser can not do (a download for Windows, for example) and off again.

**Not chosen:** Godot on a big computer of ours, sent to each person as a film. Everything would work, but each person would need a machine with a graphics card for as long as they sit there, and each click would travel there and back.

## What we tried today, so that this is not a guess
| Question | Answer |
|---|---|
| Does Godot's own editor run from our server? | **Yes.** The official browser build of 4.7.2 started in Chromium in under 15 seconds and opened a Remi game with its 2D, 3D, script and animation parts, within about 40 seconds. On a computer without a graphics card |
| How heavy is it? | 54 MB to fetch, 96 MB unpacked. All of Remi's page today: 18.5 MB. So it only loads for the person who opens door 3 |
| Does it need anything special? | Yes: the website must send two safety headers ("cross-origin isolation"). Without them it says so and does not start. With them, it can not stand in a frame inside Ghost Chat, which needs its own pop-ups for sign-in. **So door 3 is a tab of its own** |
| Can a game that runs in the page save a scene, without the editor? | **Yes.** A finished Linux game made a 3D scene, a move and a script while running, saved them as a normal Godot scene and read them back. Door 1 rests on this. Still to be tried in the browser itself |
| How long does a download take to make? | First opening of the game 6 seconds, then Linux 6 and Web 4 seconds, on 4 cores |
| What trips it? | A game packed without entries for its folders: the editor then loses every file inside them |

**What the editor can not do in a browser** (Godot's own documentation): make downloads, C#, add-ons in machine code, its debugger, baked light, and the two finer 3D pictures ("Forward+" and "Mobile"). It does not warn before a tab with unsaved work is closed. Godot calls it not ready for serious work. That is why it is door 3 and not the studio itself, and why our own saving is built first.

## How it is built
| Part | Job | From what we have |
|---|---|---|
| **The game folder** | One project with its history: every change is a step one can go back to | `remi.json` stays the fast way for simple games; `tools/remi.gd` already makes a whole project from it |
| **The keeper** | Saves the folder: at once in the browser, and in the person's Ghost Chat account when signed in | Ghost Chat's file storage and sign-in; the page never sees the sign-in |
| **The scene ear** | The running game listens to the page: show what is there, choose, move, turn, size, change a value, save | `web/remi/godot/bridge.gd`, today for the game's settings, then for every part of a scene |
| **The small web Godot** | Runs the game in the page | `tools/engine` makes it, `tools/web` holds it, Remi Studio runs on the 2D one: 2D 6.8 MB, 3D 8.2 MB to download. Review still to come |
| **The big web Godot** | Door 3 | the official browser build. `tools/setup.mjs` shall fetch and check it like the rest; today it does not yet |
| **The workshop** | Downloads for each system, baked light, the tests, big imports | `tools/setup.mjs` and `tools/studio.gd` in the same kind of cloud computer that Ghost Code uses |
| **The builders' hands** | The four agents change the same folder | `tools/godot`, 15 tools, tested |

**Three addresses, for safety.** A game is a program, and a stranger's game must never reach your saved games.
1. The studio, `remi.ghostchat.tech`.
2. The big editor: its own address, because of the two headers.
3. Shared games: an address of their own, where nothing of yours lies.

**On a server of one's own.** The whole studio stays a folder of plain files plus one command (`node tools/setup.mjs`). It runs on Vercel or on any other server.

## The steps
At most three tasks at once. A step is finished before the next one begins. Each step gives something to use.

### Step 1: Three proofs, before anything big
1. The scene ear in the browser: show, choose, move, save, open again. In 2D and in 3D.
2. The big editor on an address of ours, with one of our games: opened, changed, saved back into the game folder.
3. The workshop: a Windows, a Linux and a web download out of the cloud computer, with the real time and the real price.

**Finished when:** each has a yes or a no with numbers. A no changes this plan before more is built.

### Step 2: The game folder and the keeper
1. A game is a folder with history: back, forward, "how it was yesterday", a copy.
2. It survives a closed tab, a full browser and a lost connection. Two open tabs do not overwrite each other in silence.
3. In and out: a zip, and a GitHub repository.

**Finished when:** a hundred tries of closing and losing the net at bad moments lose nothing.

### Step 3: The 2D workbench (door 1)
1. The list of what is in the scene; choose, move, turn, size; the values of a thing in plain words.
2. Ground painted from tiles; layers with depth; lights, sparks and weather from our kits.
3. **Moves:** the animation tool. It begins earlier, as its own task: change the hero's frames, their order and their time, and see it in the running game.
4. Several rooms with doors between them. Menus and words on the screen.
5. A box for code, for those who want it, with errors in plain words.

**Finished when:** somebody makes a game with three rooms, a foe of their own and a menu, on a desk and on a phone, without help.

### Step 4: The 3D workbench (door 1)
1. A camera one can walk with; place, turn and size with finger or mouse; things snap to the ground.
2. Models of one's own (GLB files) and from our shelf; colours and materials; sun, lamps, sky, fog.
3. 3D people with our looks and their moves; moves of one's own from key poses.
4. A light picture for phones. The page says when a scene gets too heavy.

**Finished when:** a small 3D adventure is made and played in the page, and runs well on a real phone of the middle class.

### Step 5: The whole editor (door 3)
1. "Open in Godot" on a computer: the same game, in a tab of its own.
2. Saved back into the game folder by itself, and a warning before unsaved work is lost.
3. On a phone, Remi says kindly that this door needs a computer.

**Finished when:** a person who knows Godot changes a scene there, and door 1 shows it.

### Step 6: The workshop
1. A download for Windows, Mac, Linux and Android, and a web page, by one button. The price stands there before.
2. Baked light, the tests of the game, and "ready?" in one list of what is missing.
3. Limits: how long a job may take, how many at once, how many a day.

**Finished when:** each download was started once on a real machine of its kind. Mac and iPhone also need the owner's Apple account.

### Step 7: The builders in the same game (door 2)
1. An order carries the game folder. The builder's work comes back as one step, seen in the running game: **keep** or **take back**.
2. If the person changed the same thing meanwhile, both versions stand side by side.
3. The builder plays the game before it hands it over, and shows the film.

**Finished when:** "add a boss who throws bells" ends in the person's open game, and one tap takes it back.

## Its place among the stages
After stage 5 (sharing), before the apps, which stay the final step. Two things come earlier, because they help at once: the **animation tool** (next task) and the **three proofs** of step 1, when stage 2 is finished.

## What can go wrong
| Danger | Answer |
|---|---|
| Work is lost: a browser may empty its storage | Step 2 comes before every tool; the account keeps a copy; a clear line says "saved here" or "saved in your account" |
| Too heavy for phones | Small Godot in the page, big one only on demand; a measured limit for each scene |
| A stranger's game does harm | The three addresses; no keys and no sign-in ever in a game or in the workshop |
| The workshop eats money | Shown price, limits, off after each job; money changes alone and only with the owner's yes |
| Two tools change one thing | One folder, one history, one rule for both |
| We build a second Godot and never finish | Door 1 only gets what people without knowledge need. The rest is door 3 |
| A new version of Godot breaks games | One pinned version for page, editor and workshop; all change together, with the tests |

## Name and licence
Godot's program is free to use, change and serve (MIT licence); its notices go along, as they do today. **The name is another matter:** the Godot Foundation's rules do not allow its name as the name of a commercial engine or fork without its leave. Our studio is called Remi Studio and says "Made with Godot Engine". Before step 5 goes live, the owner asks the Foundation whether serving its editor under its own name and logo is fine. This is not legal advice.

## What only the owner decides
1. The two further addresses (big editor, shared games).
2. How much each person may keep for free, and what a workshop job may cost.
3. The question to the Godot Foundation.
4. The Apple account and the Android key, when downloads for them are wanted.

## Not known yet
Safari, Firefox, real phones and tablets for doors 1 and 3. Memory for large 3D scenes. The price of a workshop job. How large people's games become. Whether Vercel's files and limits suit the big editor. Each is answered in step 1 or in the step that needs it.

## Read for this
Godot's documentation: [the editor in a browser](https://docs.godotengine.org/en/stable/tutorials/editor/using_the_web_editor.html), [making it from the source](https://docs.godotengine.org/en/4.7/engine_details/development/compiling/compiling_for_web.html), [games on the web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html). The Foundation's [rules for its name](https://godot.foundation/policies-and-procedures/trademark-policy). These pages were read through a search, not opened: read them in full before step 1.
