extends BlaRun
## What must stay readable: foes before their places, the hero in the last fire and under the name of a stage, the hit counter.
## Also: the settings of the title hold nothing that belongs to a pause, and the last fire leaves no corner to hide in.

const DIM: float = 0.74              # the weakest light BlaStage gives a place


func run() -> void:
	_foes()
	_counter()
	await _settings()
	await _names()
	await _walls()
	await _fire()


## Brightness 0..1 of the middle pixel, of all that are there.
func _middle(image: Image, r: Rect2i) -> float:
	var all: Array[float] = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := image.get_pixel(x, y)
			if c.a > 0.5:
				all.append(c.get_luminance())
	all.sort()
	return all[all.size() / 2]


## Which part of a figure is brighter than that, 0..1. The hero has 0.45; the dark line round a figure is counted too.
func _brighter(image: Image, r: Rect2i, than: float) -> float:
	var all := 0
	var over := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := image.get_pixel(x, y)
			if c.a > 0.5:
				all += 1
				over += int(c.get_luminance() > than)
	return float(over) / all


func _foes() -> void:
	var place := BlaPlace.picture("foundry").get_image()
	place.decompress()
	var far := 0.0                    # the four layers, each where people stand
	for i in 4:
		far = maxf(far, _middle(place, Rect2i(0, i * BlaPlace.HIGH + 70, 320, 90)) * DIM)
	for kind: String in ["husk", "marksman", "gatekeeper", "ram"]:
		var sheet := SprSheet.open("res://games/blade/art/" + kind)
		var image := sheet.texture.get_image()
		image.decompress()
		var light := 0.0
		for step in 4:
			var n := sheet.numbers("walk_f", "loop", step / 4.0)
			light += _brighter(image, Rect2i(n[0], n[1], n[2], n[3]), far + 0.1) / 4.0
		check(light > 0.36, "%s stands out from the foundry: %d%% of it is clearly brighter than the wall (%.2f)" % [kind, light * 100, far])


func _counter() -> void:
	var bad: Array[String] = []
	for hits in range(2, 200):
		for left in [1, 50, BlaRank.GAP - BlaScreens.POP, BlaRank.GAP]:
			var p := BlaScreens.counter_places(hits, left)
			var parts: Array[Rect2] = [p.number, p.letter, p.bar, p.word]
			for i in 4:
				if parts[i].position.y < 12.0 or parts[i].end.x > 320.0:
					bad.append("%d hits: part %d leaves its corner" % [hits, i])
				for k in i:
					if parts[i].intersects(parts[k]):
						bad.append("%d hits, %d left: parts %d and %d cross" % [hits, left, k, i])
	check(bad.is_empty(), "number, letter, bar and word of the counter never cross %s" % [bad.slice(0, 3)])


func _settings() -> void:
	await open("look", {"seen": []})
	for i in 4:
		await frames(12)
		for k in 3:
			await press(ActInput.DOWN)
		await press(ActInput.JUMP)
		await frames(10)
		check(game.mode == BlaGame.Mode.SETTINGS and game.rows().size() == 4, "the title opens a list of four settings")
		for k in i:
			await press(ActInput.DOWN)
		await press(ActInput.JUMP)
		await frames(40)
		check(game.mode == (BlaGame.Mode.TITLE if i == 0 else BlaGame.Mode.SETTINGS) and game.save.data.seen.is_empty(), "'%s' leads nowhere but back" % game.rows()[i])
		if i > 0:
			for k in i:
				await press(ActInput.UP)
			await press(ActInput.JUMP)


func _names() -> void:
	for id: String in BlaStages.ORDER + ["dusk"]:
		game.save.data.seen = ["foundry_0", "spires_0", "garden_0", "dusk_0"]
		game.start_stage(id)
		var over := 0
		for i in 130:
			await physics_frame
			var h := game.stage.hero
			var box := Rect2(h.position - ActWorld.view().position * 1.0 - Vector2(12, 40), Vector2(24, 40))
			over += int(i > 2 and box.intersects(BlaScreens.NAME_BOX))
		check(over == 0, "the name of %s does not lie over her" % id)


func _to_hall(id: String) -> BlaBoss:
	game.save.data.seen = [0, 1, 2].map(func(i: int) -> String: return "%s_%d" % [id, i])      # no talk stops the world
	game.start_stage(id)
	var s := game.stage
	s.hero.god = true
	s.hero.place(Vector2(s.hall.position.x + 90, s.hall.end.y))
	for i in 200:
		if s.boss == null or s.boss.st == "sleep":
			await physics_frame
	return s.boss


func _walls() -> void:
	for id: String in BlaStages.ORDER + ["dusk"]:
		var s := (await _to_hall(id)).arena
		for way: int in [ActInput.RIGHT, ActInput.LEFT]:
			bot.send(way)
			await frames(220)
			var box := game.stage.hero.box()
			var gap := s.end.x - box.end.x if way == ActInput.RIGHT else box.position.x - s.position.x
			check(gap >= 0 and gap < 40, "the hall of %s ends where its warden can reach: she stops %d px before its end" % [id, gap])
		bot.send(0)


func _fire() -> void:
	var b := await _to_hall("dusk")
	var h := game.stage.hero
	var blaze: BlaBlaze = null
	for c in b.get_children():
		if c is BlaBlaze:
			blaze = c
	check(blaze != null and b.z_index + blaze.z_index < h.z_index and b.z_index + blaze.z_index > game.stage.back.z_index, "the wall of fire stands behind her and before the far place")
	var low := 0.0
	for x in 160:
		for t in range(0, 240, 3):
			low = maxf(low, 13.0 * (2.0 * BlaBlaze.tongue(x, t) - 0.75))
	check(low < 20.0, "what burns before her reaches %.0f px, not her face" % low)
	b.hp = int(b.data.hp * 0.3)
	b.take({"damage": 1, "name": "test", "dir": 1, "from": h})
	for i in 900:
		if not (b.st == "attack" and b.pattern.type == "last_light"):
			await physics_frame
	h.god = false
	for sweep in 4:
		for safe: bool in [true, false]:       # first the safe side, then, after the next mark, the other
			if b.st != "attack" or b.pattern.type != "last_light" or (sweep % 2 == 0) == safe:
				continue
			var now := b.t / int(b.pattern.every)
			var r := BlaMoves.burning(b, now)
			var right := r.get_center().x > b.arena.get_center().x
			var x := (b.arena.position.x + 12.0 if right else b.arena.end.x - 12.0) if safe else (r.end.x - 8.0 if right else r.position.x + 8.0)
			h.place(Vector2(x, b.arena.end.y))
			h.hurt.safe = 0
			var before := h.hp
			while b.st == "attack" and b.t / int(b.pattern.every) == now and b.t % int(b.pattern.every) < BlaBlaze.WARN + BlaBlaze.BURN:
				if h.hp < before and b.t % int(b.pattern.every) < BlaBlaze.WARN:
					check(false, "nothing burns before the mark is over")
				await physics_frame
			check((h.hp == before) == safe, "round %d: %s" % [sweep, "the unmarked side is safe" if safe else "the marked side burns up to the wall"])
			h.heal(99)
			while b.st == "attack" and b.t / int(b.pattern.every) == now:
				await physics_frame
