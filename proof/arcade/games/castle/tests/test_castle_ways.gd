extends TestKit
## The arrow to the next goal must lead there: from every room, through the doors that the hero can really reach.


func run() -> void:
	var h := CasHouse.new()
	_fresh(h)
	_house(h)
	_turning()
	_seen(h)
	await _play()


## ways.txt is what the real jumps say.
func _fresh(h: CasHouse) -> void:
	var now: Array[String] = []
	for r: CasRooms.Room in h.rooms.values():
		now.append_array(CasRoute.measure(r))
	check(now.size() > 150 and "\n".join(now) + "\n" == FileAccess.get_file_as_string(CasRoute.FILE), "data/ways.txt fits the rooms and the jumps (%d ways); if not: tools/make_ways.gd" % now.size())


## Follows the arrow from each door of each room one can be in, for all eight goals.
func _house(h: CasHouse) -> void:
	var walks := 0
	var other_side := 0
	var bad: Array[String] = []
	for g: Array in CasHouse.WAY:
		var goal := h.goal()
		var sk := h.skills()
		for start in _been(h, sk):
			var at: Array = start.split(" ")
			var first := CasRoute.next(h.rooms, h.grid, at[0], at[1], goal.room, goal.sign, sk)
			if first.is_empty():
				bad.append("%s: no way from %s" % [goal.text, start])
				continue
			walks += 1
			var left: int = first.rooms
			if left > 0:
				var to: CasRooms.Room = h.rooms[goal.room]
				var r: CasRooms.Room = h.rooms[at[0]]
				other_side += 1 if signf((to.at.x + to.size.x * 0.5) - (r.at.x + r.size.x * 0.5)) != first.side else 0
			while left > 0:
				var way := CasRoute.next(h.rooms, h.grid, at[0], at[1], goal.room, goal.sign, sk)
				if way.get("rooms", -1) != left or not CasRoute._open(at[0], at[1], CasRoute.door(way.side, way.k), sk):
					bad.append("%s: from %s the arrow does not come nearer in %s" % [goal.text, start, at])
					break
				var to := CasRooms.behind(h.rooms, h.grid, h.rooms[at[0]], way.side, way.k)
				at = [to.id, CasRoute.door(-way.side, to.k)]
				left -= 1
			if left == 0 and at[0] != goal.room:
				bad.append("%s: from %s one ends in %s" % [goal.text, start, at[0]])
		(h.d.beaten if g[2] == "lord" else h.d.abilities).append(g[1])
	check(bad.is_empty() and walks > 300, "%d walks along the arrow all end at the goal %s" % [walks, bad.slice(0, 5)])
	check(other_side > 30, "in %d of them an arrow straight at the room would point to the wrong side" % other_side)


## Every "room door" in which one can stand with these skills.
func _been(h: CasHouse, sk: int) -> Array[String]:
	var out: Array[String] = ["h1 P"]
	var i := 0
	while i < out.size():
		var at := out[i].split(" ")
		i += 1
		for d in CasRoute.doors(h.rooms[at[0]]):
			if CasRoute._open(at[0], at[1], d, sk):
				var to := CasRooms.behind(h.rooms, h.grid, h.rooms[at[0]], -1 if d[0] == "L" else 1, int(d.substr(1)))
				var key := "%s %s" % [to.id, CasRoute.door(1 if d[0] == "L" else -1, to.k)]
				if key not in out:
					out.append(key)
	return out


func _turning() -> void:
	var bad: Array[String] = []
	var n := 0
	for seed_ in 12:
		for floor_i in 3:
			var plan := CasPlan.make(seed_, floor_i, CasTurn.begin(seed_, 0, CasTurn.meta_from({})).pool())
			for id: String in plan.rooms:
				var at := id
				var left := 99
				while at != plan.first("lord") and left > 0:
					var way := CasRoute.next(plan.rooms, plan.grid, at, "P", plan.first("lord"), "B", -1)
					if way.is_empty() or way.rooms >= left:
						bad.append("%d/%d %s" % [seed_, floor_i, id])
						break
					left = way.rooms
					at = CasRooms.behind(plan.rooms, plan.grid, plan.rooms[at], way.side, way.k).id
				n += 1
	check(bad.is_empty() and n > 300, "the Turning House: %d walks to the lord %s" % [n, bad.slice(0, 4)])


## In the game itself: the reviewer's case. From the Kitchen Shaft the Doorman lies to the right, but the way begins on the left.
func _play() -> void:
	CasSave.path = "user://test_castle_ways.json"
	CasSave.forget()
	var g: CasGame = load("res://games/castle/main.tscn").instantiate()
	root.add_child(g)
	await frames(3)
	g.title.free()
	g.title = null
	g.menu = null
	var p := CasPlayHouse.new()
	g.play = p
	p.begin(g, {})
	check(p.way() == {"side": 1, "k": 0, "rooms": 4}, "from the first room to the right: %s" % [p.way()])
	p.enter("c1", -1, 0)
	var way := p.way()
	check(way.side == -1 and way.k == 0, "from the Kitchen Shaft back to the left: %s" % [way])
	check(CasHud.arrow(way, 0) == "←" and CasHud.arrow({"side": 1, "k": 2, "rooms": 3}, 0) == "↓→" and CasHud.arrow({"side": -1, "k": 0, "rooms": 3}, 2) == "↑←", "the arrow names the side, and the floor when it is another one")
	check(CasHud.arrow({"rooms": 0}, 0) == "" and CasHud.arrow({}, 0) == "", "no arrow in the room itself, and none when there is no way yet")
	p.enter("h7", -1, 0)
	check(p.way() == {"rooms": 0}, "the Doorman is here")
	p.h.d.beaten.append("doorman")
	check(p.way().side == 1, "and then on to the right: %s" % [p.way()])
	g.queue_free()
	await frames(2)


## Brown foes stood before brown walls in the kitchens. Now the wall has another colour than anyone who walks there, and a
## name of a place lies on a dark ribbon that is wider than the name.
func _seen(h: CasHouse) -> void:
	var wall := _tone(load("res://games/castle/art/cellar_back.png"), Rect2i(0, 180, 640, 180))
	var near := {}
	for r: CasRooms.Room in h.rooms.values():
		for sign: String in CasFoes.LETTERS:
			if r.zone == "cellar" and not r.find(sign).is_empty():
				var art := SprSheet.open("res://games/castle/art/" + CasFoes.LETTERS[sign]).texture
				near[CasFoes.LETTERS[sign]] = roundi(rad_to_deg(_tone(art, Rect2i(Vector2i.ZERO, art.get_size())).angle_to(wall)))
	check(near.size() >= 6 and near.values().min() >= 60, "the colour of the kitchen wall is far from all who walk there (degrees): %s" % [near])
	var bad: Array[String] = []
	for name: String in CasWords.ZONES.values() + CasWords.FLOORS:
		var w := SprFont.measure(name).x
		var r := CasHud.ribbon(w)[0]
		if not r.encloses(Rect2(160 - w * 0.5 - 32, 51, w + 64, 10)) or r.position.x < 14:
			bad.append(name)
	check(bad.is_empty(), "every name of a place lies on its ribbon %s" % [bad])


## The mean colour without its grey.
func _tone(tex: Texture2D, part: Rect2i) -> Vector3:
	var image := tex.get_image()
	var sum := Vector3.ZERO
	for y in range(part.position.y, part.end.y, 3):
		for x in range(part.position.x, part.end.x, 3):
			var c := image.get_pixel(x, y)
			if c.a > 0.5:
				sum += Vector3(c.r, c.g, c.b)
	return sum - Vector3.ONE * (sum.x + sum.y + sum.z) / 3.0
