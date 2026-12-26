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

## A blade of ice, and a row for each of them out of the roll (26 December 2026)
**Nerin:** ROLL, STRIKE, STRIKE, STRIKE: slide, `ice_leap`, `air_stroke_2`, `over_stroke` (`RemiHero._leaps_out`). Water runs into her fist and freezes: `PntSolve.wields` closes the hand of a figure that has no weapon and turns the wrist with aim and deep of the pose; `NerinForm._follows` draws the water where the blade truly went. All her poses have a middle picture; "ready" is her stance.
**Remi:** the same presses: `low_spear`, `kip`, `sky_crash` (word "rolled" in `CmbList.MOTIONS`, lines "rolled hit" in `data/hero.json`; strokes `spear` and `kip` in `pnt_frog_blow.gd`).
**Known:** in the first picture of a roll out of a long rest the pencil may brush his thigh by 8 px (`test_remi_moves` looks at a roll after a short rest).

## Two heroes (26 December 2026)
**The owner's words:** change between her and Remi, 30 skills for her too, her blows near (200), free like his but in her own way, with water and ice.
**How:** `scripts/nerin_form.gd`. The hero stays one body (`RemiHero`): health, mana, jump, guard. What changes: the figure (`hero.skin`), the list (`data/nerin_moves.json`: same rows of buttons, 0.84 body heights = 200 px, a little quicker), the skills (`SkillBook.who`, `data/nerin_skills.json`), who walks along (`NerinMate.led`, `remi_mate.gd`).
**Looks:** poses in `art/nerin/poses.txt` have the names of the blows; strokes of water stand in `NerinForm.STROKES`, reckoned in one packet. Her strokes wet, the last of a row freezes who is wet.
**Buttons:** touchpad, L1 + R1, key 5, SWAP for thumbs, and in the menu. While people talk Remi stands there.
**Her figure:** head sculpted anew (`tools/pictures/blender/doll_head.py`: jaw, chin, one line of the cheek), fur in locks and tufts, hair of the kind "mane" in `pnt_cloth.gd`.
**Not done:** no wheel, whirligig or tongue for her; in a duel his heels draw no lines when she stands there; never on a real phone.

## Story 2, the Paper Tower: whole, and what brings people back (26 December 2026)
**There:** Odo's boat to the paper wood; `wood_path`, `stag_clearing` (the Folded Stag), `ink_cellar` (blots and eels; Kesra with all three shops), `high_stair` (a crowd of 16 in the snow), `tower_roof` (the **Light Fisher**, three cold lights; then Ardith). End moment `end_two`.
**Folded foes** (`scripts/map_paper.gd`): fox, crane, stag and blot are facets reckoned in one packet, no figures; they fight like the others (`MapFoe`). A blot falls apart into two (`MapFoeCrowd._splits`). Ardith: `scripts/map_heron.gd`.
**Weather and snow** may be set for a room (`rooms.json`).
**Letters and deeds:** every fight gets C, B, A or S (`map_rank.gd`), can be fought again from the menu, harder for twice the gold (`MapGame.fights_again`, `returns`); 28 deeds in `data/deeds.json`.
**Nerin** has all ten skills (`nerin_arts.gd`); each comes back to her at a place in the story (`from` in `data/nerin.json`).
**Numbers:** bots play both stories in 17, 27 and 35 minutes without reading a word; they fall 2, 12 and 28 times.
**Not done:** tools open no hidden places; the Warden and the Fisher share the poses of the toll keeper; no music of their own for the bosses and the tower; never on a real phone.

## 1.10 The mill wall, the Lamp Warden and the feast: story 1 is whole (26 December 2026)
**There:** two fights in a yard, black water that becomes a bridge of ice (`scripts/map_ice.gd`; `"ice"` in `rooms.json`), a crowd behind it, the **Lamp Warden** (`"warden"` in `data/duel.json`, `art/warden`, `tools/pictures/pnt_warden.py`): three lamps, with the second he makes it dark, with the third his lantern cracks from the frozen drop. Then Odo, the way home, the feast, and the end title (`scripts/map_end.gd`, moment `end`).
**Numbers:** a good bot without gear beats him 27 of 30 times in 38 s, one that only strokes or only blocks never. Whole story: bots 11, 17 and 20 minutes without reading.
**Any keeper of a room** may duel now: `"keeper": [who, x]`, his lamps in `DuelPartner.LAMPS`.
**Not done:** the Warden moves with the poses of the toll keeper; no music of his own.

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

## A hunt for faults (26 December 2026)
**Fixed:** figures turned black on a phone when the picture was made lighter (their paint was read back from the graphics chip); one stutter dropped the game to 30 pictures for good; R3 and L3 cast a skill and also ate a cake or opened the map; a second finger reached no button while the thumb was on the joystick; L1+R1 shot the tongue or began the whirl; Henna never cooked again; the scarf of reeds could be made only once; frozen foes moved when a dark pool let go; changing hero lost "Stand up" and mended the balance; bars of an old duel piled up; swarms of lights stayed; a won "fight again" left him there after closing the game; the halves of a great blot were worth nothing.

**Proof:** `test_map_hunt` shows each of these as it happened. **Not checked:** a person, a real phone, a real DS4.

## Known to be weak
- Speed on a real phone, a real controller and all sounds: never checked by us.
- `test_remi_hands` has been red since the combos (part 1: 206 of 201).
- Beaten foes lie in heaps; on slopes they sink in a little.
- When two people meet, the camera moves there but does not come nearer (only in a duel it does).
- Names "Remi and the Drowned Map" and "Reedwake": a web search on 24 December found no game called that. That is no legal check.
