# The plan of Remi 2D and 3D Studio 🐸

State: 23 December 2026. Agents that make a game do not need this page; it is for the owner and for those who build the studio.

## The goal
Anybody can say an idea or show a picture and get an original 2D or 3D game with the feel of the great ones: painted action, pixel castles, run-and-gun, 2D and 3D fighters. The studio is a toolbox: handbook, tools, skills and art that any AI coding agent uses, and a web page for people. It is not a set of games.

**How we know that it is good:** each part is built, then marked by a strict reviewer from 0 to 10 and mended, with 9 as the aim. The last point only the owner can give, by playing.

**How we work now:** at most three tasks at once, finished before the next begins. First Remi Studio (section 4, 5 and the web Godot of section 3), then the rest of sections 2 and 3, then 6.

**Words used below:** *done* = built, reviewed, tests green, in this folder. *In work* = being built or mended on a branch of its own. *Waits* = begun, saved, goes on after Remi Studio. *Next* = planned.

## 1. The base
| Part | What it gives | State |
|---|---|---|
| Handbook, chapters 00 to 44 | How to design and build; an agent reads only what CONTENTS.md sends it to | done |
| Kits | Movement, blows, feel, fights, monsters, online, sound, pictures, tests | done |
| Godot tools (`tools/godot`) | 15 tools for any agent, by MCP or by shell | done |
| Hero from a picture | One picture becomes a hero with all moves | done, not tried with a real AI picture |
| One start game (side action) | A new game that plays at once | done |
| The Held Moon | One golden room that shows the feel we aim at | done, waits for the owner's play |

## 2. Wave 1: art and tools
| Part | What it gives | State |
|---|---|---|
| Painted look and ink look | 3D fighters that look like a moving painting or a comic page | half done, waits |
| `place` | Painted worlds from a few pictures | half done, waits |
| `ground` | Pixel ground, slopes, lamps | half done, waits |
| `bang`, `mech` | Explosions and machines | half done, waits |
| `sound` | Real instruments, rooms, voices | half done, waits |
| Shelf, judge, ready | One shelf for all extras; finds ugly pictures; says what is missing | half done, waits |
| 18 skills | Short job guides for any coding agent | half done, waits |

## 3. Out of the source of Godot
Read: the owner's forks `godot`, `godot-mcp`, `godot-build-scripts`, and about 25 other open projects. Only code whose licence allows it is taken, with its notice.
| Part | What it gives | State |
|---|---|---|
| `light` | True colours in 3D, real glow in 2D, marks on the ground | half done, waits |
| `even` | Smooth on fast screens, feet on stairs, hair that swings | half done, waits |
| `answers` | Errors that say why, warnings about settings that do nothing, a test that plays by itself | next |
| `hand_out` | A game ready to give away for each system, with icon and web page | next |
| Own web Godot | A small engine for the browser, so that no agent needs the big download | in work |

## 4. Remi Studio on the web
A page where anybody makes a game: Remi the workshop frog greets, a real game runs, and simple tools change it while it runs.
- **Tools:** name, hero, world and colours, a room drawn by finger or mouse, feel, sound. Play on a computer or a phone.
- **"Tell Remi what to change":** simple wishes work at once. There is no AI in the first version; for the rest Remi gives a ready order for Ghost Code.
- **Keep it:** as a file, as a web page to share, or as a full Godot game that an agent can go on with.
- **Look:** the same family as Ghost Chat and PipReader, in Remi's green with a little orange, light and dark.
- **First version:** one kind of game, 2D action. State: in work.
- **Second version (next):** Remi with AI, inside Ghost Chat.
- **All stages, prices and rules:** [REMI-STUDIO.md](REMI-STUDIO.md).
- **Later:** more kinds of games as their start games are ready; then our own Godot studio for 2D and 3D in the browser ([REMI-STUDIO-GODOT.md](REMI-STUDIO-GODOT.md)).

## 4b. What comes next, in this order (the owner, 24 December: "build all of those in that order")
**Paused on 24 December.** State and next step of each: [handoff/NEXT.md](handoff/NEXT.md). New and first in line after the running jobs: the AI that edits a game and sees it, in three steps.

Three jobs at once at most; one is finished before the next begins. Running first: Remi's moves, the first ten minutes of the Drowned Map, the apps.
1. More kinds of games on the page: run and shoot, one against hundreds, sky shooter, lamp puzzle, guard the light.
2. The painted art: the seven crafts of `kit/art` as templates to pick from.
3. More to build with: up to five rooms, more foes, lifts, the double jump.
4. The person's own picture as the hero. Free first: a drawing cut out and moved by our own tools. Drawn by AI only after the owner's yes, it costs money.
5. A person's games on all their devices. Needs the sign-in of Ghost Chat and a place to keep them.
6. A wall of games: show and play what others made. Needs reporting, taking down and an age rule from its first day.
7. Remi understands any sentence. Uses AI, costs a little for each wish: the price is measured and the owner asked before anything is paid.

## 5. With Ghost Code, Chat and Media
Aim: say an idea or give a picture in Ghost Chat, get a game to play by a link. Agents are looking for each place where that breaks today; then come small changes on both sides, at most 400 lines each, money changes alone. State: studied and planned ([REMI-STUDIO-STAGE-2.md](REMI-STUDIO-STAGE-2.md)), no change made yet.

## 6. Wave 2 and 3: what great games still need
All next, in this order.
1. `mood`: light, air and one colour table for each place.
2. `paint`: painted worlds alive in Godot. `moves`: weapons and big moves. `show`: menus, cards and screen changes that move.
3. `weight`: 3D blows with weight, and short films. `beast`: great creatures and bosses. `diorama`: pixel people in lit 3D rooms.
4. `starts`: ready start games for 2D fighters, 3D fighters and run-and-gun.
5. The way of working as a skill: three looks compete, one key picture, strict marks, rounds until 9.

## 7. Proof
1. New agents that know nothing of the studio make small test games of every kind. What they stumble over is mended.
2. The same in each coding app, Ghost Code first.
3. Then look again at every kind of game: what still feels less than great becomes the next wave.

## 8. What the owner decides
- Merge pull request 9, the first big part. Nobody else merges.
- Play The Held Moon and later Remi Studio, and say what does not feel right.
- Later, only if wanted: signing keys for Windows, Apple and Android, an itch.io account, a check whether the name "Remi Studio" is free, and the move to a newer Godot.

## 9. Not known yet
No person has played or heard the new parts. Not tried: real phones, Windows, a Mac, a controller in the hand, a real graphics card.
