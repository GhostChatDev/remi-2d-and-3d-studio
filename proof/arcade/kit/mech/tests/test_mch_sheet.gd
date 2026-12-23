extends TestKit
## The sheets of the machines: every state has another outline, they fit their data, faults are told in words.

const TWO: Array[String] = ["kettle_crab", "lantern_toad"]


func run() -> void:
	for id in TWO:
		_states(id)
	_marks()
	_large()
	_like_the_game()
	_boss()
	_melts()
	_holes()
	_faults()


## A torn plate is a hole with a bent edge, not a hedgehog; and a large hole shows two or three thick ribs, not a fence.
func _holes() -> void:
	for k: float in [1.0, 4.0]:
		var im := Image.create_empty(int(120 * k), int(70 * k), false, Image.FORMAT_RGBA8)
		im.fill_rect(Rect2i(int(15 * k), int(15 * k), int(90 * k), int(40 * k)), Color.hex(0x6c6494ff))
		var middle := Vector2(60, 35) * k
		var torn := im.duplicate() as Image
		MchWound.tear(torn, middle, MchWound.places(im, middle, 7, 9, null, int(k)), _ramps(), 0.0, false, int(k))
		var out := 0
		var far := 0
		for y in im.get_height():
			for x in im.get_width():
				if torn.get_pixel(x, y).a > 0.0 and im.get_pixel(x, y).a == 0.0:
					out += 1
					far = maxi(far, maxi(maxi(int(15 * k) - x, x - int(105 * k) + 1), maxi(int(15 * k) - y, y - int(55 * k) + 1)))
		check(far <= 6 * k and out < 0.012 * 3600.0 * k * k, "%d times as large: bent plates stand out %d px, %d px in all" % [k, far, out])
	var plate := Image.create_empty(260, 160, false, Image.FORMAT_RGBA8)
	plate.fill_rect(Rect2i(10, 40, 240, 110), Color.hex(0x6c6494ff))
	for i in 5:
		var torn := plate.duplicate() as Image
		var one: Array[Vector3] = [Vector3(i * 3, -40, 32)]
		MchWound.tear(torn, Vector2(130, 80), one, _ramps(), 0.0, false, 1)
		var most := 0
		for y in range(41, 60):
			var ribs := 0
			for x in range(70, 190):
				ribs += int(torn.get_pixel(x, y).a > 0.0 and torn.get_pixel(x - 1, y).a == 0.0)
			most = maxi(most, ribs)
		check(most <= 5, "a hole of 64 px shows %d ribs side by side at most" % most)


static func _ramps() -> Array:
	return [PackedInt32Array(["1a1a2e", "3e3a5e", "6c6494", "a49cc8", "e4dcf4"].map(func(c: String) -> int: return Color(c).to_abgr32()))]


func _states(id: String) -> void:
	var data := MchMachine.read("res://kit/mech/machines/%s.json" % id)
	check(MchFaults.of(data).is_empty(), "%s has no fault" % id)
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://kit/mech/machines/%s_sheet.json" % id))
	check(j.made == MchSheet.mark(data), "%s: its sheet was baked from these numbers. If not: kit/mech/tools/mech.gd -- machine=res://kit/mech/machines/%s.json" % [id, id])
	var s := MchSheet.of(data)
	var least := 1.0
	for i: int in data.states.size() + 1:
		var other := MchWound.changed(s.whole(data, i), s.whole(data, i + 1))
		least = minf(least, other)
		print("  %s: state %d to %d changes %.1f %% of the outline" % [id, i, i + 1, other * 100.0])
	check(least > 0.06, "%s: every state changes its outline, by %.1f %% at least" % [id, least * 100.0])
	check(MchFaults.dull(data, s).is_empty(), "%s: no state a player would miss" % id)
	var gun: String = data.parts.filter(func(p: Dictionary) -> bool: return p.has("aims"))[0].id
	var off := MchWound.changed(s.whole(data, 0), s.whole(data, 0, [gun]))
	check(off > 0.04, "%s: without its %s it is another one, %.1f %%" % [id, gun, off * 100.0])


## Tuning a machine needs no new sheet, a new line in its drawing does.
func _marks() -> void:
	var data := MchMachine.read("res://kit/mech/machines/kettle_crab.json")
	var was := MchSheet.mark(data)
	data.parts[2].hp = 90
	data.states[0].below = 0.5
	var now := MchSheet.new()
	now.paint(data)
	check(JSON.stringify(JSON.parse_string(JSON.stringify(now.pictures))) == JSON.stringify(MchSheet.of(MchMachine.read("res://kit/mech/machines/kettle_crab.json")).pictures), "the painter paints today what lies there baked. If not: bake both machines again")
	check(MchSheet.mark(data) == was, "stronger, it keeps its sheet")
	data.parts[2].shape[0][2][2] = 14
	check(MchSheet.mark(data) != was, "drawn in another way, it needs a new one")


## Painted three times as large, for a painted game, the smoke still comes out of its wounds.
func _large() -> void:
	var small := {"name": "box", "ramps": [["#1d1330", "#5a4038", "#a87c58", "#e0c89c"]], "states": [{"below": 0.5, "dents": 3}],
		"parts": [{"id": "hull", "hp": 5, "shape": [["poly", 0, [-20, -4, 20, -4, 16, -26, -16, -26]]]}]}
	var s := MchSheet.new()
	s.paint(small, 3.0)
	var box: Rect2 = s.look("hull", "0").box
	check(absf(box.size.x - 120.0) < 8.0, "three times as large: %d px" % int(box.size.x))
	check(s.wounds.all(func(w: Array) -> bool: return Rect2(box.position / 3.0, box.size / 3.0).has_point(Vector2(w[0], w[1]))), "its wounds are on it")


## The picture of the tool shows every part where the game shows it, also a gun on a turret on a tilted hull.
func _like_the_game() -> void:
	var data := _tank(1.0)
	var m := MchMachine.make(data)
	root.add_child(m)
	m.aim("gun", m.position + Vector2(0, -900))
	for state in 2:
		if state == 1:
			m.main.hp = 1.0
			m._state(m.middle())
		m.parts.gun.number = MchSheet.SHOWN
		m.parts.gun.angle = lerpf(-50, 20, MchSheet.SHOWN / (MchSheet.AIMS - 1.0))
		m._bob = 0.0
		m._t = 13                                  # its engine does not lift it now
		m._show()
		var paper := m.sheet.whole(data, state)
		var none := m.sheet.whole(data, state, ["gun"])
		var there := Rect2i()
		for y in paper.get_height():
			for x in paper.get_width():
				if paper.get_pixel(x, y) != none.get_pixel(x, y):
					there = Rect2i(x, y, 1, 1) if not there.has_area() else there.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
		var gun: MchMachine.Part = m.parts.gun
		var look := m.sheet.look("gun", str(gun.condition), MchSheet.SHOWN)
		var game := Rect2(gun.sprite.position + look.middle + look.box.position, look.box.size)
		var tool_ := Rect2(Vector2(there.position) - m.sheet.feet(data), there.size)
		check(tool_.position.distance_to(game.position) < 3.0 and tool_.end.distance_to(game.end) < 3.0, "state %d: the gun on the turret is at %s in the tool, at %s in the game" % [state, tool_, game])
	m.free()


static func _tank(k: float) -> Dictionary:
	var of := func(n: Array) -> Array: return n.map(func(v: float) -> float: return v * k)
	return {"name": "tank", "ramps": [["#1a1a2e", "#3e3a5e", "#6c6494", "#a49cc8", "#e4dcf4"], ["#22181c", "#5a3c34", "#96684c", "#cc9c6c", "#f4dca8"]], "parts": [
		{"id": "hull", "hp": 50, "shape": [["poly", 0, of.call([-44, -8, 44, -8, 36, -36, -36, -36])]]},
		{"id": "turret", "on": "hull", "joint": of.call([-8, -36]), "hp": 24, "shape": [["soft", 0, of.call([-16, 2, -14, -16, 14, -16, 16, 2])]]},
		{"id": "gun", "on": "turret", "joint": of.call([14, -9]), "hp": 12, "aims": [-50, 20], "breaks": "hangs", "shape": [["tube", 1, of.call([0, 0, 4, 36, 0, 3]), "mouth"]]}],
		"states": [{"below": 0.66, "dents": 3, "tilt": 12}]}


## Pixel art weaves two colours into a third. Three times as large that is a net, so there it is melted; the small one keeps its few colours.
func _melts() -> void:
	var woven := {}
	var colours := {}
	for k: float in [1.0, 3.0]:
		var s := MchSheet.new()
		s.paint(_tank(1.0), k)
		var px := s.image.get_data().to_int32_array()
		var w := s.image.get_width()
		var there := 0
		var net := 0
		var all := {}
		for i in range(w + 1, px.size() - w - 1):
			if px[i] != 0:
				there += 1
				all[px[i]] = true
				net += int(px[i - 1] != px[i] and px[i - 1] == px[i + 1] and px[i - 1] == px[i - w] and px[i - 1] == px[i + w] and px[i - w - 1] == px[i])
		woven[k] = net * 1000 / there
		colours[k] = all.size()
	check(woven[1.0] > 5 and woven[3.0] == 0, "woven px of a thousand: %s" % woven)
	check(colours[1.0] < 40 and colours[3.0] > 100, "colours: %s" % colours)


## A boss of 350 px is on the paper with all of it, and its sheet is one that a phone can load.
func _boss() -> void:
	var data := _tank(4.0)
	var s := MchSheet.new()
	s.paint(data)
	var im := s.whole(data, 0)
	var used := im.get_used_rect()
	check(used.size.x > 350 and used.position.x > 0 and used.position.y > 0 and used.end.x < im.get_width() and used.end.y < im.get_height(), "a boss stands whole on its paper: %s of %s px" % [used.size, im.get_size()])
	var sheet := s.image.get_size()
	check(sheet.x <= 2048 and sheet.y <= 2048 and maxf(sheet.x, sheet.y) < 2.0 * minf(sheet.x, sheet.y), "its sheet is about as wide as high: %d x %d px" % [sheet.x, sheet.y])
	s.image = Image.create_empty(5000, 8, false, Image.FORMAT_RGBA8)
	check(MchFaults.dull(data, s).any(func(t: String) -> bool: return t.contains("5000 x 8") and t.contains("next:")), "a sheet beyond 4096 px is told")


func _faults() -> void:
	var bad := {"name": "x", "ramps": [["#1d1330", "#5a4038", "#a87c58", "#e0c89c"]], "parts": [
		{"id": "hull", "shape": [["poly", 0, [1, 2, 3]], ["blob", 0, []], ["ball", 4, [0, 0, 5]]]},
		{"id": "gun", "on": "hul", "breaks": "melts", "shape": []}], "states": [{"below": 0.3}, {"below": 0.6}]}
	var told := " / ".join(MchFaults.of(bad))
	for word: String in ["no \"hp\"", "'poly' has 3 numbers", "no stroke 'blob'", "ramp 4", "no such part", "only flies", "\"shape\" is a list", "states go down"]:
		check(told.contains(word), "it tells: %s" % word)
	_slips()
	Engine.print_error_messages = false
	var crate := MchMachine.make(_tank_with(["parts", 2, "aims"], -50))
	Engine.print_error_messages = true
	check(crate.data.name == "crate" and crate.main.hp > 0.0, "a machine with a fault comes as a grey crate, not as a crash")
	crate.free()


## One slip each, as everybody makes them: the fault names the part and what it wants.
func _slips() -> void:
	for slip: Array in [
			[["parts", 2, "aims"], -50, "gun: \"aims\""], [["parts", 2, "aims"], [20, -50], "lowest first"], [["parts", 2, "aims"], ["a", 3], "gun: \"aims\""],
			[["parts", 1, "on"], "gun", "in a ring"], [["wreck"], {"blast": "huge"}, "no blast 'huge'"], [["wreck"], {"burns": "long"}, "\"burns\""], [["wreck"], {"keeps": ["leg"]}, "keeps 'leg'"], [["wreck"], {"keeps": "gun"}, "\"keeps\" is a list"],
			[["parts", 0, "hp"], "50", "hull: \"hp\""], [["parts", 1, "joint"], [3], "turret: \"joint\""], [["parts", 1, "joint"], {"x": 3}, "turret: \"joint\""],
			[["parts", 1, "shape"], [["ball", 0, [0, "0", 9]]], "turret: 'ball'"], [["parts", 1, "shape"], [["ball", 0]], "turret: a stroke is"], [["parts", 1, "shape"], "ball", "turret: \"shape\""],
			[["parts", 1, "shape"], [["ball", -1, [0, 0, 9]]], "ramp -1"], [["parts", 1], "turret", "part 1 is"], [["parts"], {}, "\"parts\""],
			[["states"], [{"below": "half"}], "\"below\""], [["states"], [{"below": 0.5, "dents": "3"}], "\"dents\""], [["states"], 3, "\"states\""],
			[["ride"], {"seat": 5}, "\"seat\""], [["ramps"], [["#112233", 4, "#445566", "#778899"], ["#112233", "#223344", "#445566", "#778899"]], "ramp 0"]]:
		var told := " / ".join(MchFaults.of(_tank_with(slip[0], slip[1])))
		check(told.contains(slip[2]), "%s = %s: %s" % [slip[0], slip[1], told])
	check(MchFaults.of(_tank(1.0)).is_empty() and MchFaults.of(JSON.parse_string(JSON.stringify(_tank(1.0)))).is_empty(), "and nothing is wrong with a good one")


static func _tank_with(way: Array, value: Variant) -> Dictionary:
	var data := _tank(1.0)
	var at: Variant = data
	for word: Variant in way.slice(0, -1):
		at = at[word]
	at[way[-1]] = value
	return data
