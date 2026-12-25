# Build log
Newest on top. What is built, what is weak, what was not checked.

## Where we are
| Step (GAME.md) | State |
|---|---|
| Book: game, stories 1 and 2, order for Ghost Code | written, not played yet: every minute is a guess on paper |
| 1 Remi, figure and moves | painted and moving: all moves of story 1 stand in `art/remi/MOVES.md`, worn by `scripts/remi_hero.gd` with the list `data/hero.json`. Tests watch all moves, all pairs of moves and slopes: the pencil never over his open face, no sudden turn of pencil or body, blows meet with the point, palms on the edge, belly on the wall. Looked at in films by noon, evening and night, also in a fight against the nibblers of this game. Not played by a person yet, no sounds. Still weak: when he listens, his hand stands beside his head and not at it; the X of the cross out lies at the far edge of a foe that stands near; out of an air row his hands pass close before his face; braking, his scarf does not swing past him; talking has no words yet; the great fish that catches him does not exist |
| 2 The first ten minutes | open |
| 3 Foes and bosses of story 1 | open |
| 4 The rest of story 1 | open |
| 5 Story 2 | open |
| 6 The card on the Remi page | open |
| 7 Trying out the hand-over | open |

## What the tools can already do (tried in `proof/arcade/games/reed_yard` and `reed_village`)
Combos, launcher, air row, whirl with marks, crowds, talk, jobs, bag, crafting, shop, map, saves, painted figures, painted places with hours and weather.

## Known to be missing for this game
- Remi himself: a frog's head, legs and feet, scarf, pencil.
- Moves that no kit has yet: tongue, sticky feet on walls in the painted style, a drawn line that carries, wiping out shots.
- The nibbler of the kit is green and looks like a toad: it gets another colour and another outline here.
- The exclamation mark, damage numbers and dust of kits combo, action and feel are plain shapes from the pixel style: this game draws its own.
- Characters are too bright at night. Snow falls but does not lie. The blurred plants near the eye look like smudges on dark earth.
- Fifteen painted places would be too big for one copy of the studio (40 MB): pictures that a command can paint again are left out of such a copy, see `.gitattributes`.

## Names, searched on 24 December 2026
"Remi and the Drowned Map", "The Drowned Map", "Reedwake": no game with these names was found by a web search. That is no legal check. Other games with frogs exist (Frogsong, Frogbound, Oh Frog, Frogatto): we take nothing from them.

## To mend in the studio before big pictures go in (found 24 December 2026)
- A copy of the studio as one file is 45 MB, at most 40 are allowed (`design/source/archive.test.js` is red). Not by a higher limit: what a command makes anew from the text beside it (example places, example cast, the band tune), and the sounds of the two older example games, can stay out of the copy.
- `tools/pictures/pnt_person.py` has more than 400 lines (`design/source/pictures.test.js` is red): split it when nobody works in it.
