extends SceneTree
# Every picture of a kind of game, photographed while the original moves by its own code, as it does in its game: words kind=side-action part=0/4 only=clip,clip
# Standing, running, leaping, falling, landing, rolling, being struck and every blow are played step by step (PntSkin.show_state) with floor, speed and air, so that
# his run hops, his blows wind up and follow through and his scarf trails. A move that the original does not have is still made from its key poses.
const T := 450.0            # px of one body height: three times the dots of the sheet
const VIEW := Vector2i(1500, 1300)
const FEET := Vector2(700, 1080)
# The page draws its own pencil: 25 px of the game behind the point it turns on, 54 ahead.
const BEHIND := 25.0
const LONG := 79.0
# move of the page -> blow of the original (data/hero.json), and the blows before it in his row
const BLOWS := {
	"sword_1": ["tip"], "sword_2": ["tip", "swing"], "sword_3": ["tip", "swing", "cross_out"], "sword_final": ["great_swing"],
	"sword_up": ["upstroke"], "sword_down": ["full_stop"], "sword_air": ["air_stroke_1"], "sword_air_2": ["air_stroke_1", "air_stroke_2"], "sword_air_3": ["air_stroke_1", "air_stroke_2", "over_stroke"],
	"flick_1": ["tip"], "flick_2": ["swing"], "mow": ["underline"], "hook_in": ["hook_pull"], "great": ["great_swing"], "low_cut": ["underline"], "rising_cut": ["upstroke"],
	"row_1": ["tip"], "row_2": ["tip", "swing"], "row_3": ["thrust"], "row_4": ["cross_out"], "row_5": ["cross_out"], "thrust": ["thrust"], "stab": ["thrust"], "stab_far": ["dart"], "run_through": ["dart"],
	"axe_kick": ["axe_kick"], "back_kick": ["heel_spin"], "wheel_kick": ["heel_spin"], "high_kick": ["double_kick"], "flying_kick": ["round_kick"], "leg_sweep": ["leg_sweep"],
	"rising_knee": ["knee_up"], "elbow": ["elbow"], "palm": ["palm"], "ground_fist": ["spike"], "hip_throw": ["over_throw"], "throw": ["over_throw"], "shove": ["shoulder"], "draw_cut": ["cross_out"]}
const IN_AIR: Array[String] = ["sword_air", "sword_air_2", "sword_air_3", "sword_down", "air_f", "air_up", "air_upf", "air_down", "air_downf"]
var s: PntSkin
var m
var who: Node2D
var view: SubViewport
var tall := T
var hide: Array = []
var out := ""
var kind := ""
var jobs_of := {}          # move -> phase -> its times, steps and old points


class Stander extends Node2D:
	var on_floor := true


func _initialize() -> void: go.call_deferred()


func fresh() -> void:
	if who != null:
		who.queue_free()
	who = Stander.new()
	view.add_child(who)
	s = PntSkin.wear(who, "res://game/art/remi", T)
	s.facing = 1.0
	s.light(Color(1.0, 0.97, 0.90), Color(1.0, 0.85, 0.6), Vector2(-0.8, -0.45), Color(0.62, 0.60, 0.74))
	s.set_physics_process(false)
	s.set_process(false)
	m = s.moves
	s.body.blinks = false
	for one: CanvasItem in [s.under, s.over, s.storm]:
		one.visible = false
	hide = []
	for n in s.fig.names:
		if n == "weapon" or n.begins_with("bend"): hide.append(s.fig.id[n])


## One step of the game: where he is, what his hero says of himself.
func step(clip: String, phase := "loop", t := 0.0, more := {}) -> void:
	var state := {"clip": clip, "phase": phase, "t": t, "facing": 1, "state": "stand", "attack": ""}
	state.merge(more, true)
	s.show_state(state)


func move(x: float, y: float = 0.0) -> void:      # in body heights, y up
	who.position += Vector2(x, -y) * T


func stand(steps: int) -> void:
	who.on_floor = true
	for i in steps: step("idle")


## The picture of the step that was just made.
func shot(clip: String, phase: String, i: int, face := "") -> Dictionary:
	var p: PackedFloat32Array = m.now.duplicate()
	for b in hide:
		s.body._skeleton.set_bone_pose_position(b, s.body.solve.spot[s.fig.id.belly])
		s.body._skeleton.set_bone_pose_scale(b, Vector3.ONE * 0.0001)
	view.canvas_transform = Transform2D(0.0, FEET - who.position)
	s.body.view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await process_frame
	await RenderingServer.frame_post_draw
	var im := view.get_texture().get_image()
	var box := im.get_used_rect().grow(6).intersection(Rect2i(Vector2i.ZERO, VIEW))
	var c := Vector2i(posmod(int(FEET.x) - box.position.x, 3), posmod(int(FEET.y) - box.position.y, 3))      # the corner lies on whole dots from the feet
	box = Rect2i(box.position - Vector2i(posmod(3 - c.x, 3), posmod(3 - c.y, 3)), box.size + Vector2i(6, 6))
	var name := "%s.%s.%d" % [clip, phase, i]
	im.get_region(box).save_png(out + name + ".png")
	var at := func(v: Vector3) -> Array: var q := PntSolve.seen(v); return [snappedf(q.x * T / 6.0, 0.1), snappedf(q.y * T / 6.0, 0.1)]
	var S_: Variant = s.body.solve
	# where his pencil really is: both its ends. The page's own pencil is laid over it, its middle on the middle of his
	var long := 1.0 + p[PntPose.LONG]
	var ends: Vector2 = s.fig.weapon_ends() * long
	var from: Vector3 = S_.held - S_.weapon_way * (float(S_._slides) * long)
	var butt := PntSolve.seen(from + S_.weapon_way * ends.x) * T / 6.0
	var point := PntSolve.seen(from + S_.weapon_way * ends.y) * T / 6.0
	var d := (point - butt).normalized() if point.distance_to(butt) > 1.0 else Vector2(S_.weapon_way.x, -S_.weapon_way.y).normalized()
	var shaft := (butt + point) * 0.5 - d * (LONG * 0.5 - BEHIND)
	if jobs_of.get(clip, {}).get(phase, {}).has("old") and kind == "run-shoot" and ("aim" in clip or clip.begins_with("air_")):      # a blaster points where he shoots
		var o: Array = jobs_of[clip][phase].old[i]
		d = Vector2(o[2][0] - o[1][0], o[2][1] - o[1][1]).normalized()
	return {"file": name, "feet": [int(FEET.x) - box.position.x, int(FEET.y) - box.position.y], "aim": [d.x, d.y], "shaft": [snappedf(shaft.x, 0.1), snappedf(shaft.y, 0.1)],
		"hand": at.call(S_._palm("r")), "hand_l": at.call(S_._palm("l")), "head": at.call(S_.carried("head", Vector3(0, 0.80, 0))), "neck": at.call(S_.place("neck")), "hip": at.call(S_.place("hips")),
		"foot_r": at.call(S_.place("foot_r")), "foot_l": at.call(S_.place("foot_l"))}


## Which step of a phase a picture at u (0 to 1) shows. The last picture of a wind-up shows it wound up.
static func pick(u: float, i: int, many: int, steps: int, phase: String) -> int:
	if phase == "startup" and many > 1 and i == many - 1:
		return steps - 1
	return clampi(roundi(u * (steps - 1)), 0, steps - 1)


## The pictures of one phase: one_step(k) makes step k of it, and those that are wanted are photographed.
func film(rows: Array, clip: String, phase: String, job: Dictionary, steps: int, one_step: Callable) -> void:
	var times: Array = job.times
	var want := {}
	for i in times.size():
		var k := pick(float(times[i]), i, times.size(), steps, phase)
		if not want.has(k): want[k] = []
		want[k].append(i)
	rows.resize(times.size())
	for k in steps:
		one_step.call(k)
		if want.has(k):
			for i: int in want[k]:
				rows[i] = await shot(clip, phase, i)


## A loop of `period` steps, after he has come into it.
func loop(rows: Array, clip: String, job: Dictionary, period: int, one_step: Callable) -> void:
	var times: Array = job.times
	var k := 0
	rows.resize(times.size())
	for i in times.size():
		var to := roundi(float(times[i]) * period)
		while k <= to:
			one_step.call(k)
			k += 1
		rows[i] = await shot(clip, "loop", i)


## Standing: one breath. The page shows him small, so the breath is made deeper than in his game, and once in it he blinks.
func breathing(rows: Array, clip: String, job: Dictionary, period: int) -> void:
	var times: Array = job.times
	var k := 0
	rows.resize(times.size())
	for i in times.size():
		var to := roundi(float(times[i]) * period)
		while k <= to:
			step("idle")
			k += 1
		var p: PackedFloat32Array = m.now.duplicate()
		var full := 0.5 - 0.5 * cos(TAU * float(times[i]))
		p[PntPose.HIPS + 1] += 0.016 * full
		p[PntPose.CRUNCH] -= 5.0 * full
		p[PntPose.NOD] -= 3.0 * full
		s.body.solve.pose(p)
		var blinks := i == times.size() * 2 / 3
		s.body.blinks = blinks
		if blinks:                      # both eyes half a blink apart, as he does
			s.body.steps = 197 * 50 - (int(s.body._nth) * 67 % 151) + 7
		s.body.redraw(1.0)
		rows[i] = await shot(clip, "loop", i)
		s.body.blinks = false


## A leap from standing: off the floor, up with the speed that gets him there in `rise` steps.
func leap(rise: int, k: int) -> void:
	who.on_floor = false
	var t := float(k) / rise
	move(0.012, 2.4 / rise * (1.0 - t))
	step("jump", "active", clampf(t, 0.0, 1.0), {"state": "air", "vel": Vector2(0, -(1.0 - t))})


func fall(k: int) -> void:
	who.on_floor = false
	move(0.012, -minf(0.004 * k, 0.045))
	step("fall", "loop", 0.0, {"state": "air"})


func run_step(k: int) -> void:
	who.on_floor = true
	var each: float = m.stride() / 22.0
	move(each)
	step("run", "loop", fposmod((k + 1) * each / m.stride(), 1.0))


func blow_step(clip: String, attack: String, phase: String, k: int, steps: int) -> void:
	var air := clip in IN_AIR
	who.on_floor = not air
	if air:
		move(0.006, -0.006)
	var t: float = (k + 0.5) / steps if phase == "startup" else (float(k) / maxi(steps - 1, 1) if phase == "active" else float(k + 1) / steps)
	step(clip, phase, t, {"attack": attack, "state": "attack", "steps": steps})


## The moves that the original plays itself. False: this one it does not have.
func drive(clip: String, jobs: Dictionary, facts: Dictionary, moves_of: Dictionary) -> bool:
	fresh()
	facts[clip] = {}
	var phases := jobs.keys()
	if BLOWS.has(clip):
		stand(60)
		var row: Array = BLOWS[clip]
		if clip in IN_AIR:
			for k in 14: leap(21, k)
		m.wary = 600                       # a foe is near: he fights from his guard
		for i in row.size() - 1:
			var one: Dictionary = moves_of[row[i]]
			for ph in ["startup", "active", "recovery"]:
				var n := int(one[ph]) if ph != "recovery" else mini(int(one[ph]), 4)
				for k in n: blow_step(clip, row[i], ph, k, n)
		var last: Dictionary = moves_of[row[-1]].duplicate()
		last["name"] = row[-1]
		for phase: String in ["startup", "active", "recovery"]:
			if not jobs.has(phase): continue
			var rows: Array = []
			await film(rows, clip, phase, jobs[phase], _steps_of(jobs[phase], last, phase), func(k: int) -> void: blow_step(clip, last.name, phase, k, _steps_of(jobs[phase], last, phase)))
			facts[clip][phase] = rows
		return true
	var ph: String = phases[0]
	var job: Dictionary = jobs[ph]
	var rows: Array = []
	var N := int(job.steps)
	match clip:
		"idle", "sheathed", "lift_light", "on_guard", "cheer", "in_light", "win":
			stand(150)
			if clip == "on_guard":
				m.wary = 100000
				stand(90)
			if clip in ["cheer", "in_light", "win", "lift_light"]:
				s.play("cheer")
			var period := PntFrogMoves.BREATH if clip in ["idle", "sheathed"] else (74 if clip == "on_guard" else N)
			if clip in ["idle", "sheathed"]:
				await breathing(rows, clip, job, period)
			else:
				await loop(rows, clip, job, period, func(_k: int) -> void:
					step("idle"))
		"run", "run_aim", "run_aim_up":
			stand(40)
			for k in 66: run_step(k)
			await loop(rows, clip, job, 22, func(k: int) -> void: run_step(k))
		"walk_f":
			stand(40)
			var walk := PntMoves.WALK_STRIDE
			var go := func(k: int) -> void:
				move(walk / N)
				step("walk", "loop", fposmod(float(k + 1) / N, 1.0))
			for k in N: go.call(k)
			await loop(rows, clip, job, N, go)
		"start":
			stand(60)
			await film(rows, clip, ph, job, maxi(N, 12), func(k: int) -> void: run_step(k))
		"skid":
			stand(40)
			for k in 44: run_step(k)
			await film(rows, clip, ph, job, maxi(N, 20), func(_k: int) -> void:
				move(0.012)
				step("idle"))
		"jump":
			stand(60)
			await film(rows, clip, ph, job, N, func(k: int) -> void: leap(N, k))
		"apex":
			stand(60)
			for k in 21: leap(21, k)
			await film(rows, clip, ph, job, N, func(k: int) -> void:
				var t := 0.5 + 0.5 * float(k) / maxi(N - 1, 1)
				move(0.012, 0.012 * (1.0 - 2.0 * t))
				step("apex", "active", t, {"state": "air"}))
		"fall":
			stand(30)
			for k in 21: leap(21, k)
			for k in 30: fall(k)
			await loop(rows, clip, job, N, func(_k: int) -> void: fall(30))
		"land", "land_hard":
			stand(30)
			for k in 21: leap(21, k)
			for k in 24: fall(k)
			await film(rows, clip, ph, job, maxi(N, 6), func(k: int) -> void:
				who.on_floor = true
				step("land", "recovery", float(k + 1) / maxi(N, 6)))
		"crouch":
			stand(60)
			for k in 20: step("crouch", "loop", 0.0, {"state": "crouch"})
			await loop(rows, clip, job, N, func(_k: int) -> void: step("crouch", "loop", 0.0, {"state": "crouch"}))
		"dash", "dash_end":
			stand(40)
			for k in 22: run_step(k)
			var roll := func(k: int, of: int) -> void:
				move(0.05 * (1.0 - float(k) / of))
				step("roll", "active", clampf(float(k + 1) / of, 0.0, 1.0), {"state": "roll"})
			if clip == "dash":
				await film(rows, clip, ph, job, N, func(k: int) -> void: roll.call(k, N + 4))
			else:
				for k in 18: roll.call(k, 22)
				await film(rows, clip, ph, job, maxi(N, 6), func(k: int) -> void: roll.call(18 + mini(k, 3), 22))
		"wall_slide":
			stand(30)
			for k in 18: leap(21, k)
			var slide := func(_k: int) -> void:
				who.on_floor = false
				move(0.0, -0.012)
				step("wall_slide", "loop", 0.0, {"state": "wall"})
			for k in 20: slide.call(k)
			await loop(rows, clip, job, N, slide)
		"flung_down":                      # thrown down, on his back like a beetle, and at the end he sits there beaten: the picture under "DOWN"
			stand(40)
			for k in 8: leap(21, k)
			await film(rows, clip, ph, job, 84, func(k: int) -> void:
				if k < 16:
					who.on_floor = false
					move(-0.014, -minf(0.005 * k, 0.04))
					step("launched", "stun", float(k + 1) / 16.0, {"state": "hurt"})
				else:
					who.on_floor = true
					var on := "beetle" if k < 46 else "ko"
					step(on, "stun", float(k - 15) / 30.0 if k < 46 else float(k - 45) / 38.0, {"state": "hurt"}))
		"hurt", "ko", "knockdown", "launched":
			stand(60)
			if clip == "launched":
				for k in 8: leap(21, k)
			await film(rows, clip, ph, job, N, func(k: int) -> void:
				if clip in ["launched", "knockdown", "ko"] and k < N / 2: move(-0.012)
				step(clip, ph, float(k + 1) / N, {"state": "hurt"}))
		_:
			return false
	facts[clip][ph] = rows
	return true


static func _steps_of(job: Dictionary, attack: Dictionary, phase: String) -> int:
	return int(job.steps) if phase == "recovery" else maxi(int(job.steps), int(attack.get(phase, 1)))


## A move of the page that the original lacks: its key poses, one melting into the next, the scarf trailing gently.
func keyed(clip: String, jobs: Dictionary, facts: Dictionary) -> void:
	fresh()
	facts[clip] = {}
	stand(40)
	var air := clip in IN_AIR or clip in ["jump", "apex", "fall", "launched", "flung_down"]
	who.on_floor = not air
	var settled := false
	for phase: String in ["startup", "active", "recovery", "loop", "stun"]:
		if not jobs.has(phase): continue
		var job: Dictionary = jobs[phase]
		var keys: Array = job.keys
		var rows: Array = []
		var many: int = job.times.size()
		var rounds := 2 if phase == "loop" else 1
		for r in rounds:
			for i in many:
				var u: float = job.times[i]
				var x := u * (keys.size() - 1)
				if phase in ["active", "startup"] and many > 1: x = minf(float(i) / (many - 1), 1.0) * (keys.size() - 1)
				var a := mini(int(x), keys.size() - 1); var b := mini(a + 1, keys.size() - 1)
				var one: PackedFloat32Array = m.get_pose(keys[a]); var two: PackedFloat32Array = m.get_pose(keys[b])
				PntPose.unwind(one, two)
				var f := x - a
				var p := PntPose.mix(one, two, f * f * (3.0 - 2.0 * f))
				var face: String = m.book[keys[a] if f < 0.5 else keys[b]].face
				if kind == "run-shoot" and ("aim" in clip or clip.begins_with("air_")):
					var o: Array = job.old[i]
					p[PntPose.AIM] = rad_to_deg(atan2(-(o[2][1] - o[1][1]), o[2][0] - o[1][0])); p[PntPose.DEEP] = 0.0
				var k := 30 if not settled else clampi(roundi(float(job.steps) / many), 1, 6)
				settled = true
				s.body.solve.ground = not air
				for q in k:
					s.body.solve.pose(p)
					s.body.live(who.position, Vector2.ZERO)
				if r < rounds - 1: continue
				s.body.show_pose(p, face, 1.0)
				m.now = p.duplicate()
				rows.append(await shot(clip, phase, i))
		facts[clip][phase] = rows


func go() -> void:
	root.size = Vector2i(64, 64)
	var words := {}
	for a in OS.get_cmdline_user_args(): words[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var S := OS.get_environment("WORK") + "/"
	kind = words.kind
	var jobs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(S + "jobs.json"))[kind]
	jobs_of = jobs
	var moves_of: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/data/hero.json")).moves
	var part: int = int(words.part.get_slice("/", 0)); var parts: int = int(words.part.get_slice("/", 1))
	var only: PackedStringArray = String(words.get("only", "")).split(",", false)
	out = S + "rb/" + kind + "/"
	DirAccess.make_dir_recursive_absolute(out)
	view = SubViewport.new(); view.size = VIEW; view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(view)
	PntSkin.thrifty = false
	ActStep.sparing = false
	for i in 4: await physics_frame
	var facts := {}
	var nth := -1
	var stride := 0.0
	for clip: String in jobs:
		nth += 1
		if nth % parts != part or (not only.is_empty() and not clip in only): continue
		var played: bool = await drive(clip, jobs[clip], facts, moves_of)
		if not played:
			await keyed(clip, jobs[clip], facts)
		stride = m.stride() * T / 6.0
	FileAccess.open(out + ("facts%d.json" % part if only.is_empty() else "factsz%d.json" % part), FileAccess.WRITE).store_string(JSON.stringify(facts))
	print("BAKED ", kind, " ", part, " stride ", stride); quit()
