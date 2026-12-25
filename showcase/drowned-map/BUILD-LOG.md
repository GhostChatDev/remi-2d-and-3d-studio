# Build log
Newest on top: what is built, what is weak, what was not checked. The long notes of the first days (ten minutes, duel, music) lie in commit `e044281`, this same file.

| Step | State |
|---|---|
| Remi: figure, moves, combos, controller | done; `art/remi/MOVES.md`, `data/hero.json` |
| 1.0 to 1.6: landing, meadow, jetties | playable, nobody but bots has played it to the end |
| 30 skills, mana, gold, Rose's gifts | done; `SKILLS.md` |
| 1.7 the toll house | playable: lancers, the toll keeper as the first duel of the story, the job "The toll" |
| 1.8 to the end of story 1, story 2 | open; order in `PRODUCTION.md` |

## 1.7 The toll house (25 December 2026)
**There:** a yard with three fights (one lancer; one with nibblers; two with a flitter), a bridge with the toll house, a boom, a talk, the duel, a talk about shears, a ledge with a toll slip and the job to draw him. `scripts/map_duel.gd` puts any duel into a room: `keeper` in `data/rooms.json`, `"do": "duel"` in `data/beats.json`. A lancer is a duelist in a crowd: his name in `foes` of a wave is enough (`MapFoeCrowd._duels`). Each time Remi falls the keeper has 14 % less balance, down to half; "Easy fights" also gives more time to repel.

**Proof:** `test_toll_house`, and `test_map_game` plays from the title to the open boom, good, clumsy and timid. **Not checked:** a person, a phone, the sound by ear.

## Known to be weak
- Speed on a real phone, a real controller and all sounds: never checked by us.
- `test_remi_hands` has been red since the combos (part 1: 206 of 201).
- Beaten foes lie in heaps; on slopes they sink in a little.
- When two people meet, the camera moves there but does not come nearer (only in a duel it does).
- Names "Remi and the Drowned Map" and "Reedwake": a web search on 24 December found no game called that. That is no legal check.
