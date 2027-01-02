extends TestKit
## The duel in Remi Game Studio: another kind of game, here and now, and back; its dials reach the rules; the rival waits while nobody plays; "Show me" wins; and the test
## player behind the scenes fights without touching the duel that runs. Run by tests/godot.js.

const Choices := preload("res://remi/choices.gd")

var game: RemiBridge
var limits := Choices.new()
var duel: Dictionary


func run() -> void:
	game = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames(10)
	var picture := GameData.PICTURE
	duel = limits.clean({"kind": "duel"})
	await _choose({})
	var ring := game.room as GameRing
	check(ring != null and ring.hero is GameDuelist and GameData.PICTURE == Vector2i(256, 144) and game.view.small.size == GameData.PICTURE, "one tap, and there are two on a bridge, in a picture of their own size")
	check(ring.hero.look_points().has("tip") and ["block_high", "row_5", "repel_a", "stagger"].all(func(c: String) -> bool: return SprSheet.open("res://art/hero").has(c)) and SprSheet.open("res://remi/kinds/duel/foe").missing.is_empty(), "his sheet has the moves of a duel")
	await _dials()
	await _waits()
	await _shows()
	await _mine_again()
	await _looks()
	await _keeps_the_hero()
	await _heroes()
	await _hits_where_seen()
	game.hear(JSON.stringify({"do": "choose", "choices": limits.clean({})}))
	await frames(10)
	check(game.room.get_script() == GameRoom and GameData.PICTURE == picture and game.view.small.size == picture and GameData.ROOM[0].length() == 60, "back in the room everything is as before")
	game.queue_free()


func _choose(more: Dictionary) -> void:
	duel = limits.clean(duel.merged(more, true))
	game.hear(JSON.stringify({"do": "choose", "choices": duel}))
	await frames(6)


func _dial(what: String, n: int) -> GameRing:
	await _choose({"bout": duel.bout.merged({what: n}, true)})
	return game.room as GameRing


func _dials() -> void:
	var tested := game.room as GameRing
	var was := {"hp": tested.sim.fighters[0].data.hp, "harm": tested.sim.fighters[1].data.get_move("cut").damage, "clock": tested.sim.rules.round_steps, "stage": tested.sim.rules.half_x}
	check(tested.mind.level == 2, "in the middle he is as in the starter: level %d" % tested.mind.level)
	for one: Array in [[0, 1], [25, 2], [75, 4], [100, 5]]:
		var ring := await _dial("rival", one[0])
		check(absi(ring.mind.level - one[1]) <= int(one[0] == 25), "the rival at %d: level %d" % [one[0], ring.mind.level])
	await _dial("rival", 50)
	check((await _dial("health", 100)).sim.fighters[0].data.hp > was.hp * 1.8, "health")
	check((await _dial("harm", 100)).sim.fighters[1].data.get_move("cut").damage > was.harm * 1.6, "damage")
	check((await _dial("clock", 0)).sim.rules.round_steps < was.clock * 0.4, "time of a round")
	check((await _dial("stage", 0)).sim.rules.half_x < was.stage * 0.6, "width of the stage")
	await _choose({"bout": {"rival": 50, "health": 50, "harm": 50, "clock": 50, "stage": 50}})
	var ring := game.room as GameRing
	var walk := ring.sim.fighters[0].data.walk_f
	var up := ring.sim.rules.jump_vy * ring.sim.rules.jump_vy / float(ring.sim.rules.gravity)
	var pause := ring.sim.rules.pause_steps[3]
	await _choose({"feel": {"speed": 100, "jump": 100, "air": 50, "blow": 100, "shake": 50}})
	ring = game.room as GameRing
	check(ring.sim.fighters[0].data.walk_f > walk * 1.3, "Speed: he walks faster, %d instead of %d" % [ring.sim.fighters[0].data.walk_f, walk])
	check(ring.sim.rules.jump_vy * ring.sim.rules.jump_vy / float(ring.sim.rules.gravity) > up * 1.25, "Jump: higher")
	check(ring.sim.rules.pause_steps[3] > pause, "Weight of a blow: the world stops longer, %d steps instead of %d" % [ring.sim.rules.pause_steps[3], pause])
	await _choose({"feel": limits.all.first.feel})


## While nobody touches a button the rival stands and waits. The first button wakes him.
func _waits() -> void:
	game.hear('{"do": "again"}')
	await frames(400)
	var ring := game.room as GameRing
	check(game.mode == GameMain.Mode.PLAY and ring.waits and ring.counted.get("1 hit", 0) + ring.counted.get("1 whiff", 0) + ring.counted.get("1 block", 0) == 0, "nobody plays: nobody is hurt %s" % ring.counted)
	Input.action_press("act_right")
	await frames(120)
	Input.action_release("act_right")
	check(not (game.room as GameRing).waits, "with the first button he is awake")


func _shows() -> void:
	game.said.clear()
	game.hear('{"do": "way", "way": []}')
	for i in 60 * 200:
		await physics_frame
		if game.mode in [GameMain.Mode.WON, GameMain.Mode.LOST]:
			break
	await frames(4)
	check(game.mode == GameMain.Mode.WON, "Show me: he wins")
	check(game.said.any(func(w: Dictionary) -> bool: return w.get("rounds") is Array and w.rounds[0] == 2), "and the page hears of the rounds")


## Play in the middle of "Show me": Remi lets go of the buttons, in every kind of game.
func _mine_again() -> void:
	for kind: String in ["duel", "endless-run", "side-action"]:
		game.hear(JSON.stringify({"do": "choose", "choices": limits.clean({"kind": kind})}))
		game.hear('{"do": "way", "way": []}')
		await frames(30)
		game.hear('{"do": "play"}')
		await frames(6)
		check(game._guide == null and game.mode == GameMain.Mode.PLAY and game.room.hero.control == ActInput.read, "%s: Play while he shows it, and the buttons are mine" % kind)
	await _choose({})


func _looks() -> void:
	game.hear('{"do": "again"}')
	await frames(30)
	var ring := game.room as GameRing
	var step := ring.sim.step_no
	var hard := limits.clean({"kind": "duel", "bout": {"rival": 100, "health": 20, "harm": 100, "clock": 20, "stage": 0}})
	game.hear(JSON.stringify({"do": "look", "id": "a", "choices": hard, "views": []}))
	var saw := await _word("look")
	check(saw.has("facts") and saw.facts.kind == "duel" and saw.facts.light == null and saw.facts.hero.stands, "he looks at another duel %s" % [saw.get("facts", saw)])
	game.hear(JSON.stringify({"do": "try", "id": "b", "choices": hard, "way": [], "most": 20000}))
	var end := await _word("try")
	check(end.get("end") in ["light", "down"] and end.rounds.max() == 2 and end.time > 5.0, "the test player fights it to the end: %s" % [end])
	check(game.room == ring and ring.sim.step_no > step and GameBout.RIVAL == 2 and GameBout.TIMES.health == 1.0, "and the duel that runs is as it was")


func _word(e: String) -> Dictionary:
	for i in 60 * 30:
		await process_frame
		for w: Dictionary in game.said:
			if w.e == e:
				game.said.erase(w)
				return w
	return {}


## Somebody who switches to a duel keeps the hero they had: that hero comes in the pictures of a duel, not in those of the way played before.
func _keeps_the_hero() -> void:
	for look: String in ["remi", "tin"]:
		var same := {"look": look, "main": "own", "second": "own"}
		game.hear(JSON.stringify({"do": "choose", "choices": limits.clean({"hero": same})}))
		await frames(6)
		check(not SprSheet.open("res://art/hero").has("repel_a"), "%s in a room wears the pictures of a room" % look)
		game.hear(JSON.stringify({"do": "choose", "choices": limits.clean({"kind": "duel", "hero": same})}))
		await frames(6)
		var art := SprSheet.open("res://art/hero")
		check(art.has("repel_a") and art.has("row_1"), "%s, the same hero, in a duel wears the pictures of a duel" % look)


## Another weapon, another reach: every hero with every weapon, as one sees it. The looks of the rival and of the hero do not touch the hand, foot and hilt.
func _hits_where_seen() -> void:
	var off := PackedStringArray()
	var reaches := {}
	for look: String in limits.all.heroes:
		for arm: String in ["twins", "pencil", "spear"]:
			await _choose({"hero": {"look": look, "main": "own", "second": "own", "arm": arm}})
			var ring := game.room as GameRing
			var blow: FightMove = ring.sim.fighters[0].data.get_move("cut")
			var hits: float = (blow.far + ring.sim.rules.hurt_radius) * GameBout.PX
			var art := (ring.hero.skin as SprSkin).sheet
			var seen := 0.0
			for i in 5:
				var p := art.points("row_1", "active", i / 4.0)
				seen = maxf(seen, (GameArm.turns_on(p, arm) + ((p.tip as Vector2) - p.base).normalized() * float(GameArm.book().arms[arm].reach)).x)
			reaches["%s %s" % [look, arm]] = int(hits)
			if ring.hero.arm.id != arm or absf(seen - hits) > 2.0:
				off.append("%s with %s (holds %s): hits %d, seen %d px" % [look, arm, ring.hero.arm.id, int(hits), int(seen)])
	check(off.is_empty() and reaches["tin spear"] > reaches["tin twins"] + 25, "every hero's cut hits as far as what he holds is seen, a spear farther than two short blades %s %s" % [off, reaches])


func _heroes() -> void:
	for look: String in limits.all.heroes:
		await _choose({"hero": {"look": look, "main": "own", "second": "own"}})
		var art := SprSheet.open("res://art/hero")
		check(GameBout.CLIPS.values().all(func(c: String) -> bool: return art.has(c)) and art.has("throw") and art.has("win") and ["row_1", "row_2", "row_3", "row_4", "row_5", "thrust", "pass", "repel_a", "repel_b", "clash", "recoil", "sway_under", "sway_over", "sway_aside", "stagger", "hurt_great"].all(func(c: String) -> bool: return art.has(c)), "%s can do a whole row, repel, sway, stagger, throw, fall and win" % look)
