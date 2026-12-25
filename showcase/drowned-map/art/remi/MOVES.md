# All moves of Remi, story 1

Steps are pictures at 60 a second: wind-up / contact / end. The numbers live in `data/hero.json`, `scripts/remi_air.gd`, `scripts/remi_tongue.gd`, `scripts/remi_hero.gd`; the poses in `poses.txt`; the pictures of single moves in `shots/move_*.jpg`. Rules for all moves and all pairs of moves (pencil not over his face, no sudden turn) are tests: `tests/test_remi_face.gd`, `tests/test_remi_touch.gd`.

## Blows (hero.json)
| Move | Buttons | Steps | What it does |
|---|---|---|---|
| tip | hit | 6 / 3 / 14 | down from his shoulder, first of the row; out of a run his body runs on a step after it |
| swing | hit, hit | 6 / 3 / 14 | back up |
| eraser end | hit, hit, hit | 7 / 3 / 15 | the other end strikes |
| great swing | hit x 4 | 13 / 4 / 28 | he leaps, the point crashes on the floor, dust and splinters |
| cross out | hit, hit, wait, hit | 7 / 14 / 17 | two real strokes, down across and up across, their lines cross over the foe; breaks a guard |
| upstroke | up + hit | 8 / 5 / 12 | throws them up; hold jump and he goes along |
| underline | down + hit | 6 / 5 / 13 | low, along the floor |
| round stroke | hit in the air | 3 / 9 / 10 | once round himself, hits on all sides |
| air strokes 1, 2, over | hit again in the air | 3 / 4 / 9, the last 5 / 4 / 11 | the row in the air |
| lift stroke | up + hit in the air | 5 / 5 / 10 | lifts them once more |
| full stop | down + hit in the air | 7 / 60 / 13 | rides his pencil down |
| compass whirl | special, hold | 11 / as long as held / 16 | flies round his pencil; giddy for a moment at the end; jump leaves it, and it does not begin again in the air |
| pencil wheel | jump, jump, tap hit | 3 to 9 / 26 / opens | two turns, a hit every 6 steps, carries light foes along |
| whirligig | jump, jump, hold hit | 9 / up to 150 / drops | the pencil is his rotor, sinks half a body height a second, a hit every 8 steps at its height |

## Only a frog
| Move | Buttons | What it does |
|---|---|---|
| pond leap | jump in the air | folds, kicks: water ring, drops, a faint lily leaf |
| skipping stone | wheel hits something, jump | up again, and the wheel is there once more |
| tongue | aim | pulls light foes and things; heavy ones only feel it |
| tongue swing | aim near a lamp hook | swings, stick makes it larger, jump lets go |
| sticky feet | run into a wall in the air | belly to the wall, clings 40 steps, then slides with his scarf up and leaves two wet stripes, jump leaps off |
| ledge | hands reach an edge | hangs on both palms, up or ahead climbs |

## Ways
Walk, run (leaps on all of his feet), brake, turn, squat, leap, top, fall, land, roll, drop through a plank, wade, out of the water.

## Taking it
Hurt high, low, from behind (does not turn round), in the air; on the ground: ouch, worried, then he shakes it off and laughs; thrown; on his back like a beetle (buttons bring him up sooner); up; caught by the great fish; beaten (sits down).

## The duel (`kit/paint/pnt_frog_guard.gd`, `pnt_frog_answers.gd`; sparks: `scripts/remi_clash.gd`)
The rules (`kit/combo/cmb_guard.gd`) say when, and where in the world wood meets blade. The pencil lies exactly there, wherever that is.

| Clip | What he does |
|---|---|
| `guard` | in 2 steps the pencil is between him and the foe; feet wide, he breathes; walks with small steps when the rules move him |
| `repel` high, middle, low, back, air | two pictures for each side that take turns, the pencil goes round by 121 to 170 degrees from one to the other; the last of a row throws his arm wide |
| `guard_hit` | the block: eyes shut, pushed back, his heels draw two lines |
| `guard_break` | sat down on his behind, giddy |
| `stand_on` | on the weapon of a thrust |
| `head_kick` | off a head after a sweep |
| `final_stroke` | 9 steps of held breath, one cut at step 14, a drawn line, and he stays still |

### Who duels with him (`scripts/duel_moves.gd`, `duel_falls.gd`, `duel_meets.gd`; poses in `art/toll_keeper/poses.txt`, `art/odo_stick/poses.txt`)
Each blow has `.wind`, `.hit` and `.end`. In the last 6 to 8 steps the weapon is laid on the very place where it meets the pencil: the hands and hips move, the angle stays as drawn.

| Clip | What he does |
|---|---|
| warning | quickly into the wind-up, creeps on, trembles, then breaks loose; the front foot lands first |
| ward high, middle, low, bright | his weapon is on its way when a stroke begins; his arms give, his weight goes back; bright: his answer comes |
| sprung, flung | first the weapon flies back, then arm and body, the front foot leaves the ground; after the last of a row the arm hangs wide |
| pinned | the weapon under Remi's feet, he pulls at it; after the sweep he shakes his head |
| open, kneel | thrown wide, one step back, down on one knee |
| struck, rise | one lamp smokes, the boards fly off his shoulders, he strikes the pole on the planks and stands low |
| yield | kneels, lays the pole down, stays |

## Life: `skin.play(...)`
`doodle fly yawn listen laugh small pick drink lamp_up light_lamp map cheer sit sleep shake proud`, talk with four gestures: `skin.talk(true)`, low on health: hangs on his pencil by himself.
What needs both hands puts the pencil on his back (drink, lamp, listen, laugh, shake, yawn); to sleep it lies in the grass. Cup, lamps, map, fly, drops and stripes on the wall are painted by `scripts/remi_things.gd`.

`staff`: after a won crowd, as soon as he stands still for a moment (`map_play.gd`): the pencil turns in the fingers of one hand like a wheel, goes up, he ducks laughing under it, and it lies across his shoulders. Any button ends it at once.

## Faces: `PntFrogBody.MOODS`
calm, effort, hurt, glad, worried, sad, angry, surprised, frightened, proud, and small ones for single acts.
