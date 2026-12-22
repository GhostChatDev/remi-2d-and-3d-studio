extends SceneTree
## Bakes the fighters of Lantern Row. From proof/arcade, needs a screen:
##   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s games/street/tools/bake.gd -- [who ...] [try=clip,clip out=folder]
## "faces" bakes the portraits instead, "crowd" the people who look on. Which clips and how many frames follows from the moves in the data of each fighter.

const LOOPS: Dictionary = {"guard_idle": 12, "walk_f": 12, "walk_b": 12, "crouch": 6, "block_high": 3, "block_low": 3, "fall": 4, "win": 10, "lie": 1, "talk": 8}
const STUNS: Dictionary = {"hit_high": 7, "hit_mid": 7, "hit_low": 7, "hit_crouch": 6, "hit_air": 7, "launched": 9, "knockdown": 14, "thrown": 20, "ko": 13}
const STEPS: Dictionary = {"dash": [3, 3, 3], "backdash": [3, 3, 3], "jump": [4, 7, 0], "land": [0, 0, 4], "get_up": [8, 6, 4]}
const JOB: Dictionary = {"height_px": 110, "body_m": 1.8, "colours": 32, "steps": 4, "cast": 3, "speck": 20, "width": 2048, "views": {"": [30.0, 5.0]}}
const JUMP: float = 0.6                        # more of the body than this may not move between two frames
const FEWEST: float = 0.02                     # part of a stun between two frames at least
const ROUNDS: int = 3
const FACE: Dictionary = {"height_px": 330, "body_m": 1.8, "colours": 32, "steps": 4, "cast": 6, "speck": 60, "small_pixels": 3, "reach": 0.8, "views": {"": [48.0, 2.0]}}
const CROWD: Dictionary = {"height_px": 74, "body_m": 1.8, "steps": 3, "cast": 2, "speck": 14, "width": 512, "views": {"": [58.0, 4.0]}, "clips": {"idle": {"loop": 6}, "talk": {"loop": 8}, "win": {"loop": 6}}}
const FACE_SIZE: Vector2i = Vector2i(170, 150)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var who: Array[String] = []
	var only: PackedStringArray = []
	var folder := "res://games/street/art/"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("try="):
			only = arg.substr(4).split(",")
		elif arg.begins_with("out="):
			folder = arg.substr(4)
		else:
			who.append(arg)
	var faces := who.has("faces")
	who.erase("faces")
	if who.has("crowd"):
		who.clear()
		for look: String in ["ren_hale", "mara_sol", "oda_ferrin", "tobias_reed", "greta_stahl", "pip_arlo", "bruno_kaz", "isolde_vane"]:
			var body := RigBody3.build(RigLooks.ALL[look])
			var made := await SprBake.sheet(self, body, body.snap, SprBake.DEFAULTS.merged(CROWD, true))
			SprBake.save(made, folder.path_join("crowd_" + look))
			print("%s: sheet %s" % [look, made.image.get_size()])
		quit()
		return
	if who.is_empty():
		who.assign(StrLooks.ALL.keys())
	for id in who:
		if faces:
			await _faces(id, folder)
		else:
			await _bake(id, only, folder)
	quit()


## clip -> phase -> frames
static func clips_of(data: FightData) -> Dictionary:
	var out := {}
	for clip: String in LOOPS:
		out[clip] = {"loop": LOOPS[clip]}
	for clip: String in STUNS:
		out[clip] = {"stun": STUNS[clip]}
	for clip: String in STEPS:
		out[clip] = {}
		for i in 3:
			if STEPS[clip][i] > 0:
				out[clip][RigClips.PHASES[i]] = STEPS[clip][i]
	for m in data.moves:
		var now: Dictionary = out.get_or_add(m.clip, {})
		# what moves fast needs more pictures: the way out most of all
		now.startup = maxi(now.get("startup", 0), clampi(ceili(m.startup / 1.6), 3, 12))
		now.active = maxi(now.get("active", 0), clampi(ceili(m.active / 2.0), 2, 5))
		now.recovery = maxi(now.get("recovery", 0), clampi(ceili(m.recovery / 2.6), 4, 10))
	return out


func _bake(id: String, only: PackedStringArray, folder: String) -> void:
	var start := Time.get_ticks_msec()
	var clips := clips_of(StrRoster.data(id))
	if not only.is_empty():
		for clip: String in clips.keys():
			if not only.has(clip):
				clips.erase(clip)
	var job := SprBake.DEFAULTS.merged(JOB, true)
	job.clips = clips
	var look: Dictionary = (StrLooks.ALL[id] as Dictionary).duplicate()
	look.id = id
	var body := StrBody.build(look)
	var raws := await SprBake.shoot(self, body, body.pose, job)
	for i in ROUNDS:
		var more := _closer(raws, clips, _least(StrRoster.data(id)))
		if more.is_empty():
			break
		job.clips = more
		body = StrBody.build(look)                 # the last one left with its stage
		var again := await SprBake.shoot(self, body, body.pose, job)
		raws = _swap(raws, again, clips)
		clips.merge(more, true)
	job.clips = clips
	var plan := SprInk.plan(raws, [], job.colours, job.steps, job.cast, job.speck)
	var made := SprBake.finish(raws, plan, job)
	made.json.costume = await _costume(id, raws, plan, job)
	var frames := 0
	for clip: Dictionary in made.json.clips.values():
		for phase: Array in clip.values():
			frames += phase.size()
	var error := SprBake.save(made, folder.path_join(id))
	print("%s: %d frames, sheet %s, %d paints, %.1f s %s" % [id, frames, made.image.get_size(), made.paints, (Time.get_ticks_msec() - start) / 1000.0, error_string(error)])


## clip -> the smallest part of a phase between two frames: one step of the slowest move that shows it. More would never be seen.
static func _least(data: FightData) -> Dictionary:
	var out := {"jump": {"startup": 0.12, "active": 0.05}, "backdash": {"startup": 0.12, "active": 0.08}, "dash": {"startup": 0.12, "active": 0.08}, "get_up": {"startup": 0.05, "active": 0.05}}
	for m in data.moves:
		var now: Dictionary = out.get_or_add(m.clip, {})
		for phase: String in ["startup", "active", "recovery"]:
			now[phase] = minf(now.get(phase, 1.0), 0.8 / m[phase])
	return out


## Where too much moves between two frames, one more is put in the middle: the clips to shoot again, with places instead of numbers.
static func _closer(raws: Array[SprInk.Raw], clips: Dictionary, least: Dictionary) -> Dictionary:
	var out := {}
	for i in range(1, raws.size()):
		var a := raws[i - 1]
		var b := raws[i]
		if a.clip != b.clip or a.phase != b.phase or a.phase == "loop":
			continue
		if (b.t - a.t) * 0.5 < least.get(a.clip, {}).get(a.phase, FEWEST) or SprBake.change(a, b) <= JUMP:
			continue
		if not out.has(a.clip):
			out[a.clip] = {}
			for phase: String in clips[a.clip]:
				out[a.clip][phase] = Array(SprBake.places(phase, clips[a.clip][phase]))
		out[a.clip][a.phase].append((a.t + b.t) * 0.5)
		out[a.clip][a.phase].sort()
	return out


## The new pictures of a clip take the place of its old ones; the order of the clips stays.
static func _swap(old: Array[SprInk.Raw], fresh: Array[SprInk.Raw], clips: Dictionary) -> Array[SprInk.Raw]:
	var out: Array[SprInk.Raw] = []
	for clip: String in clips:
		var of := func(r: SprInk.Raw) -> bool: return r.clip == clip
		out.append_array(fresh.filter(of) if fresh.any(of) else old.filter(of))
	return out


## The palette in the colours of the second costume: the same poses once more in the other clothes; what colour lies
## where each paint was? Its tones take the places of the first one's.
func _costume(id: String, raws: Array[SprInk.Raw], plan: SprInk.Plan, job: Dictionary) -> Array[String]:
	var look := StrLooks.alt(id)
	look.id = id
	var body := StrBody.build(look)
	var few := job.duplicate()
	few.clips = {}
	for clip: String in job.clips:                       # from the first clip on, so that both walk through the same poses
		few.clips[clip] = job.clips[clip]
		if few.clips.size() == 2:
			break
	var others := await SprBake.shoot(self, body, body.pose, few)
	var seen: Array[Dictionary] = []
	for k in plan.paints.size():
		seen.append({})
	for i in others.size():
		if others[i].size != raws[i].size:
			continue
		var a := raws[i].paint.to_int32_array()
		var b := others[i].paint.to_int32_array()
		for p in range(0, a.size(), 3):
			if a[p] & 0xff000000 != 0 and b[p] & 0xff000000 != 0:
				var k: int = plan.paint_of.get((a[p] & 0xf8) >> 3 | (a[p] & 0xf800) >> 6 | (a[p] & 0xf80000) >> 9, 0)
				seen[k][b[p]] = seen[k].get(b[p], 0) + 1
	# A colour that two paints share follows the larger one: a mean of both would be a third, dirty colour.
	var most: Array[int] = []
	most.resize(plan.palette.size())
	var to_palette := plan.palette.duplicate()
	for k in plan.paints.size():
		var many := 0
		var to := plan.paints[k]
		var all := 1
		for c: int in seen[k]:
			all += seen[k][c]
			if seen[k][c] > many:
				many = seen[k][c]
				to = Color8(c & 255, c >> 8 & 255, c >> 16 & 255)
		var tones := SprPalette.tones(to)
		for j in tones.size():
			var place := plan.ramps[k][j]
			if all > most[place]:
				most[place] = all
				to_palette[place] = tones[j]
	var out: Array[String] = []
	for i in plan.palette.size():
		out.append(to_palette[i].to_html(false))
	return out


## Head and shoulders, large: calm for the choice and the story, fierce for the super.
func _faces(id: String, folder: String) -> void:
	for mood: String in ["calm", "fierce"]:
		var look: Dictionary = (StrLooks.ALL[id] as Dictionary).duplicate()
		look.id = id
		look.eyes = float(look.get("eyes", 1.0)) * 1.2
		if mood == "fierce":
			look.brow_tilt = float(look.get("brow_tilt", 0.12)) + 0.24
			look.brow = float(look.get("brow", 1.0)) + 0.5
		var job := SprBake.DEFAULTS.merged(FACE, true)
		job.clips = {"talk": {"loop": [0.3]}} if mood == "calm" else {"guard_idle": {"loop": [0.2]}}
		var body := StrBody.build(look)
		var made := await SprBake.sheet(self, body, body.pose, job)
		var frame: Array = made.json.clips.values()[0].loop[0]
		var head := body.body.joint("head")
		var px: float = job.height_px / float(job.body_m)
		var middle := Vector2i(frame[0] + frame[4], frame[1] + frame[5]) + Vector2i(roundi(-head.z * cos(deg_to_rad(48.0)) * px + head.x * sin(deg_to_rad(48.0)) * px), roundi(-head.y * px))
		var out := Image.create_empty(FACE_SIZE.x, FACE_SIZE.y, false, Image.FORMAT_RGBA8)
		var from := middle - Vector2i(FACE_SIZE.x / 2, 66)
		out.blit_rect(made.image, Rect2i(from, FACE_SIZE).intersection(Rect2i(Vector2i.ZERO, made.image.get_size())), (-from).max(Vector2i.ZERO))
		out.save_png(folder.path_join("%s_%s.png" % [id, mood]))
		print("%s %s: %d paints" % [id, mood, made.paints])
