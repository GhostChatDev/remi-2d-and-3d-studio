extends TestKit
## The cries of beasts and the shouts of fighters: each its own, and never the same twice in a row.


class Doll extends Node2D:
	signal moved(what: String, how: Dictionary)


func run() -> void:
	_cry()
	await _shout()


func _cry() -> void:
	check(SndCry.render("mossback") == SndCry.render("mossback"), "a beast always cries the same")
	check(SndCry.render("mossback") != SndCry.render("mire queen"), "and no other cries like it")
	var small := SndEar.facts(SndCry.render("tin rat"), SndCry.RATE)
	var great := SndEar.facts(SndCry.render("ash drake"), SndCry.RATE)
	check(small.centre > great.centre * 2.0 and great.length > small.length * 1.5, "a rat squeaks, a drake roars long: %.0f and %.0f Hz" % [small.centre, great.centre])
	check(great.phone > 0.35, "a roar is heard on a phone too: %.2f" % great.phone)
	check(SndCry.nature("pirate").kind != "chatter" or SndCry.nature("pirate").size < 1.9, "a pirate is no rat")
	var called := SndCry.render("ash drake", "call")
	check(SndCry.render("ash drake", "hurt").size() < called.size() and SndCry.render("ash drake", "die").size() > called.size(), "struck: short; the last cry: long")


func _shout() -> void:
	var twice: Array[String] = []
	for voice: String in ["mara", "ogre"]:
		var had := SndShout.voices(voice)
		check(["light", "heavy", "hurt", "hurt_big", "die"].all(func(k: String) -> bool: return had.has(k) and had[k].size() >= 2), "%s has two and more of each shout: %s" % [voice, had.keys()])
		SndShout.history.clear()
		for i in 24:
			SndShout.shout(["light", "heavy", "hurt"][i % 3], voice)
		for kind: String in ["light", "heavy", "hurt"]:
			var takes := SndShout.history.filter(func(h: Dictionary) -> bool: return h.kind == kind).map(func(h: Dictionary) -> int: return h.take)
			for i in range(1, takes.size()):
				if takes[i] == takes[i - 1]:
					twice.append("%s %s %d" % [voice, kind, takes[i]])
	check(twice.is_empty(), "the same shout never comes twice in a row %s" % [twice])
	check(SndShout.voices("nobody").size() >= 5, "without recordings a throat by maths shouts")
	var hero := Doll.new()
	root.add_child(hero)
	SndShout.listen(hero, "mara")
	SndShout.history.clear()
	hero.moved.emit("swing", {"weight": 4})
	hero.moved.emit("hurt", {"weight": 1})
	check(SndShout.history.map(func(h: Dictionary) -> String: return h.kind) == ["heavy", "hurt"], "a hard blow, a shout; struck in the middle of it, a cry: %s" % [SndShout.history])
	hero.moved.emit("swing", {"weight": 4})
	check(SndShout.history.size() == 2, "nobody shouts twice in a quarter of a second")
	await frames(20)
	hero.moved.emit("die", {})
	check(SndShout.history[-1].kind == "die", "and the last one")
	var light := 0
	for i in 60:
		await frames(17)
		SndShout.history.clear()
		hero.moved.emit("swing", {"weight": 1})
		light += SndShout.history.size()
	check(light > 8 and light < 36, "most light blows are silent work: %d shouts in 60" % light)
	hero.queue_free()
