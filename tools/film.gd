extends SceneTree
# SCENE=chain|repel|sway|finish  : films steps FROM..TO into fr/NNNN.png  (640x360)
const G := 1024
var ring; var plan: Array = []; var n := 0
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"; GameRing.number = 3
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	RenderingServer.render_loop_enabled = false
	for i in 20: await physics_frame
	g.start(); ring = g.room; ring.mind = null; ring.teaches = true
	for k in ["cut","heavy","repel","sway","finish","throw"]: ring.learned[k] = true
	ring._teach()
	while ring.sim.phase_id != FightSim.FIGHT: await physics_frame
	for i in 45: await physics_frame
	var s: Dictionary = load("res://scenes.gd").SCENES[OS.get_environment("SCENE")]
	var f = ring.sim.fighters
	f[0].x = -s.gap / 2; f[1].x = s.gap / 2
	for k in s.get("set", {}): ring.sim.set(k, PackedInt32Array(s.set[k]))
	if s.get("set", {}).has("wins"): f[1].hp = 300
	for i in 5: await physics_frame
	var from: int = ring.sim.step_no
	var press := func(who: int) -> int:
		var t: int = ring.sim.step_no - from; var out := 0
		for p in s.keys:
			if p[1] == who and t >= p[0] and t < p[0] + (p[3] if p.size() > 3 else 3): out |= p[2]
		for a in s.get("auto", []):       # [who, what, from, to]: pressed by what one sees
			if a[0] != who or t < a[2] or t > a[3]: continue
			var me = ring.sim.fighters[who]; var foe = ring.sim.fighters[1 - who]
			var left: int = foe.move().startup - foe.t if foe.state == FightBody.State.ATTACK else -1
			var on: int = ActInput.RIGHT if me.x < foe.x else ActInput.LEFT
			match a[1]:
				"repel": if left in [1, 2, 3]: out |= ActInput.SPECIAL
				"aside": if left in [2, 3, 4]: out |= ActInput.LEFT + ActInput.RIGHT - on
				"under": if left in [2, 3, 4]: out |= ActInput.DOWN
				"over": if left in [2, 3, 4]: out |= ActInput.UP
				"cuts": if t % 4 < 2: out |= ActInput.ATTACK
				"near": if ring.sim.gap > 900 and me.state <= FightBody.State.RUN: out |= on
				"end": if ring.sim.broken[1 - who] in range(40, 56): out |= ActInput.ATTACK
				"end2": if ring.sim.broken[1 - who] in range(40, 56): out |= ActInput.DASH
				"red": if t % 30 < 3: out |= on | ActInput.DASH
		return out
	ring.hero.control = press.bind(0); ring.control_rival = press.bind(1)
	DirAccess.make_dir_recursive_absolute("res://fr")
	RenderingServer.render_loop_enabled = true
	for i in s.steps:
		await physics_frame
		await process_frame; await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://fr/%04d.png" % i)
		var line := "%d t%d" % [i, ring.sim.step_no - from]
		for w in 2: line += " | %s %d %s x%d po%d hp%d" % [f[w].state_name(), f[w].t, f[w].move_name(), f[w].x, ring.sim.posture[w], f[w].hp]
		if OS.get_environment("LOG") != "" : print(line, " ", ring.sim.events.map(func(e): return "%d %s" % [e.who, e.id]))
	quit()
