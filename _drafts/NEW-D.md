# NEW-D: staged handbook text (for 02-GENRES.md)

Two new genre entries (31, 32) in the same format as the others, and an addition to section 15 (Fighting game).

---

## 31. 2D soulslike
![2D soulslike](design/genres/31-2d-soulslike.png)

- **Feeling:** "That boss killed me ten times. Each time I learned one more of its moves. Now I wait, dodge, hit twice and back off, and I win with one sip of health left."
- **Core loop:** leave the checkpoint, fight slow and careful through a dangerous path, open a shortcut back, die, lose your carried currency where you fell, walk back and pick it up, spend it at the checkpoint to level up, face the boss, learn, try again.
- **Must have:** a stamina bar that every attack, block and roll spends; slow, committed attacks you can't cancel halfway; a dodge roll with short invincibility; enemy attacks with clear wind-ups; a healing flask with a few charges that refill only at a checkpoint; checkpoints (a fire, a shrine) that heal you and bring all normal enemies back; currency dropped on death and lost for good if you die again before you reach it; shortcuts that loop back to the checkpoint; bosses that each teach one lesson (block this, roll through that, punish after this).
- **Numbers:** stamina 100; light attack 12-18, heavy 25-35, roll 15-20, block 10-25 per hit; stamina refills at 30-45 per second after a 0.4-0.8 s pause; roll 0.5-0.7 s with 0.2-0.3 s of invincibility; enemy wind-up 0.5-1.0 s (bosses up to 1.5 s); 3-5 flask charges, each heals 35-50% and takes 0.8-1.2 s to drink (you can be hit while drinking); checkpoints 3-6 minutes of play apart; walk back from checkpoint to boss under 30 s; a boss has 4-8 attacks and a second phase at about 50% health; level cost grows about 8-12% per level.
- **Mistakes:** wind-ups too short to see, attacks delayed only to trick, long walks back to a boss, stamina so small that you can't fight back, enemies that are just big health bars, hitboxes larger than the swing, a camera that hides the enemy in front of you, "hard" that means unfair instead of learnable.
- **Scope tip:** small = 3 areas around 1 hub, 12 enemy types, 4 bosses, 6 weapons, 4 hours. Make one area and its boss feel great before you build the rest.
- **Godot:** CharacterBody2D with a state machine where an attack state can't be left until its recovery ends (only a roll may cancel it, after the active frames); AnimationPlayer method tracks turn the hitbox Area2D `monitoring` on and off on exact frames; a hurtbox Area2D on every fighter, hits read from `area_entered`; stamina and health in a small `Stats` node, shown with two TextureProgressBar nodes (the second follows late with a Tween to show damage taken); a `Checkpoint` Area2D that saves with ConfigFile and resets enemies with `get_tree().call_group("enemies", "reset")`; the dropped currency is a scene placed at the death position, stored in the save file; hit-stop by pausing the AnimationPlayer for 0.05-0.1 s.
- **Vibe only:** Salt and Sanctuary, Blasphemous, Ender Lilies, Dark Souls (for the loop; it is 3D).

## 32. Survival scavenger
![Survival scavenger](design/genres/32-survival-scavenger.png)

- **Feeling:** "Three tins, half a bottle of water, and it's getting dark. One more building, or go home now?"
- **Core loop:** leave the shelter, pick a place to loot, search shelves and boxes (it takes time and makes noise), avoid or fight what lives there, carry home what fits, eat, drink, craft, fix the shelter, sleep, start a harder day.
- **Must have:** health, hunger and thirst that drop over time; a small inventory (slots or weight) so every pick is a choice; containers you search with a progress bar; loot tables per kind of place (a pharmacy has medicine, a garage has tools); a day and night cycle with more danger at night; a shelter to store, craft and rest; crafting from scrap; noise and stealth; a map or minimap that fills in as you explore; a long goal (repair a radio, build a boat).
- **Numbers:** a day 10-20 minutes real time; hunger from full to empty in 1.5-3 game days, thirst about twice as fast; starving or thirsty costs 1-2% health per game hour; search 1-4 s per container (locked ones longer); inventory 10-20 slots or 15-30 kg; a loot trip 3-8 minutes; about 60-70% of containers hold something small, 5-10% something good; 2-3 times more enemies at night.
- **Mistakes:** needs that drain so fast that the game becomes chores, so much loot that there is no tension, empty containers everywhere, inventory screens with too many clicks, nights with nothing to do, one bad day that you can never recover from.
- **Scope tip:** small = 1 town with 8-12 buildings to loot, 40 items, 15 recipes, 3 enemy types, a goal in 15-30 game days.
- **Godot:** 3/4 top-down world from TileMapLayer layers (floor, walls, props) under a parent with `y_sort_enabled` so the player walks behind shelves; items as custom Resources (`Item.tres`: name, icon, weight, stack size, food and water values) and an `Inventory` Resource holding an Array of stacks, drawn in a GridContainer; containers as Area2D with a `LootTable` Resource rolled once from a saved seed; searching with a Timer and a ProgressBar; needs in a `Survival` autoload that ticks with game time; CanvasModulate for the day and night tint, PointLight2D for windows and lamps, LightOccluder2D on walls; NavigationAgent2D for enemies; the minimap from a second Camera2D in a SubViewport shown in a TextureRect.
- **Vibe only:** Project Zomboid, This War of Mine, Don't Starve, Darkwood.

---

## Addition to section 15 (Fighting game)

Add these two picture lines under the two picture lines that are already there:

![Fighting game, classic arcade pixel](design/genres/15-fighting-game-pixel-classic.png)
![Fighting game, mobile cartoon](design/genres/15-fighting-game-mobile-cartoon.png)

Add this bullet after **Godot:** (before **Vibe only:**):

- **Mobile controls:** make touch buttons at least 10 mm wide (about 150 px on a 1080p phone) with a few millimetres of gap, and put them where thumbs rest: the d-pad or stick bottom-left, 3-4 round action buttons in an arc bottom-right; let players move and resize them. Replace motion inputs (a quarter circle plus punch) with a special button, or direction + special (forward + SP). Offer an auto-combo setting (tap punch for a 3-hit combo) next to a full "technical" mode. Keep health bars and the timer at the top, away from the thumbs, and make every button flash when pressed. In Godot, use TouchScreenButton nodes with `action` set to the same input actions as the keyboard and `visibility_mode` set to touchscreen only; read several fingers by the `index` of InputEventScreenTouch.
