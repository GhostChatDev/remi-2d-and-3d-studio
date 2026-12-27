extends SceneTree
# the arts, one after the other: ARM=storm ACTS=weave,lean godot --fixed-fps 60 -s filmA.gd   (drawing is off between the kept steps; needs --fixed-fps)
var A = ActInput
var room; var hero; var foe; var y: float; var n := 0; var act := ""; var seen := 0
var KEYS := {"throw": [[2, 30, 256], [27, 30, 32]], "shove": [[2, 30, 256], [27, 30, 64]], "draw": [[2, 58, 32]], "wheel": [[2, 5, 16], [13, 16, 64]], "ground": [[2, 5, 64]], "sign": [[6, 9, 40], [4, 12, 8]], "fury": [[6, 9, 72], [4, 12, 8]], "rush": [[4, 8, 130], [10, 13, 34]],
	"drop": [[2, 18, 16], [20, 23, 8], [22, 25, 40]], "air": [[2, 9, 16], [10, 13, 32], [22, 25, 32], [34, 37, 32]]}
func _initialize(): _go.call_deferred()
func _press() -> int:
	n += 1
	if act in ["weave", "lean"]:
		var due: int = int(foe.pattern.warn) - foe.t
		if foe.st == "warn" and due in [1, 2, 3]: return 256 | (8 if act == "weave" else 4)
		if foe.st == "warn": return 256
		if hero.st == "weave": seen = n
		return 32 if seen > 0 and (n - seen) % 9 < 2 and n - seen < 40 else 0
	if act == "break":
		if foe.open_left > 0: return 32 if foe.open_left < 100 and foe.open_left % 8 < 3 and foe.open_left > 80 else 0
		return 256 if foe.st == "warn" and int(foe.pattern.warn) - foe.t in [3, 4, 5] else 0
	if act == "cut":
		return 32 if n % 4 < 2 and n < 44 else 0
	var all := 0
	for k: Array in KEYS[act]:
		if n >= k[0] and n < k[1]: all |= k[2]
	return all
func _go():
	GameMain.settings_file = "user://film.cfg"; GameData.WEAPON = OS.get_environment("ARM")
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g); RenderingServer.render_loop_enabled = false
	for i in 20: await physics_frame
	g.start(); room = g.room; hero = room.hero; room.teaches = false; foe = room.foes[1]
	for f in room.foes: if f != foe: f.queue_free()
	room.foes.assign([foe]); y = room.map.spawn("P").y; var out := "res://fr"; DirAccess.make_dir_recursive_absolute(out); var k := 0
	for what: String in OS.get_environment("ACTS").split(","):
		act = what; var meets: bool = act in ["weave", "lean", "break"]; hero.control = func() -> int: return 0
		for i in 160:
			await physics_frame
			if i > 30 and hero.st == "stand" and foe.on_floor: break
		foe.data = foe.data.merged({"hp": 90, "sight": 104 if meets else -1, "rest": 26}, true); foe.hp = 90; foe.balance = 100; foe.open_left = 0; hero.fury_wait = 0; hero.hp = hero.feel.max_hp; hero.edge = 0; hero.guard = 3
		foe.go("move"); foe.place(Vector2(900 + {"draw": 120, "rush": 110, "sign": 120}.get(act, 58), y)); foe.facing = -1; hero.go("stand"); hero.place(Vector2(900, y)); hero.facing = 1; hero.vel = Vector2.ZERO; hero.row = ""; hero.hurt.safe = 0
		for i in 3: await physics_frame
		if act == "ground": foe.go("down")
		n = 0; seen = 0; hero.control = _press; var steps: int = {"break": 420, "weave": 120, "lean": 120, "fury": 110, "draw": 110, "cut": 80, "drop": 80}.get(act, 72)
		for i in steps:
			RenderingServer.render_loop_enabled = i % 2 == 0
			await physics_frame; await process_frame
			if i % 2 == 0:
				await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(out + "/%04d_%s.png" % [k, act]); k += 1
			if act == "break" and foe.open_left == 0 and hero.st == "stand" and seen > 0 and i > 60 and foe.hp < 70: break
			if act == "break" and foe.open_left > 0: seen = 1
	quit()
