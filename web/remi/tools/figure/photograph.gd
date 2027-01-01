extends SceneTree
# every picture of a kind of game, from the original figure: words kind=side-action part=0/4 only=clip,clip
const T := 450.0            # px of one body height: three times the dots of the sheet
const VIEW := Vector2i(1500, 1300)
const FEET := Vector2(700, 1080)
const PLACE := -0.17        # of the shaft: where the near hand holds, 0 the middle, minus towards the eraser
var s: PntSkin
var m
func _initialize() -> void: go.call_deferred()
func key(n: String) -> PackedFloat32Array: return m.get_pose(n)
func at_run(u: float) -> PackedFloat32Array:
	m.run._starts = false; m.run.turn = -1; m.run.at = u
	return m.run.step(m.get_pose("run"), 0.0, false)
func at_walk(u: float) -> PackedFloat32Array:
	var p: PackedFloat32Array = m.get_pose("walk")
	for f in [[PntPose.FOOT_R, u], [PntPose.FOOT_L, u + 0.5]]:
		var k := fposmod(f[1], 1.0)
		p[f[0]] = lerpf(0.16, -0.16, k / 0.6) if k < 0.6 else lerpf(-0.16, 0.16, smoothstep(0.6, 1.0, k))
		p[f[0] + 1] = 0.0 if k < 0.6 else 0.07 * sin(PI * (k - 0.6) / 0.4)
	p[PntPose.HIPS] = 0.0
	p[PntPose.HIPS + 1] += 0.012 * cos(TAU * 2.0 * u)
	return p
func go() -> void:
	root.size = Vector2i(64, 64)
	var words := {}
	for a in OS.get_cmdline_user_args(): words[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var S := OS.get_environment("WORK") + "/"
	var kind: String = words.kind
	var jobs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(S + "jobs.json"))[kind]
	var part: int = int(words.part.get_slice("/", 0)); var parts: int = int(words.part.get_slice("/", 1))
	var only: PackedStringArray = String(words.get("only", "")).split(",", false)
	var out := S + "rb/" + kind + "/"
	DirAccess.make_dir_recursive_absolute(out)
	var view := SubViewport.new(); view.size = VIEW; view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(view)
	var on := Node2D.new(); view.add_child(on); on.position = FEET
	s = PntSkin.wear(on, "res://game/art/remi", T); s.facing = 1.0
	s.light(Color(1.0, 0.97, 0.90), Color(1.0, 0.85, 0.6), Vector2(-0.8, -0.45), Color(0.62, 0.60, 0.74))
	for i in 4: await physics_frame
	s.set_physics_process(false); s.set_process(false)
	m = s.moves
	s.body.blinks = false
	var ends: Vector2 = s.fig.weapon_ends()
	var slide := PLACE / ends.y
	var hide: Array = []
	for n in s.fig.names: if n == "weapon" or n.begins_with("bend"): hide.append(s.fig.id[n])
	var facts := {}
	var nth := -1
	for clip: String in jobs:
		nth += 1
		if nth % parts != part or (not only.is_empty() and not clip in only): continue
		facts[clip] = {}
		var feet := Vector2.ZERO
		var settled := false
		for phase: String in ["startup", "active", "recovery", "loop", "stun"]:
			if not jobs[clip].has(phase): continue
			var job: Dictionary = jobs[clip][phase]
			var keys: Array = job.keys
			var rows: Array = []
			var many: int = job.times.size()
			var rounds := 3 if phase == "loop" else 1
			for r in rounds:
				for i in many:
					var u: float = job.times[i]
					var p: PackedFloat32Array
					var face := "calm"
					if keys[0] == "RUN": p = at_run(u); face = "keen"
					elif keys[0] == "WALK": p = at_walk(u)
					else:
						var x := u * (keys.size() - 1)
						if phase in ["active", "startup"] and many > 1: x = minf(float(i) / (many - 1), 1.0) * (keys.size() - 1)
						var a := mini(int(x), keys.size() - 1); var b := mini(a + 1, keys.size() - 1)
						var one := key(keys[a]); var two := key(keys[b])
						PntPose.unwind(one, two)
						var f := x - a
						p = PntPose.mix(one, two, f * f * (3.0 - 2.0 * f))
						face = m.book[keys[a] if f < 0.5 else keys[b]].face
					p[PntPose.SLIDE] = slide
					if kind == "run-shoot" and ("aim" in clip or clip.begins_with("air_")):
						var o: Array = job.old[i]
						p[PntPose.AIM] = rad_to_deg(atan2(-(o[2][1] - o[1][1]), o[2][0] - o[1][0])); p[PntPose.DEEP] = 0.0
					var way := Vector2.ZERO
					if clip in ["run", "run_aim", "run_aim_up", "start"]: way = Vector2(0.055, 0)
					elif clip in ["dash", "run_through", "pass"]: way = Vector2(0.11, 0)
					elif clip == "walk_f": way = Vector2(0.018, 0)
					elif clip in ["jump", "launched"]: way = Vector2(0.03, -0.09)
					elif clip in ["fall", "sword_down"]: way = Vector2(0.02, 0.10)
					elif clip == "wall_slide": way = Vector2(0, 0.04)
					s.body.solve.pose(p)
					var k := 40 if not settled else clampi(roundi(float(job.steps) / many), 1, 6)
					settled = true
					for q in k:
						feet += way
						s.body.cloth.step(s.body.solve, feet, 1.0, Vector2(-0.0006, 0))
					if r < rounds - 1: continue
					for q in 2:
						s.body.show_pose(p, face, 1.0)
						for b in hide:
							s.body._skeleton.set_bone_pose_position(b, s.body.solve.spot[s.fig.id.belly])
							s.body._skeleton.set_bone_pose_scale(b, Vector3.ONE * 0.0001)
						s.body.view.render_target_update_mode = SubViewport.UPDATE_ONCE
						await process_frame
					await RenderingServer.frame_post_draw
					var im := view.get_texture().get_image()
					var box := im.get_used_rect().grow(6).intersection(Rect2i(Vector2i.ZERO, VIEW))
					# the corner lies on whole dots from the feet
					var c := Vector2i(posmod(int(FEET.x) - box.position.x, 3), posmod(int(FEET.y) - box.position.y, 3))
					box = Rect2i(box.position - Vector2i(posmod(3 - c.x, 3), posmod(3 - c.y, 3)), box.size + Vector2i(6, 6))
					var name := "%s.%s.%d" % [clip, phase, i]
					im.get_region(box).save_png(out + name + ".png")
					var at := func(v: Vector3) -> Array: var q := PntSolve.seen(v); return [snappedf(q.x * T / 6.0, 0.1), snappedf(q.y * T / 6.0, 0.1)]
					var S_: Variant = s.body.solve
					var w: Vector3 = S_.weapon_way
					rows.append({"file": name, "feet": [int(FEET.x) - box.position.x, int(FEET.y) - box.position.y], "aim": [w.x, -w.y],
						"hand": at.call(S_._palm("r")), "hand_l": at.call(S_._palm("l")), "head": at.call(S_.carried("head", Vector3(0, 0.80, 0))), "neck": at.call(S_.place("neck")), "hip": at.call(S_.place("hips")),
						"foot_r": at.call(S_.place("foot_r")), "foot_l": at.call(S_.place("foot_l"))})
			facts[clip][phase] = rows
	FileAccess.open(out + ("facts%d.json" % part if only.is_empty() else "factsz%d.json" % part), FileAccess.WRITE).store_string(JSON.stringify(facts))
	print("BAKED ", kind, " ", part, " stride ", m.stride() * T / 6.0); quit()
