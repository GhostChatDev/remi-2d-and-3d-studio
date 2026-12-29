extends TestKit
## The slow motion of the two moments that pay: a blow thrown back and a dash through one in the last moment.


func run() -> void:
	GameStory.on = false
	GameMain.settings_file = "user://test_moment.cfg"
	var game: GameMain = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	game.start()
	var room: GameRoom = game.room
	var held := [0]
	room.hero.control = func() -> int: return held[0]
	await frames(30)
	for what: String in ["repel", "perfect"]:
		if what == "repel":
			room.hero.parried.emit(room.boss)
		else:
			held[0] = ActInput.DASH | ActInput.RIGHT
			for i in 6:
				await physics_frame
				if room.hero.st == "dash":
					break
			held[0] = 0
			room.hero.take({"damage": 3, "dir": -1, "from": room.boss, "kind": "blow"})
		check(room.moment.said == what and room.moment.left > 30, "%s: the moment starts" % what)
		var ran := 0
		for i in 30:
			await physics_frame
			ran += int(ActStep.running())
		check(ran <= 14, "%s: in half a second only %d steps of 30 run" % [what, ran])
		await frames(60)
		check(room.moment.left == 0 and ActStep.running(), "%s: and then the time runs on" % what)
