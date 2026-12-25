extends TestKit
## What a fight needs is there before it begins: figures and ground. And no foe or wetness mistakes a deck over water for water.

func run() -> void:
	ActInput.setup()
	for room in ["field", "ditch", "jetties"]:
		var world := Node2D.new()
		root.add_child(world)
		var stage := MapStage.make(world, room, {"hour": 21.0})
		var ground := stage.place.ground
		var names := MapWarm.foes_of(room)
		check(not names.is_empty(), "%s: %s can come" % [room, names])
		var before: int = ground._carry.size()
		for n in names:
			var foe := MapFoe.put(stage.scene, n, stage.stands(3300.0))
			for more in [1, 9, 30, foe.size.x]:
				ground.solid(Rect2i(3300, 0, foe.size.x + more, 40))
		check(ground._carry.size() == before, "%s: nothing has to be reckoned in the fight: %d and %d" % [room, before, ground._carry.size()])
		if room == "jetties":
			var at := stage.floor_at(3400.0)
			check(at.y < 2000.0 and not stage.is_wet(3400.0), "the deck is a floor, and dry: %s" % at)
			check(stage.is_wet(1300.0) or stage.is_wet(1500.0) or stage.is_wet(2300.0), "between the planks is water")
			var wet := MapWet.new()
			wet.stage = stage
			wet.play = MapPlay.new()
			wet.play.safe = stage.stands(420.0)
			wet.play.way = MapWay.new()
			wet.play.way.set("play", wet.play)
			var over := wet.over_there(1590.0)
			check(over.x > 1600.0 and over.x < 2120.0 and not stage.is_wet(over.x), "who falls in again and again is carried to the next plank, not past the fight: %.0f" % over.x)
			wet.play.free()
		world.free()
	check(PntSkin.thrifty == false, "without a picture every step is reckoned")
