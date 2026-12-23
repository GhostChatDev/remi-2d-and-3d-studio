---
name: review-a-game
description: Plays a game like a stranger and says honestly what is good, what stops people and what to mend first, with pictures. Use when they say "review my game", "is it fun", "playtest", "too hard", "what is missing".
---
# Review a game

One best thing, at most five problems in order, each with a picture and the smallest repair, and a clear line on what nobody knows yet.

Calls are written for a shell in the folder of the game. In an app with tools `node tools/godot/cli.mjs game start` is the tool `game` with `op=start`; the other words are its keys. You change nothing in the game while you review.

## Do this
1. **Come as a stranger.** Read no code and no brief yet. Do only what the screen tells you:
```
node tools/godot/cli.mjs game start
node tools/godot/cli.mjs game shot to=shots/title.png
node tools/godot/cli.mjs game strip do="tap space,hold right for 800" count=12 every=70 to=shots/minute.png
```
2. **A line per moment:** step, place, what you expected, what came, and a letter: D died, L lost, B bored, C confused, F angry, J joy, X fault.
3. **Then be a bad player.** Stand still beside the first foe: `game step n=3000`. Run against every step and wall. Press all buttons at once. Pause in the air. Die, look 200 steps on, begin again. Go back to the left. Ask `game errors` after each.
4. **Now read the brief.** Does the first minute show the one idea? Write down the promise and what you saw of it.
5. **Beauty,** in three pictures: title, middle, busiest moment. Once more small, gray and soft, as with half closed eyes:
```
ffmpeg -y -i shots/<name>.png -vf "scale=240:-1,gblur=sigma=2,format=gray,scale=960:-1" shots/squint.png
```
   What do you see first? It should be the hero, then the danger, then the goal.
6. **Feel:** `node tools/godot/cli.mjs look moves`, then `look move <name>` for the two most used. Wind-up, hit and stop must be readable in `film.png`.
7. **Fair:** `node tools/godot/cli.mjs test run`. A bot that wins says "it can be done", no more; its 15 seconds are not a person's time.
8. **Whose is it?** In the studio folder `diff -rq starters/side-action/game ../my-game/game`: what is the same is still ours, not theirs. Black shape, names, tune: does one of them make you think of a known game (10 §1)?
9. **Order:** "blocks" before "hurts" before "small". At most five. Each: where, picture, why, the smallest repair, how one sees that it is mended.
10. **Report:** the best thing first, then the list, then "not known": fun, sound, thumbs, tired eyes, other machines. Ask for five new people (14 §1) and give the person the three questions. Mend only what they choose, one thing, then the same minute again.

## Good looks like
- Each problem has a step number and a picture that shows it.
- The best thing is named so exactly that nobody will spoil it by accident.
- At least one finding that no test had: in a trial a foe struck 3,000 steps long at a hero he could not reach, and all 18 checks were green.
- No mark without a reason, no "looks great" without a picture you opened.

## Traps
- Whoever built it knows where to go. Another agent, or you in a new talk without the code, sees more.
- `tap` and `hold` are perfect hands. Nothing easy for you is easy for thumbs.
- 20 small things bury the one that blocks.
- Do not write "fun", "tight" or "sounds good" as facts. You felt and heard nothing: say so.
- Praise does not help, neither does harshness: facts, then the way out.

## Read more
- `handbook read "14 §1"`: five people, watched in silence
- `handbook read "14 §2"`: the sheet and the letters
- `handbook read "41 §4"`: a bot that looks
- `handbook read "24 §2"`: half closed eyes, and other quick looks
