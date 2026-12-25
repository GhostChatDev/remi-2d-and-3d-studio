# Build log
Newest on top: what is built, what is weak, what was not checked. The long notes of the first days (ten minutes, duel, music) lie in commit `e044281`, this same file.

| Step | State |
|---|---|
| Remi: figure, moves, combos, controller | done; `art/remi/MOVES.md`, `data/hero.json` |
| 1.0 to 1.6: landing, meadow, jetties | playable, nobody but bots has played it to the end |
| 30 skills, mana, gold, Rose's gifts | done; `SKILLS.md` |
| 1.7 the toll house | playable: lancers, the toll keeper as the first duel of the story, the job "The toll" |
| 1.8 the nets | playable: eel hands through the planks, the riddle "Water that doesn't run", Nerin joins and fights along with ball, wave and frost breath |
| 1.8 to the end of story 1, story 2 | open; order in `PRODUCTION.md` |

## 1.9 The night market (26 December 2026)
**There:** a quiet pier with lampions; Henna (food), Wick (pencils) and Kesra (clothes and tools) sell; three small jobs (soup, wicks, bell). Five places for gear: pencil, head, neck, belt, tool. What gear and food do beside numbers stands in `data/gear.json` and is added up by `SkillBook.sums`. A spot in `rooms.json` may have a height: `"G": [2330, 566]`.
**Prices:** robots come with about 470 gold; all goods together cost about 3,000.
**Not done:** clothes and pencils are not seen on Remi; tools open no hidden places yet.

## Thumbs, graphics, frames (25 December 2026)
**There:** a joystick and a fan of buttons round the right thumb (`data/touch.json`, `spots`), a page Touch controls (stick stays or follows, size, clearness, buzz) and a page where each button is dragged and made larger (`map_page_layout.gd`, kept in `MapSettings.places`). Graphics: Auto, Low, Medium, High, Ultra. Frames per second: 30, 60, Max.
**Not done:** no thumb button for Nerin; never tried on a real phone.

## 1.8 The nets, and Nerin (25 December 2026)
**There:** a room over black water; `scripts/map_eel.gd`: rings warn 50 steps, then an arm comes up through the planks. The quest `cold` gives only a riddle; the answer is ice, and only Nerin has it. Her side quest: `river`.
**Nerin** (`scripts/nerin_mate.gd`, numbers in `data/nerin.json`) follows in Remi's trail, steps aside when she lands on him, and is called with whirl held + roll, or key 4. Three of her ten skills work. What is wet and gets her breath turns to ice; a real blow breaks it for double.
**Her looks** come from the character sheet the owner drew up: `art/nerin/figure.txt`. Her head is sculpted in Blender (`tools/pictures/blender/doll_head.py`, writes `pnt_doll.json`); eyes, nose and mouth are drawn by `pnt_skin.gdshader` (`big`). Bending the usual head into a young face was tried first and never looked right.
**Not done:** no thumb button of her own, seven skills, her own voice; never seen on a real phone.

## 1.7 The toll house (25 December 2026)
**There:** a yard with three fights (one lancer; one with nibblers; two with a flitter), a bridge with the toll house, a boom, a talk, the duel, a talk about shears, a ledge with a toll slip and the job to draw him. `scripts/map_duel.gd` puts any duel into a room: `keeper` in `data/rooms.json`, `"do": "duel"` in `data/beats.json`. A lancer is a duelist in a crowd: his name in `foes` of a wave is enough (`MapFoeCrowd._duels`). Each time Remi falls the keeper has 14 % less balance, down to half; "Easy fights" also gives more time to repel.

**Proof:** `test_toll_house`, and `test_map_game` plays from the title to the open boom, good, clumsy and timid. **Not checked:** a person, a phone, the sound by ear.

## Known to be weak
- Speed on a real phone, a real controller and all sounds: never checked by us.
- `test_remi_hands` has been red since the combos (part 1: 206 of 201).
- Beaten foes lie in heaps; on slopes they sink in a little.
- When two people meet, the camera moves there but does not come nearer (only in a duel it does).
- Names "Remi and the Drowned Map" and "Reedwake": a web search on 24 December found no game called that. That is no legal check.
