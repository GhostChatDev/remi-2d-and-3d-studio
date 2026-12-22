extends SceneTree
## Bakes the people of the castle into games/castle/art. From proof/arcade:
##   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s games/castle/tools/bake_cast.gd -- [names]
## Besides the frames it writes "joints" into the JSON: where neck, hips and hand are in each frame (px from the feet),
## so that the game can hang hair and coat tails on them that follow with weight.

const OUT: String = "res://games/castle/art/"
const TURN: float = 24.0        # degrees towards the player
const DOWN: float = 5.0
const FORE := Vector3(0, 0, -1)
## our clip -> [clip of the kit, right hand, left hand, ways the thing points in startup / active / recovery]
const MOVES: Dictionary = {
	"cut_1": ["sword_1", "sword"], "cut_2": ["sword_2", "sword"], "cut_air": ["sword_air", "sword"], "cut_low": ["crouch_punch", "sword", "", [Vector3(0, 0.5, 0.9), Vector3(0, -0.05, -1), Vector3(0, 0.1, -1)]],
	"stab_1": ["jab_r", "knife", "", [Vector3(0, 0.3, -1), FORE]], "stab_2": ["hook", "knife", "", [Vector3(0, 0.3, -1), FORE]], "stab_air": ["air_punch", "knife", "", [FORE]], "stab_low": ["crouch_punch", "knife", "", [FORE]],
	"lance_1": ["projectile", "spear", "", [Vector3(0, -0.05, -1), FORE]], "lance_air": ["air_punch", "spear", "", [Vector3(0, -0.3, -1), Vector3(0, -0.4, -1)]], "lance_low": ["crouch_punch", "spear", "", [FORE]],
	"maul_1": ["sword_3", "maul"], "maul_air": ["sword_air", "maul"], "maul_low": ["crouch_punch", "maul", "", [Vector3(0, 0.8, 0.6), Vector3(0, -0.1, -1)]],
	"rope_1": ["sword_1", "rope"], "rope_air": ["sword_air", "rope"], "rope_low": ["crouch_punch", "rope", "", [FORE]],
	"chime_1": ["sword_1", "chime"], "chime_2": ["sword_2", "chime"], "chime_3": ["sword_3", "chime"], "chime_air": ["sword_air", "chime"], "chime_low": ["crouch_punch", "chime", "", [Vector3(0, 0.5, 0.9), Vector3(0, -0.05, -1), Vector3(0, 0.1, -1)]]}
const MOVE: Dictionary = {"startup": 2, "active": 2, "recovery": 2}
const HERO: Dictionary = {
	"idle": {"loop": 6}, "run": {"loop": 10}, "jump": {"active": [0.1, 0.55, 1.0]}, "fall": {"loop": 2}, "crouch": {"loop": 1}, "land": {"recovery": 2}, "backdash": {"active": 3}, "roll": {"active": 7},
	"slide": {"active": [0.4]}, "climb": {"loop": 4}, "wall_slide": {"loop": 1}, "throw_item": {"startup": 2, "active": 2, "recovery": 2}, "block_high": {"loop": 1}, "use": {"active": 1}, "rise": {"loop": 1},
	"drop": {"active": [0.6]}, "hit_mid": {"stun": 2}, "ko": {"stun": 5}, "lie": {"loop": 1}, "win": {"loop": 2}}
const HERO_CLIPS: Dictionary = {"roll": ["roll", ""], "rise": ["super_pose", ""], "drop": ["flying_kick", ""], "slide": ["slide", ""]}
const FOE: Dictionary = {"walk": {"loop": 8}, "warn": {"startup": 3}, "attack": {"active": 2, "recovery": 2}, "hit": {"stun": 1}, "ko": {"stun": 3}, "idle": {"loop": 4}}
const LORD: Dictionary = {"cast": {"startup": 2, "active": 2, "recovery": 1}, "rush": {"startup": 1, "active": 2, "recovery": 1}, "leap": {"startup": 1, "active": 2, "recovery": 1}, "pose": {"active": 2}}
## name -> [height px, right hand, left hand, walk, attack, cast, more clips]
const CAST: Dictionary = {
	"footman": [42, "sword", "", "walk_f", "sword_1"], "archer": [42, "bow", "", "walk_f", "bow"], "plate": [47, "cleaver", "shield", "walk_f", "sword_2"], "maid": [44, "plate", "plate", "idle", "throw_item"],
	"cook": [42, "cleaver", "", "walk_f", "throw_item"], "butler": [58, "maul", "", "walk_f", "overhead"],
	"doorman": [72, "hammer", "", "walk_f", "sword_3", "overhead"], "archivist": [62, "", "book", "idle", "sword_1", "super_pose"], "host": [66, "cane", "", "walk_f", "sword_1", "super_pose"], "librarian": [40, "lamp", "book", "talk", "use"]}

## The kit's "shoot" is for a gun: it is only aimed. A bow is lifted and drawn, and that is the warning.
const OWN: Dictionary = {"bow": {"kind": "move", "strike": "hand_r", "keys": [
	[0.0, {"base": "aim", "RW": [0.12, 1.00, -0.46], "LW": [0.02, 0.98, -0.38], "h": [8, -3, 0]}],
	[0.55, {"RW": [0.06, 1.66, -0.52], "LW": [0.00, 1.60, -0.36], "p": [0, -0.05, 0.05], "r": [-4, -34, 0], "c": [-8, 0, 0], "h": [-8, -3, 0]}, "hold"],
	[0.82, {"RW": [0.055, 1.36, -0.66], "LW": [-0.12, 1.40, -0.02], "el": [-1, 0.1, 0.5], "p": [0, -0.10, 0.02], "r": [2, -44, 0], "c": [0, -8, 0], "h": [2, -3, 0]}],
	[1.0, {"RW": [0.055, 1.34, -0.68], "LW": [-0.26, 1.38, 0.10], "p": [0, -0.10, 0.04]}, "hit"],
	[1.4, {"LW": [-0.46, 1.42, 0.16], "RW": [0.055, 1.44, -0.62], "r": [-2, -50, 0]}],
	[2.0, {"LW": [-0.40, 1.30, 0.12], "RW": [0.06, 1.36, -0.60]}],
	[3.0, {"base": "aim", "RW": [0.12, 1.00, -0.46], "LW": [0.02, 0.98, -0.38], "h": [8, -3, 0]}]]}}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RigClips.add(OWN)
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or only.has("hero"):
		await _hero()
	for id: String in CAST:
		if only.is_empty() or only.has(id):
			await _foe(id)
	for id: String in CasBeast.ALL:
		if only.is_empty() or only.has(id):
			var clips: Dictionary = CasBeast.CLIPS.duplicate(true)
			await _bake(id, CasBeast.build(id), clips, CasBeast.ALL[id].px, 1.8, {"": [CasBeast.ALL[id].get("turn", 22.0), DOWN]})
	quit()


func _hero() -> void:
	var names := {}
	var clips := HERO.duplicate(true)
	for c: String in HERO:
		names[c] = HERO_CLIPS.get(c, [c, ""])
	for c: String in MOVES:
		names[c] = MOVES[c]
		clips[c] = MOVE
	await _bake("hero", CasBody.build("hero", names), clips, 44, 1.82)


func _foe(id: String) -> void:
	var s: Array = CAST[id]
	var names := {"walk": [s[3], s[1], s[2]], "warn": [s[4], s[1], s[2]], "attack": [s[4], s[1], s[2]], "hit": ["hit_mid", s[1], s[2]], "ko": ["ko", "", ""], "idle": ["idle", s[1], s[2]]}
	var clips := FOE.duplicate(true)
	if s.size() > 5:
		clips.merge(LORD.duplicate(true))
		names.merge({"cast": [s[5], s[1], s[2]], "rush": ["shoulder", s[1], s[2]], "leap": ["flying_kick", s[1], s[2]], "pose": ["super_pose", s[1], s[2]]})
	await _bake(id, CasBody.build(id, names), clips, s[0], CasBody.LOOKS[id].height)


func _bake(id: String, body: Node3D, clips: Dictionary, high: int, metres: float, views: Dictionary = {"": [TURN, DOWN]}) -> void:
	var start := Time.get_ticks_msec()
	var turn: Array = views[""]
	var look := Basis(Vector3.UP, PI * 0.5 + deg_to_rad(turn[0])) * Basis(Vector3.RIGHT, -deg_to_rad(turn[1]))
	var px := high / metres
	var joints := {}
	var pose := func(clip: String, phase: String, t: float) -> void:
		body.call("snap", clip, phase, t)
		if body is CasBody:
			var all: Array = joints.get_or_add(clip, {}).get_or_add(phase, [])
			var one: Array[int] = []
			for j: String in ["head", "hips", "hand_r"]:
				var p: Vector3 = (body as CasBody).rig.joint(j)
				one.append(roundi(p.dot(look.x) * px))
				one.append(roundi(-p.dot(look.y) * px))
			all.append(one)
	var made: Dictionary = await SprBake.sheet(self, body, pose, {"height_px": high, "body_m": metres, "clips": clips, "views": views, "reach": 1.5, "width": 1024})
	made.json["joints"] = joints
	SprBake.save(made, OUT + id)
	print("%s: sheet %s, %.1f s" % [id, made.image.get_size(), (Time.get_ticks_msec() - start) / 1000.0])
