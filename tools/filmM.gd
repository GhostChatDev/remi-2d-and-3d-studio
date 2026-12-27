extends SceneTree
# one act after the other with a blade of light. ARM=storm ACTS=cut,sign godot --fixed-fps 60 -s filmM.gd   (drawing is off between the kept steps; needs --fixed-fps)
var A = ActInput
var ACTS := {"cut": [[2, 24, 0], [24, 60, "L"]], "sign": [[6, 9, A.DOWN | A.ATTACK], [4, 12, A.DOWN]], "rush": [[4, 8, A.DASH | A.RIGHT], [10, 13, A.ATTACK | A.RIGHT]], "fury": [[6, 9, A.DOWN | A.SHOOT], [4, 12, A.DOWN]],
	"air": [[2, 16, A.JUMP], [14, 17, A.ATTACK], [30, 33, A.ATTACK], [46, 49, A.ATTACK]], "drop": [[2, 18, A.JUMP], [26, 30, A.DOWN | A.ATTACK]], "guard": [[4, 60, A.SPECIAL]], "repel": [], "spin": [[2, 5, A.SHOOT]], "ring": [[2, 60, "LHL"]]}
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"; GameData.WEAPON = OS.get_environment("ARM")
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g); RenderingServer.render_loop_enabled = false
	for i in 20: await physics_frame
	g.start(); var room = g.room; var hero = room.hero; room.teaches = false; var foe = room.foes[1]
	for f in room.foes: if f != foe: f.queue_free()
	room.foes.assign([foe]); var y: float = room.map.spawn("P").y; var out := "res://fr_" + OS.get_environment("ARM"); DirAccess.make_dir_recursive_absolute(out); var k := 0
	for act: String in OS.get_environment("ACTS").split(","):
		var meets: bool = act in ["repel"]
		foe.data = foe.data.merged({"hp": 90, "sight": 104 if meets else -1}, true); foe.hp = 90; hero.fury_wait = 0; hero.hp = hero.feel.max_hp
		foe.place(Vector2(960 if act != "rush" else 1010, y)); hero.place(Vector2(900, y)); hero.facing = 1; hero.vel = Vector2.ZERO; hero.row = ""
		hero.control = func() -> int: return 0
		for i in 200:
			await physics_frame
			if i > 40 and hero.st == "stand" and foe.on_floor: break
		foe.place(Vector2(960 if act != "rush" else 1010, y)); hero.place(Vector2(900, y)); hero.facing = 1; hero.hurt.safe = 0; foe.hp = 90
		for i in 4: await physics_frame
		var n := [0, 0]
		hero.control = func() -> int:
			n[0] += 1
			if meets: return A.SPECIAL if foe.st == "warn" and int(foe.pattern.warn) - foe.t in [3, 4, 5] else 0
			for a: Array in ACTS[act]:
				if n[0] >= a[0] and n[0] < a[1] and a[2] is int: return a[2]
				if a[2] is String:
					var row: String = "LLL" if act == "cut" else a[2]
					if hero.row == row.left(n[1] + 1) and hero.st == "attack" and n[1] < row.length(): n[1] += 1
					if n[1] < row.length() and n[0] % 4 < 2: return A.ATTACK if row[n[1]] == "L" else A.SHOOT
			return 0
		for i in {"fury": 120, "cut": 80, "air": 76, "repel": 110, "drop": 70, "ring": 80}.get(act, 60):
			RenderingServer.render_loop_enabled = i % 2 == 0
			await physics_frame; await process_frame
			if i % 2 == 0:
				await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(out + "/%04d_%s.png" % [k, act]); k += 1
	quit()
