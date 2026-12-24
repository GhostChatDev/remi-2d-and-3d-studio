# Remi Studio: the complete build plan 🐸

State: 23 December 2026. For the owner and for those who build it. The plan of the whole studio is [PLAN.md](PLAN.md).

## In one line
Tell Remi your idea or give Remi a picture, watch the game change while it runs, play it at once, and share it by a link.

![A picture taken with the button in Keep: a pink Remi in a hall with arches, coins and the light](design/remi/take-a-picture.png)

*A game made on the page. The picture was taken with its own button "Take a picture" in Keep.*

## What a person does
1. **Open.** Remi greets. A real game runs within ten seconds on a computer; no sign-in needed.
2. **Change.** With big simple tools, or by writing to Remi in the box at the bottom.
3. **Bring.** A photo or a drawing becomes the hero; words become a world or a tune.
4. **Play.** On the page, full screen, with keys, controller or thumbs.
5. **Share.** A link for friends, or a file to keep.
6. **Go further.** The same game opens in Ghost Code as a full Godot project.

## How it is built
| Part | Job | Where it lives |
|---|---|---|
| The page | Remi, the tools, the box. The design of Ghost Chat and PipReader in Remi's green | studio repo, `web/remi/`; later its own address, like PipReader |
| The game window | The real Godot game, in our own small web Godot | in the page |
| `remi.json` | The whole game in one small text. Every way of changing a game writes only this, and code checks each value | the person's browser, or their file |
| The bridge | Page and Ghost Chat talk by checked messages. The page never sees sign-in or keys | Ghost Chat, `/remi`, the same way as `/reader` |
| The brain | Chooses who does a wish: rules, a small AI, Media or Ghost Code | Ghost Chat's server |

**Three kinds of wishes**
| The person says | Who does it | Price |
|---|---|---|
| "Make it night", "jump higher" | Rules in the page, at once | free |
| "Make it feel lonely, like after rain" | A small AI that may only fill in `remi.json` | very small; measured before launch |
| "This photo is my hero" | Media draws, our `hero.py` makes all moves | about 7 to 11 cents by today's price tables, no real order made yet |
| "A painted world of glass hills" | Media paints seven layers, our `place.py` builds it | about 35 to 39 cents by the same tables |
| "Add a boss who throws bells" | Ghost Code writes it, tests it, brings the new game back | as Ghost Code costs today, with its Stop and Continue card |

**Rules that never bend:** the price stands there before anything is paid. A failed wish leaves the game as it was. Undo always works. No AI text is ever run as code in the page. Photos of people stay private and are never put into a repository by themselves.

## The stages
At most three tasks run at once. A stage is finished before the next begins.

### Stage 1: Remi Studio works, without AI (now)
1. The page with Remi: name, hero, world, room, feel, sound, play, keep, share as a file.
2. Our own small web Godot, put under it.
3. The way from Ghost Code, Chat and Media to a game, tried and written down. **Done:** [REMI-STUDIO-STAGE-2.md](REMI-STUDIO-STAGE-2.md).

**Finished when:** a reviewer makes three different games on a desk and a phone size without help; the mark is 9 or near it; the owner has a private link and says yes.

### Stage 2: The road into Ghost Chat
Each line is a small change of its own, at most 400 lines, tests first. The exact work, file by file: [REMI-STUDIO-STAGE-2.md](REMI-STUDIO-STAGE-2.md).
1. The studio light enough for Ghost Code to copy (it would be 118 MB, the limit is 60).
2. Ghost Code knows a game of our studio and follows its rules, not a second set.
3. A person's own photo may be the model for the hero (today it is refused), and the AI sees its own picture before the next is paid for.
4. Our picture orders are not mixed with the colours of an earlier picture.
5. A play link when Ghost Code has built a game: one while it works, one that stays after publishing.
6. The page `/remi` in Ghost Chat with the bridge.

**Finished when:** one sentence in Ghost Chat ends in a game to play by a link, tried from start to end.

### Stage 3: Remi with AI
1. Small wishes: any words become checked changes of `remi.json`. A list of 200 wishes is its exam.
2. Hero from a photo or drawing, with "This one? Change something? New one?" before the next step.
3. World and tune from words.
4. Big wishes: handed to Ghost Code with the game; the new game comes back into the page.
5. Money, as changes of their own: price shown, holds and refunds as in Ghost Chat, limits a day, free share for new people if the owner wants it.
6. Safety: the same checks of words and pictures as in Ghost Media.

**Finished when:** ten people's wishes of each kind work, no wish can cost more than was shown, and a wish that fails costs nothing or says why.

### Stage 4: More kinds of games
Each kind comes when its toolbox part is finished (PLAN.md, waves 1 to 3): painted action, pixel castle, run-and-gun, 2D fighter, 3D fighter, 3D adventure. In the page the person then first picks the kind of game.

**Finished when:** each kind has its own start game with a mark of 9 or near it.

### Stage 5: Sharing
1. Play links that stay, with a picture of the game.
2. "Make your own from this" on a shared game, if its maker allows it.
3. Report button, and rules for what may be shared.
4. Download of a finished game for Windows, Mac and Linux.

### Stage 6: Our own Godot studio for 2D and 3D
The owner, 23 December: "Remi studio will be the self hosted godot 2d and 3d studio." One address, nothing to install, whole games in 2D and 3D. The plan with its steps: [REMI-STUDIO-GODOT.md](REMI-STUDIO-GODOT.md).
1. Three doors into one game folder: Remi's simple tools, the four builders of Ghost Code, and Godot's whole editor in a tab of its own.
2. A workshop of ours makes the downloads for each system.
3. Earlier than the rest: the animation tool, and three small proofs after stage 2.

**Finished when:** a person makes a small 2D game and a small 3D game there from nothing, and downloads both for their computer.

### Stage 7: The Remi Studio apps (the final step)
Begins only when stages 1 to 6 are finished. One studio, three shells round the same page, made the way PipReader's apps are made (its Android project, and its one Apple project for iPhone, iPad and Mac).
1. **Android:** an APK to install by hand, and the bundle that Google Play wants.
2. **Mac:** an app in a DMG, signed and checked by Apple, so that it opens without a warning.
3. **iPhone and iPad:** first by TestFlight for testers, then the App Store.
4. **In all three:** making and playing work without internet, games are kept on the device, photos come from the camera or the library, sharing uses the phone's own sheet, controllers work. Only the AI wishes need internet and sign-in.
5. **Stores:** pictures, words, age rating, privacy answers. What may be sold inside an iPhone or Android app, and how, is checked against the stores' rules of that day before AI wishes are paid for there.

| App | Where it is built | What only the owner can give |
|---|---|---|
| Android | here | the signing key; a Google Play account for the store |
| Mac | on a Mac with Xcode | an Apple Developer account |
| iPhone, iPad | on a Mac with Xcode | the same Apple Developer account |

**Finished when:** each app is installed on a real device, a game is made, closed, found again, played without internet and shared; and the owner says yes.

## What can go wrong, and what we do
| Danger | Answer |
|---|---|
| Too big for phones: Godot alone is 39.5 MB, 11.8 packed | Our own small Godot; packed files; Remi works while it loads |
| AI makes ugly things | Remi shows it before it goes in; rules of the studio check what code can check |
| People copy known heroes | Orders ask for original ones; the check of Ghost Media; the report button |
| Costs run away | Free things by rules first; shown price; limits; one judge for "stop" |
| Everything at once, nothing finished | The stages above, three tasks at most |

## What the owner decides, when its time comes
1. Stage 1: play it and say what does not feel right.
2. Stage 2: read and merge the small changes; tap once to make the start game a template on GitHub.
3. Stage 3: the free share for new people, and whether all agents or only the game agents may use the Godot tools.
4. Stage 5: what may be shared, and the address (for example remi.ghostchat.tech).
5. Stage 6: two more addresses, what is free, and a question to the Godot Foundation about its name.
6. Stage 7: the Android signing key, the store accounts, and a Mac to build on.

## Not known yet
No real picture order was made and paid. No real phone was used. The small AI's price for a wish is not measured. Whether the name "Remi Studio" is free was not checked.
