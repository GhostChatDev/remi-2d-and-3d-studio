extends TestKit
## 1,000 seeds of the Turning House: each floor can be finished, no two are the same, and the same seed gives the same house.

const SEEDS: int = 1000


func run() -> void:
	var meta := CasTurn.fresh_meta()
	var pool := {"arms": ["blade", "knife", "rope"], "thrown": ["taper", "oil", "halo", "guard", "thorn"]}
	var marks := {}
	var bad: Array = []
	var many := 0
	var tries := 0
	var used := {}
	var fewest := 99
	for s in SEEDS:
		var floor_i := s % 3
		var p := CasPlan.make(s * 7919 + 13, floor_i, pool, 0.2 * (s % 3))
		if p == null:
			bad.append(s)
			continue
		var wrong := p.check()
		if not wrong.is_empty():
			bad.append([s, wrong])
		tries = maxi(tries, p.tries)
		marks[p.mark()] = true
		many += p.rooms.size()
		fewest = mini(fewest, p.rooms.size())
		for id: String in p.rooms:
			used[id.get_slice("_", 0)] = true
	check(bad.is_empty(), "%d seeds can be finished %s" % [SEEDS, bad.slice(0, 3)])
	check(marks.size() == SEEDS, "%d of %d floors are different" % [marks.size(), SEEDS])
	check(used.size() == CasPlan.templates().size(), "%d of %d hand-made rooms come up" % [used.size(), CasPlan.templates().size()])
	check(fewest >= 10, "a floor has %.1f rooms on average, never fewer than %d; at most %d tries" % [many / float(SEEDS), fewest, tries])
	var a := CasPlan.make(4242, 1, pool)
	var b := CasPlan.make(4242, 1, pool)
	check(a.mark() == b.mark(), "the same seed gives the same floor")
	check(a.mark() != CasPlan.make(4243, 1, pool).mark(), "the next seed gives another")
	# The check itself must see a floor that can not be finished.
	a.rooms.erase(a.first("key"))
	check(not a.check().is_empty(), "a floor without its key is refused")
	var c := CasPlan.make(4242, 1, pool)
	(c.rooms[c.first("key")] as CasRooms.Room).at += Vector2i(40, 0)
	c.grid = CasRooms.cells(c.rooms)
	check(not c.check().is_empty(), "a floor with a key room out of reach is refused")
	check(CasTurn.seed_of("1234") == 1234 and CasTurn.seed_of("candle") == CasTurn.seed_of(" CANDLE ") and CasTurn.seed_of("candle") != CasTurn.seed_of("wax"), "seeds can be numbers or words")
	var t := CasTurn.begin(77, 1, meta)
	check(t.plan.mark() == CasTurn.begin(77, 1, meta).plan.mark(), "a run with the same seed starts in the same house")
