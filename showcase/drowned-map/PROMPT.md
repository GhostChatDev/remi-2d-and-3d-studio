# The order for whoever builds on (Ghost Code: Gamer, Architect, Duo, Slasher)
Copy everything between the lines. Put the number of the story into the first sentence.

---
Build story **3** of the game **Remi and the Drowned Map** and finish it: about one hour that is as good as stories 1 and 2. It lies in the repository of Remi Studio in `showcase/drowned-map`. The game is the showcase of Remi Studio: painted, 2D, a frog with a giant pencil, long combos.

**Read, in this order, and nothing else at first**
1. `showcase/drowned-map/BUILD-LOG.md`: what is there, what is open, what went wrong before.
2. `showcase/drowned-map/GAME.md`: what must stay true, moves, limits, steps.
3. `showcase/drowned-map/STORY.md`: people and stories 1 and 2, then "How it goes on".
4. `AGENTS.md` of the repository: how to read the handbook without reading all of it.
Then play: start the game, play room 1.1 and one boss yourself with the bot or the pictures, so that you know how it has to feel.

**Tools.** `node tools/godot/cli.mjs list` names all of them (Godot, tests, pictures, films, Blender, free library). The ones you need most:
- fights `kit/combo` (moves and foes are data), people, jobs, bag, map and saves `kit/tale` (data), figures `kit/paint` (`pnt_make.py` paints a figure from `figure.txt`, poses are text), places `kit/world` (`place.py` paints an area from `place.txt`, a room is a `level.txt`), music and noises `kit/sound`. What each one can: its block in `proof/arcade/CONTRACT.md`.
- Kits stay unchanged. What is missing in one goes into the game's own `scripts/` and as a line into BUILD-LOG.md.

**Work like this**
1. Plan first: write the rooms of the story into STORY.md as tables like those of stories 1 and 2 (room, minutes, what happens), with foes, jobs, things to craft, the new verb and where it is needed. 60 to 75 minutes together. Show the plan before you build.
2. Then the first two rooms in final beauty, playable, with their new foe. Look at pictures and films of them. Go on only when they are as good as room 1.1.
3. Then area by area: foes, rooms, talks, jobs, tune. After each area the bot plays the story from the beginning to there.
4. The bosses alone, each as a step of its own.
5. Last: the whole story by the bot at the pace of a person, twice, with all jobs and without.
One step, one pull request, about 400 lines of code (pictures and data don't count). Say each time what was not checked.

**Look with your own eyes.** Code that runs is not enough here. Film every new move, foe and room, open the pictures, compare them with story 1 side by side. Ask: does he stand out from what is behind him, do feet slide, does something pop, is a blow felt, would somebody want to play this? Mend the worst thing, look again.

**Must not happen**
- a foe that is a frog or green, pixel art, glowing sword arcs, blood
- names, places, tunes, lines or layouts of another game; pictures or sounds with a licence that asks for thanks or forbids selling
- a test that is weakened, skipped or deleted; a SCRIPT ERROR that is called harmless
- more than 160 MB of pictures in one place, a story pack above 16 MB
- anything that costs the owner money (picture makers, paid services) without their yes

**It is finished when**
- the story can be played from the save of the one before to its end, with keys, pad and touch, in the browser and in Godot
- the bot finishes it in 50 to 75 minutes with all jobs, and `kit/tale/tools/tale.gd` finds no job that can't be finished and nothing that can't be crafted
- every new move, foe and boss has a film in `shots/`, and a judge who did not build it gave each at least 7 of 10
- both checks of the look are clean: `kit/paint/tools/check.gd` for figures, `kit/world/tools/check.gd` for places
- BUILD-LOG.md says what was built, what is weak and what was not checked, and this file names the next story
---
