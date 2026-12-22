extends TestKit
## Heroes on sheets from before start, turn, skid, apex, land_hard and dash_end had names: they ask for none of them, and whatever
## they do, all that is read by the name of a clip (picture, its time, points, front arm, way of the blade) comes from one and the same.


func run() -> void:
	var art := SprSheet.open("res://games/blade/art/sael")
	check(art.region("slash_99", "loop", 0.0) == art.region(art.clips.keys()[0], "loop", 0.0), "a name nobody knows still shows the first clip")
	for hero: ActHero in [BlaHero.new(), CasHero.new()]:
		var who: String = hero.get_script().get_global_name()
		check(hero.shows("run") and not ActClips.LATER.any(hero.shows), "%s asks for no picture that is not in the sheet" % who)
		var names := ["start", "turn", "skid", "dash_end", "apex", "land_hard", "hurt", "slash_99"].map(hero.picture_of)
		check(names == ["run", "run", "run", "run", "fall", "land", "hit_mid", "slash_99"], "%s has an old picture for each new name: %s" % [who, names])
		hero.free()
	await _as_a_whole()


## A sheet of four clips, where every number says from which clip and picture it is, and a hero who does all he can. Body from one clip,
## hand, blade and front arm from another: that is an arm that flies beside the hero.
func _as_a_whole() -> void:
	const HAS: Array[String] = ["idle", "run", "jump", "cut"]
	var json := {"clips": {}, "over": {}, "points": {}, "times": {}, "ways": {}, "strides": {"run": 40.0}, "steps": {"idle": {"loop": 96}}}
	for i in HAS.size():
		json.clips[HAS[i]] = {"loop": range(4).map(func(n: int) -> Array: return [i * 8 + n, 0, 1, 1, 0, 0])}
		json.over[HAS[i]] = {"loop": range(4).map(func(n: int) -> Array: return [i * 8 + n, 1, 1, 1, 0, 0])}
		json.points[HAS[i]] = {"loop": range(4).map(func(n: int) -> Dictionary: return {"hand": [i * 8 + n, -9]})}
		json.times[HAS[i]] = {"loop": [0.0, 0.1 + i * 0.1, 0.5 + i * 0.1, 0.9]}
		json.ways[HAS[i]] = [[-1.0, 9, 0, i * 8, 0], [1.0, 0, 9, i * 8, 0]]
	SprBake.save({"image": Image.create_empty(32, 2, false, Image.FORMAT_RGBA8), "json": json}, "user://stand_in")
	var art := SprSheet.open("user://stand_in")
	var front := Sprite2D.new()
	# what is read -> [method, number of the picture it comes from]
	var asks := {
		"picture": ["numbers", func(s: Dictionary) -> int: return art.numbers(s.clip, s.phase, s.t)[0]],
		"front arm": ["show_over", func(s: Dictionary) -> int: return int(front.region_rect.position.x) if art.call("show_over", front, s.clip, s.phase, s.t) else -1],
		"hand": ["points", func(s: Dictionary) -> int: return art.call("points", s.clip, s.phase, s.t).hand.x],
	}
	for what: String in asks.keys():
		if not art.has_method(asks[what][0]):
			print("NOT CHECKED: %s, this SprSheet has no %s()" % [what, asks[what][0]])
			asks.erase(what)
	var map := ActMap.make([".".repeat(40), ".".repeat(40), ".".repeat(40), ".".repeat(40), ".".repeat(40), ".".repeat(40), "#".repeat(40)])
	var hero := ActHero.new()
	hero.wears(art)
	hero.control = func() -> int:
		var step := Engine.get_physics_frames() % 300
		for press: Array in [[20, ActInput.RIGHT], [40, ActInput.LEFT], [50, 0], [80, ActInput.JUMP], [110, 0], [114, ActInput.DASH], [150, 0], [153, ActInput.ATTACK], [190, 0], [193, ActInput.UP | ActInput.ATTACK]]:
			if step < press[0]:
				return press[1]
		return 0
	root.add_child(map)
	root.add_child(hero)
	hero.place(Vector2(300, 96))
	var bad: Array[String] = []
	var seen := {}
	for i in 300:
		await frames(1)
		await process_frame
		if i == 250:
			hero.take({"damage": 1})
		var s := hero.state()
		seen["%s %s" % [hero.st, s.clip]] = true
		var clip := HAS.find(s.clip)
		var from: Array = asks.values().map(func(ask: Array) -> int: return ask[1].call(s))
		if clip < 0 or from.min() != from.max() or from[0] / 8 != clip or int(art.blade(s.clip, s.t)[1].x) / 8 != clip:
			bad.append("step %d %s %s: %s" % [i, hero.st, s.clip, from])
	check(bad.is_empty(), "%s and the blade come from one clip in every step %s" % [", ".join(asks.keys()), bad.slice(0, 3)])
	check(["air jump", "dash run", "attack cut", "hurt idle", "stand run", "stand idle"].all(func(k: String) -> bool: return seen.has(k)), "he did all he can: %s" % [seen.keys()])
	for n: Node in [front, hero, map]:
		n.free()
