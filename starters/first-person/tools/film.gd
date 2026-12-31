extends SceneTree
## Pictures of the game for whoever can not play it: a mind plays your soldier, and now and then a picture is taken. Needs a screen (server: xvfb-run -a in front).
##   godot --fixed-fps 60 -s tools/film.gd                    -> shots/0_title.png ... ; seed=7 another match; gun=heron this gun from the start
## Frames are drawn only for the pictures (render_loop_enabled): that needs --fixed-fps, or the time runs away.
var said: Dictionary = {"seed": "3", "gun": "kestrel"}
var n: int = 0


func _initialize() -> void:
	for word in OS.get_cmdline_user_args():
		said[word.get_slice("=", 0)] = word.get_slice("=", 1)
	_go.call_deferred()


func _shot(what: String, quick: int = 3) -> void:
	RenderingServer.render_loop_enabled = true
	for i in quick:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://shots/%d_%s.png" % [n, what])
	n += 1
	RenderingServer.render_loop_enabled = false


func _go() -> void:
	DirAccess.make_dir_absolute("res://shots")
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	seed(said.seed.to_int())
	var g: GameMain = load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g._dice.seed = said.seed.to_int()
	RenderingServer.render_loop_enabled = false
	for i in 50:
		await physics_frame
	await _shot("title")
	g.start("raider")
	for i in 40:
		await physics_frame
	await _shot("shop")
	var mind := GameMind.new(GameMain.you, 99)
	mind.plan("a")
	for s: GameSoldier in g.minds:
		if s.side == "raider":
			g.minds[s].plan("a")
	GameMain.you.give(said.gun)
	g.player.shop = false
	var look := [0]
	g.player.control = func() -> Dictionary:
		mind.think(1.0 / 60.0)
		return {}
	GameMain.you.shot.connect(func(_a: String, _b: Vector3, _c: Array) -> void: look[0] += 1)
	var seen := {}
	for i in 60 * 90:
		await physics_frame
		var t: float = i / 60.0
		if t > 7.6 and not seen.has("run"):
			seen["run"] = true
			await _shot("run")
		elif t > 11.0 and not seen.has("run2"):
			seen["run2"] = true
			await _shot("run2")
		elif look[0] > 0 and not seen.has("fire"):
			seen["fire"] = true
			await _shot("fire", 1)
		elif look[0] > 5 and not seen.has("fire2"):
			seen["fire2"] = true
			await _shot("fire2", 1)
		elif g.minds.keys().any(func(s: GameSoldier) -> bool: return s.side == "warden" and s.alive() and mind.foe == s and s.global_position.distance_to(GameMain.you.global_position) < 11.0) and not seen.has("near"):
			seen["near"] = true
			await _shot("near", 1)
		elif GameMain.you.busy > 1.0 and not seen.has("plant"):
			seen["plant"] = true
			await _shot("plant")
		elif GameMain.charge.state == "set" and GameMain.charge.left < 27.0 and not seen.has("set"):
			seen["set"] = true
			await _shot("set")
		elif g.mode == "over" and g._t > 0.6:
			await _shot("over")
			break
	quit()
