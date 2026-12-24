extends TestKit
## The rules without a picture: levels, gear, the librarian's loans, percent, endings, saves; and in the Turning House
## how affixes work together without running away.


func run() -> void:
	_house()
	_loan()
	_percent()
	_save()
	_affixes()
	_pains()
	_run()
	_data()
	_goals()
	_decor()


func _house() -> void:
	var h := CasHouse.new()
	h.enter("h1")
	var before := h.harm_out(10, false)
	check(h.harm_out(10, true) > before, "from behind %d becomes %d" % [before, h.harm_out(10, true)])
	for i in 40:
		h.learn(12)
	check(h.d.level >= 7 and h.d.level <= 12, "480 points of experience make level %d" % h.d.level)
	check(h.harm_out(10, false) > before and h.hp_max() > CasHouse.HP, "levels make stronger: %d damage, %d health" % [h.harm_out(10, false), h.hp_max()])
	for i in 4000:
		h.learn(300)
	check(h.d.level == CasHouse.LEVEL_MOST, "levels end at %d" % h.d.level)
	check(h.harm_out(10, true) <= 60, "the strongest blow stays bounded: %d for 10" % h.harm_out(10, true))
	h.d.coat = "brigandine"
	check(h.harm_in(8) == 3 and h.harm_in(2) == 1, "a coat turns damage, but never all of it")


func _loan() -> void:
	var h := CasHouse.new()
	h.enter("h1")
	check(h.borrow(2) and h.d.charm == "ribbon" and not h.borrow(0), "one book at a time")
	check(h.harm_in(10) == 12, "a loan costs: 10 becomes %d" % h.harm_in(10))
	var due: int = h.d.due
	h.enter("h1")
	check(h.d.due == due, "a room you know pays nothing")
	for id: String in ["h2", "h3", "h4", "h5", "h6", "h7"]:
		h.enter(id)
	check(h.d.loan == "" and "ribbon" in h.d.gear and h.harm_in(10) == 10, "%d new rooms later it is yours" % due)
	for id: String in h.rooms:
		h.enter(id)
	check(h.borrow(0), "a book can be borrowed when every room is known")
	for i in CasHouse.LOAN_FOES * 3:
		h.learn(1)
	check(h.d.loan == "", "then beaten foes pay for it")


func _percent() -> void:
	var h := CasHouse.new()
	check(h.percent() == 0, "it begins at 0 %")
	var last := 0
	var steady := true
	for id: String in h.rooms:
		h.enter(id)
		for t in h.things(h.rooms[id]):
			h.take(t)
		if h.rooms[id].opts.has("boss"):
			h.d.beaten.append(h.rooms[id].opts.boss[0])
		steady = steady and h.percent() >= last
		last = h.percent()
	check(steady and h.percent() == 100, "everything found is %d %%" % h.percent())
	check(h.d.abilities.size() == 4 and h.d.beaten.size() == 4 and h.d.names.size() == 3, "4 abilities, 4 lords, 3 names")
	check(h.d.arms.size() == CasArms.ALL.size(), "all %d weapons are somewhere" % h.d.arms.size())
	check(h.ending() == "chair", "names in the pocket are not enough")
	check(h.tell() == 3 and h.ending() == "dawn", "names in the guest book open the other end")


func _save() -> void:
	CasSave.path = "user://castle_test.json"
	CasSave.forget()
	check(CasSave.read().is_empty(), "nothing saved, nothing read")
	var h := CasHouse.new()
	h.enter("h1")
	h.enter("h2")
	for t in h.things(h.rooms["h10"]) + h.things(h.rooms["c9"]):
		h.take(t)
	h.borrow(1)
	h.tell()
	h.learn(33)
	check(CasSave.write({"house": h.to_dict()}), "written")
	var g := CasHouse.new()
	check(g.from_dict(CasSave.read().house), "read")
	check(JSON.stringify(g.to_dict()) == JSON.stringify(h.to_dict()), "the same after saving and reading")
	check(g.percent() == h.percent() and g.ending() == h.ending(), "and it plays the same")
	h.enter("h3")
	CasSave.write({"house": h.to_dict()})
	var f := FileAccess.open(CasSave.path, FileAccess.WRITE)
	f.store_string("{\"check\": \"x\", \"body\": \"{}\"}")
	f.close()
	var old: Dictionary = CasSave.read()
	check(not old.is_empty() and g.from_dict(old.house), "a broken file: the copy before it is used")
	check(not CasHouse.new().from_dict({"room": "nowhere"}), "a save from another house is refused")
	CasSave.forget()
	CasSave.path = CasSave.PATH


func _affixes() -> void:
	var all := {"burn": true, "bleed": true, "frozen": true, "behind": true, "whole": true}
	var keys := CasAffix.ALL.keys()
	var most := 0.0
	for a: String in keys:
		for b: String in keys:
			for c: String in keys:
				most = maxf(most, CasAffix.times([a, b, c], all))
	check(most > 2.0 and most <= CasAffix.ROOF, "the best three natures together do %.2f times the damage" % most)
	check(CasAffix.times(["oilfed"], {"burn": true}) == 1.5 and CasAffix.times(["oilfed"], {}) == 1.0, "oil-fed needs a fire")
	check(is_equal_approx(CasAffix.times(["oilfed", "butcher"], {"burn": true, "bleed": true}), 2.0), "shares are added, not multiplied")
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var wrong := 0
	for i in 500:
		var item := CasAffix.roll(dice, ["blade"], i % 3, 1)
		var once := {}
		for x: String in item.affixes:
			once[x] = true
		if once.size() != item.affixes.size() or item.affixes.is_empty() or item.affixes.size() > 3:
			wrong += 1
	check(wrong == 0, "500 rolled things have 1 to 3 different natures")


func _pains() -> void:
	var foe := CasFoes.make("plate")
	root.add_child(foe)
	var p := CasPains.new(foe)
	for i in 40:
		p.put("burn", 10.0)
		p.put("bleed", 10.0)
	check(p.rate() <= 10.0 * CasAffix.DOT_ROOF and p.rate() > 0.0, "fire and cuts of a blow of 10 take %.1f a second" % p.rate())
	var before := foe.hp
	for i in 60:
		p.step()
	check(before - foe.hp in [14, 15], "in a second it lost %d" % (before - foe.hp))
	for i in 3:
		p.put("chill", 1.0)
	check(p.frozen == CasPains.FROZEN_STEPS and p.state(foe.facing).frozen, "the third cold hit freezes")
	p.step()
	check(not foe.is_physics_processing(), "who is frozen does nothing")
	for i in CasPains.FROZEN_STEPS:
		p.step()
	check(foe.is_physics_processing(), "and then goes on")
	check(p.state(foe.facing).behind and not p.state(-foe.facing).behind, "a blow in the way it looks comes from behind")
	foe.free()


func _run() -> void:
	var meta := CasTurn.fresh_meta()
	var t := CasTurn.begin(5, 1, meta)
	check(not "chime" in t.pool().arms, "the thirteenth chime is not there at first")
	t.cinders = 50
	check(t.buy(4) and t.cinders == 5 and "chime" in t.pool().arms and not t.buy(4), "cinders open it, for good and once")
	check(CasTurn.begin(6, 1, meta).has("chime"), "the next run still has it")
	var old := t.wield({"id": "rope", "affixes": ["searing"], "level": 1}, false)
	check(old.is_empty() and t.arms[1].id == "rope", "the second arm goes into the free hand")
	old = t.wield({"id": "knife", "affixes": [], "level": 2}, false)
	check(old.id == "rope" or old.id == "blade", "then one lies down for the other: %s" % old.id)
	for i in 30:
		t.read_scroll("might")
	check(t.share(0) == 1.0 + 0.15 * 30 and t.share(2) == 1.0, "might is for arms, wit for skills")
	t.hp = 10
	check(t.drink() > 0 and t.flasks == CasTurn.STEPS[1].flasks - 1, "a flask heals")
	var last := 0.0
	for i in CasTurn.STEPS.size():
		var s := CasTurn.begin(5, i, meta)
		check(s.foe_health() * s.foe_harm() > last, "%s is harder than the step before (%.2f)" % [CasTurn.STEPS[i].title, s.foe_health() * s.foe_harm()])
		last = s.foe_health() * s.foe_harm()
	t.steps = 5000
	t.finish(true)
	check(meta.wins == 1 and meta.best == 1 and meta.best_steps == 5000, "a win is written down")
	t.steps = 9000
	t.finish(true)
	check(meta.best_steps == 5000, "a slower one does not replace it")


func _data() -> void:
	ActPattern.extra["brood"] = CasFoes.brood
	check(CasFoes.ALL.size() >= 10 and CasFoes.LORDS.size() == 4, "%d foes and %d lords" % [CasFoes.ALL.size(), CasFoes.LORDS.size()])
	for id: String in CasFoes.ALL:
		var wrong := ActPattern.problems(CasFoes.ALL[id].pattern)
		check(wrong.is_empty() and SprSheet.open("res://games/castle/art/" + id).has("walk"), "%s has a picture and an honest warning %s" % [id, wrong])
	for id: String in CasFoes.LORDS:
		var wrong := ActBoss.problems(CasFoes.LORDS[id])
		check(wrong.is_empty() and SprSheet.open("res://games/castle/art/" + id).has("walk"), "%s: %s" % [id, wrong])
	for which: String in ["hunter", "runner"]:
		var h := CasHero.new()
		h.learn(which)
		var wrong := h.feel.problems().filter(func(w: String) -> bool: return not w.begins_with("throw:"))   # the empty hand hits nobody
		check(wrong.is_empty(), "%s: arms fit together %s" % [which, wrong])
		h.free()
	for id: String in CasArms.ALL:
		check(not CasProps.ICONS.get(id, []).is_empty(), "%s has a picture" % id)


## There is always a next goal, it always lies in a room of the house, and it moves on only when the thing is done.
func _goals() -> void:
	var h := CasHouse.new()
	var told: Array[String] = []
	var good := true
	for g: Array in CasHouse.WAY:
		var next := h.goal()
		good = good and next.room == g[0] and h.rooms.has(next.room)
		var r: CasRooms.Room = h.rooms[g[0]]
		good = good and g[1] in (r.list("boss") if g[2] == "lord" else r.list("ability"))
		told.append(next.text)
		(h.d.beaten if g[2] == "lord" else h.d.abilities).append(g[1])
	check(good and told.size() == 8 and h.goal().is_empty(), "eight goals, each in the room that holds it: %s" % [told])
	var t := CasTurn.begin(61, 0, CasTurn.meta_from({}))
	var p := CasPlayTurn.new()
	p.t = t
	var first: Dictionary = p.goal()
	t.key = true
	var then: Dictionary = p.goal()
	t.key = false
	t.gone["lock"] = true
	var last: Dictionary = p.goal()
	check(first.room == "" and t.plan.rooms[then.room].zone == "ante" and t.plan.rooms[last.room].zone == "lord", "in the turning house: %s, %s, %s" % [first.text, then.text, last.text])


## What stands behind the play: on stone, never behind something one can use, the same each time, and not the same everywhere.
func _decor() -> void:
	var h := CasHouse.new()
	var looks := {}
	var n := 0
	var bad: Array[String] = []
	for r: CasRooms.Room in h.rooms.values():
		var list := CasDecor.plan(r, r.zone)
		if str(list) != str(CasDecor.plan(r, r.zone)):
			bad.append(r.id + " changes")
		for d in list:
			n += 1
			var cell := Vector2i(int(d.at.x) / 16, int(d.at.y) / 16)
			if r.lines[cell.y][cell.x] != "#" or r.lines[cell.y - 1][cell.x] == "#":
				bad.append("%s %s hangs in the air" % [r.id, d.kind])
			for s: String in ["s", "w", "l", "c", "i", "a"]:
				for at in r.find(s):
					if at.y < cell.y and at.y > cell.y - 5 and absi(at.x - cell.x) < 3:
						bad.append("%s %s behind %s" % [r.id, d.kind, s])
		var scene := CasScene.make(r.zone, 1, true, r.id + r.name)
		looks["%s %s %s" % [r.zone, scene.shift, scene.tint]] = true
		scene.free()
	check(bad.is_empty() and n >= h.rooms.size(), "%d old things in %d rooms stand well %s" % [n, h.rooms.size(), bad.slice(0, 4)])
	check(looks.size() >= 28, "%d different walls in %d rooms" % [looks.size(), h.rooms.size()])
