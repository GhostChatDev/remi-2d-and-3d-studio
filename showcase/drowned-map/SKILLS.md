# Rose, mana and the 30 skills: the plan

State, 25 December 2026, the owner said "Build it, Mote is Rose". Built: mana, bars, gold from foes, the wind, three active skills (Wind dash, Wall of wind, Pencil slam), Rose's page, 19 skills that work by themselves. Open: 5 active skills, 3 ultimates, Rose's three gifts, taking points back, the shop and the pencils, balance. Numbers are first guesses, to be tuned by playing.

## What the player feels
Fight → experience and gold → a new level → a point → a new skill that is seen at once. After every room something is nearly within reach.

## Rose, his guardian
- A small spirit of light that flies beside Remi. Rose opens the tree of skills: it is a rose bush with three branches, and each learned skill is a flower that opens.
- Rose has no mana bar. Rose helps by itself, without a button: three gifts that grow with the points in a branch.

| Gift of Rose | Comes with | What it does |
|---|---|---|
| Tailwind | 4 skills of Agility | after a dodge at the last moment Remi is faster for 3 seconds |
| Thorns | 4 skills of Strength | a blocked blow hurts the one who struck |
| Dew | 4 skills of Intelligence | every 20th hit of a chain gives mana |

- The lantern moth is Rose. In the code and in saved games the word stays `mote`.

## The bars, top left
Portrait of Remi in a round frame, level below it. Three pencils beside it: **health** (orange, as now), **mana** (blue ink, new), **experience** (thin, green). Gold under them. "+5 XP" and the numbers of the hits fly up where the foe was.

- Mana: 100. Every hit gives 3, a repel 10, a beaten foe 8. It does not fill by waiting, so who fights bravely may use his skills more often.
- Health: berries and cakes as now, and two skills.

## 30 skills, three branches of ten
P: works by itself. A: a button, costs mana. A row opens when so many skills of the branch are learned: 0, 2, 4, 7, and the ultimate at 9.

### Agility: fast hands, fast feet
| # | Skill | Kind | What it does |
|---|---|---|---|
| 1 | Quick hands | P | strokes 8 % faster |
| 2 | Light feet | P | runs 8 % faster |
| 3 | **Wind dash** | A 20 | first skill: he shoots through all foes in a line, torn streaks of wind behind him |
| 4 | Long roll | P | the roll goes farther |
| 5 | Second breath | P | one more dash in the air |
| 6 | Sharp point | P | 10 % chance of a double hit |
| 7 | Quicker hands | P | another 8 % |
| 8 | Leaf step | A 25 | vanishes, stands behind the nearest foe, strikes upwards |
| 9 | Never stop | P | from a chain of 30 on: 15 % faster until it breaks |
| 10 | **Thousand strokes** | ultimate 100 | the picture goes dark, 24 strokes in 2 seconds, then all bands burst at once |

### Strength: health and a guard that holds
| # | Skill | Kind | What it does |
|---|---|---|---|
| 11 | Thick skin | P | +20 health |
| 12 | Firm grip | P | blocking costs him less ground |
| 13 | **Pencil slam** | A 20 | first skill: from the air into the ground, a wave to both sides |
| 14 | Heavy wood | P | strokes 10 % stronger |
| 15 | Wide guard | P | more time to repel |
| 16 | Thicker skin | P | +30 health |
| 17 | Answer | P | the blow after a repel is twice as strong |
| 18 | Bark | A 30 | for 5 seconds no blow throws him |
| 19 | Stand up again | P | once in each fight he gets up with 30 health |
| 20 | **The great tree** | ultimate 100 | drives the pencil in, it grows into a giant tree and hurls everybody up |

### Intelligence: ink and mana
| # | Skill | Kind | What it does |
|---|---|---|---|
| 21 | Deep inkwell | P | +20 mana |
| 22 | Thrifty | P | skills cost 10 % less |
| 23 | **Wall of wind** (`ink_wave`) | A 20 | first skill: the air stands up, rolls forward and carries foes along |
| 24 | Good ear | P | +10 % experience |
| 25 | Drawn bird | A 25 | draws a paper bird that seeks its own foe |
| 26 | Deeper inkwell | P | +30 mana |
| 27 | Healing colour | A 40 | paints 35 health back |
| 28 | Blot | A 30 | a pool of ink in which foes are slow for 6 seconds |
| 29 | Full pen | P | each fight begins with half the mana |
| 30 | **The living map** | ultimate 100 | he draws a circle, the sea comes out of the map and washes over the whole picture |

A new level gives one point. By the end of story 2 about level 24: not everything at once, so everyone builds their own Remi. All points can be taken back for gold.

## Buttons
| | Controller | Keyboard | Phone |
|---|---|---|---|
| Skill 1 and 2 | L1 held + □ or △ | 1, 2 | two round buttons with a picture |
| Ultimate | L1 + R1 together, with full mana | 3 | glows when it is ready |

The whirl lies on L1 held today: it stays there when nothing else is pressed. The player chooses in the tree which learned skills lie on 1, 2 and 3.

## Weapons for gold
| Pencil | Price | Feel | Colour of its wind |
|---|---|---|---|
| Carpenter's pencil | his own | balanced | orange |
| Fine liner | 250 | fast, light: Agility | mint |
| Coal stick | 400 | slow, heavy, dust: Strength | black and red |
| Blue ink pen | 400 | +20 mana: Intelligence | deep blue |
| Double pencil | 800 | colours at both ends, more hits | gold and violet |
| Odo's brush | not for sale | end of story 1 | all colours |

Gold comes from foes, chests and good fights (a rank after each: more for long chains and no hurt). Henna sells food, Wick sells pencils.

## The art of the wind
The owner has seen coloured, striped waves with ink outlines and rejected them: too much, too near to somebody else's design. What counts now:

1. **No colour.** Cut air: fine rings of light, brightest at the edge, transparent, only the light of the place in it (`pnt_frog_stroke.gdshader`).
2. **Short.** Whole for 4 steps, gone after 14. The eye stays on Remi and on whom he hits.
3. **What flies is real:** leaves, grass, clods of earth, dust, in the colours of the place.
4. Skills are larger, never louder: lines of wind that curl in, sickles of pressed air, a ring of pressure. No outlines, no stripes.
5. New effects of one node go into one packet (`ActBatch`).

## Order of building. Each step can be played
| Step | What | Done when |
|---|---|---|
| 1 | **Bars:** mana, experience, level, gold; "+XP" | mana comes from hits; saved games of today still open |
| 2 | **Wind:** the new band for strokes, dash and whirl | films looked at; no slower than today |
| 3 | **First three skills:** Wind dash, Pencil slam, Ink wave | they feel good in a crowd, on controller, keys and phone |
| 4 | **Rose and the tree:** the screen, 18 skills that work by themselves | a bot learns all of them; each is measured with and without |
| 5 | **The other active skills and three ultimates** | each has a film; none beats a boss alone |
| 6 | **Shop and pencils** | prices tried by three bots: careful, quick, clumsy |
| 7 | **Balance over the whole story** | no branch is more than 15 % quicker than another |

## Where it goes in the code
Experience, levels, points, gold, shop, bag and `tale.learn()` are in the kit `tale` already and are used. New: `data/skills.json` (all 30 as rows, no number in code), `scripts/skill_*.gd` (mana, effects, buttons), `scripts/rose_*.gd`, kit `paint`: `pnt_wind.gd` and its shader, page `map_page_skills.gd`. Tests first: `test_skill_rules`, `test_skill_moves`, `test_skill_page`.
