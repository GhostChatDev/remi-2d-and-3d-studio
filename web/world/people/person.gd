class_name CityPerson
extends Node3D
## One person of the city: a made .glb with skin, hair and clothes, moves, a face that blinks and feels, and a far version.
## Faces -Z like every body of the studio. Feet stand at the origin.
##   var p := CityPerson.make("hero"); add_child(p); p.move("walk"); p.look("smile")
## With the light bodies of light/ beside it, a person gets lighter with the distance by itself; make("hero", "low") asks for one of them.

const NEAR_TO: float = 11.0        ## metres: nearer than this the fine body is shown
const SLOW_FROM: float = 22.0      ## metres: from here the bones move only every third frame
const GONE_AT: float = 90.0        ## metres: from here nobody is drawn
const FEEL: Dictionary = {
	"calm": {}, "smile": {"smile": 0.85}, "glad": {"smile": 1.0, "talk": 0.25}, "angry": {"anger": 1.0},
	"worried": {"worry": 0.9}, "sad": {"worry": 1.0, "blink": 0.18}, "tired": {"blink": 0.22}, "surprised": {"worry": 0.5, "round": 0.4}}

static var folder: String = ""     ## where the .glb files are; empty = "made" beside this script
static var _scenes: Dictionary = {}
static var _facts: Dictionary = {}
static var _shaders: Dictionary = {}

var id: String = ""
var facts: Dictionary = {}         ## what the maker wrote down: height, triangles, speed of walk and run
var player: AnimationPlayer
var bones: Skeleton3D
var head: MeshInstance3D
var body: MeshInstance3D
var far: MeshInstance3D
var talking: bool = false          ## the mouth moves as in talk
var blinks: bool = true
var mood: String = "calm"
var now_move: String = ""

var _shape: Dictionary = {}        ## name -> number of the face shape
var _face: Dictionary = {}         ## name -> strength now
var _want: Dictionary = {}
var _next_blink: float = 1.0
var _blink: float = -1.0
var _said: float = 0.0
var _skip: int = 0
var _owed: float = 0.0
var _dice := RandomNumberGenerator.new()
var _eyes_at: Node3D
var _head_turn := Vector2.ZERO
var _near_to: float = NEAR_TO
var _gone_at: float = GONE_AT
var _zooms: bool = false           ## light bodies: a long lens counts like coming nearer


## size: "" = the distance chooses; "near", "middle", "low" or "far" = always this one (needs the files of light/).
static func make(who: String, size: String = "") -> CityPerson:
	var p := CityPerson.new()
	p.name = who.capitalize()
	p._build(who)
	var l := _light()
	if l != null and l.call("has", who):
		l.call("dress", p, size)
	return p


## The script of the light bodies, if it was copied too.
static func _light() -> Script:
	var path := (CityPerson as Script).resource_path.get_base_dir() + "/light/city_light.gd"
	return load(path) if ResourceLoader.exists(path) else null


## How far the fine body and the person are shown. CityLight.dress says it, with the distances of the machine.
func reach(near_to: float, gone_at: float) -> void:
	_near_to = near_to
	_gone_at = gone_at
	_zooms = true


## Everyone who was made.
static func all() -> PackedStringArray:
	return PackedStringArray(_book().keys())


## Plays a move by name ("idle", "walk", "run", "talk", "listen"), blending over from the one before.
func move(what: String, blend: float = 0.25, speed: float = 1.0) -> void:
	if player == null or not player.has_animation(what):
		return
	now_move = what
	talking = what == "talk"
	player.play(what, blend, speed)


## Metres a second at which the feet of a move stand still on the ground.
func pace(what: String) -> float:
	return float((facts.get("moves", {}) as Dictionary).get(what, {}).get("speed", 0.0))


## Stands still in a move, at a share of it (0..1). For pictures and tests.
func pose(what: String, at: float = 0.0) -> void:
	if player == null or not player.has_animation(what):
		return
	now_move = what
	player.play(what, 0.0)
	player.seek(player.get_animation(what).length * fposmod(at, 1.0), true)
	player.pause()


## A feeling on the face: calm, smile, glad, angry, worried, sad, tired, surprised.
func look(feeling: String, strength: float = 1.0) -> void:
	mood = feeling
	_want.clear()
	var f: Dictionary = facts.get("rest", {}) if feeling == "calm" else FEEL.get(feeling, {})   # everyone has a calm face of their own
	for k: String in f:
		_want[k] = float(f[k]) * strength


## The same at once, without the slow change. For pictures.
func look_now(feeling: String, strength: float = 1.0) -> void:
	look(feeling, strength)
	for k: String in _shape:
		_set_shape(k, float(_want.get(k, 0.0)))


## Eyes and head follow a thing; null lets go.
func watch(what: Node3D) -> void:
	_eyes_at = what


func shape(which: String, strength: float) -> void:
	_want[which] = strength
	_set_shape(which, strength)


func triangles(far_one: bool = false) -> int:
	return int(facts.get("far" if far_one else "near", 0))


# ---------------------------------------------------------------------------------------------------------------------

static func _home() -> String:
	return folder if folder != "" else (CityPerson as Script).resource_path.get_base_dir() + "/made"


static func _book() -> Dictionary:
	if _facts.is_empty():
		var f := FileAccess.open(_home() + "/people.json", FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_facts = d
	return _facts


static func _scene(who: String) -> PackedScene:
	if not _scenes.has(who):
		var path := _home() + "/" + who + ".glb"
		if ResourceLoader.exists(path):
			_scenes[who] = load(path)
		else:                                  # not taken in by the editor: read it as it is
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(path, st) != OK:
				push_error("No person " + path)
				return null
			var n: Node = doc.generate_scene(st)
			for c in n.find_children("*", "", true, false):
				c.owner = n
			var ps := PackedScene.new()
			ps.pack(n)
			n.free()
			_scenes[who] = ps
	return _scenes[who]


static func _shader(n: String) -> Shader:
	if not _shaders.has(n):
		_shaders[n] = load((CityPerson as Script).resource_path.get_base_dir() + "/" + n + ".gdshader")
	return _shaders[n]


static func _fine(n: String) -> Texture2D:
	var key := "tex_" + n
	if not _shaders.has(key):
		var path := _home() + "/" + n + ".png"
		if ResourceLoader.exists(path):
			_shaders[key] = load(path)
		else:
			var im := Image.load_from_file(path)
			if im != null:
				im.generate_mipmaps()
				_shaders[key] = ImageTexture.create_from_image(im)
			else:
				_shaders[key] = null
	return _shaders[key]


func _build(who: String) -> void:
	id = who
	facts = _book().get(who, {})
	_dice.seed = who.hash()
	_next_blink = _dice.randf_range(0.4, 3.5)
	var s := _scene(who)
	if s == null:
		return
	var n: Node3D = s.instantiate()
	n.rotation.y = PI                          # the file faces +Z
	add_child(n)
	player = n.find_children("*", "AnimationPlayer", true, false)[0]
	bones = n.find_children("*", "Skeleton3D", true, false)[0]
	for a in player.get_animation_list():
		player.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		match String(m.name).to_lower():
			"head": head = m
			"body": body = m
			"far": far = m
	for m: MeshInstance3D in [head, body]:
		m.visibility_range_end = NEAR_TO
		m.visibility_range_end_margin = 0.5
		for i in m.mesh.get_surface_count():
			_dress(m, i)
	far.visibility_range_begin = NEAR_TO
	far.visibility_range_begin_margin = 0.5
	far.visibility_range_end = GONE_AT
	for m: MeshInstance3D in [head, body, far]:    # the engine measures to the middle of this box: one box for all three, else a head loses its body for some steps
		m.custom_aabb = AABB(Vector3(-0.9, -0.1, -0.9), Vector3(1.8, 2.2, 1.8))
	var fm := far.mesh.surface_get_material(0) as BaseMaterial3D
	if fm != null:
		fm.vertex_color_use_as_albedo = false
		fm.metallic_specular = 0.25
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in head.mesh.get_blend_shape_count():
		_shape[String(head.mesh.get_blend_shape_name(i))] = i
		_face[String(head.mesh.get_blend_shape_name(i))] = 0.0
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	move("idle", 0.0)
	player.seek(_dice.randf() * player.get_animation("idle").length, true)


## Puts our own shaders in place of the plain materials of the file.
func _dress(m: MeshInstance3D, i: int) -> void:
	var old := m.mesh.surface_get_material(i) as BaseMaterial3D
	if old == null:
		return
	var what := old.resource_name.to_lower()
	var key := id + "/" + what
	if not _shaders.has(key):
		var o := ShaderMaterial.new()
		o.shader = _shader(what)
		match what:
			"skin":
				o.set_shader_parameter("skin", old.albedo_texture)
				o.set_shader_parameter("bumps", old.normal_texture)
				o.set_shader_parameter("rough", old.roughness_texture)
				o.set_shader_parameter("pores", _fine("fine_skin"))
			"cloth":
				o.set_shader_parameter("cloth", old.albedo_texture)
				o.set_shader_parameter("bumps", old.normal_texture)
				o.set_shader_parameter("orm", old.roughness_texture)
				o.set_shader_parameter("fine_leather", _fine("fine_leather"))
				o.set_shader_parameter("fine_weave", _fine("fine_weave"))
				o.set_shader_parameter("per_metre", float(facts.get("per_metre", 0.3)))
			"hair", "soft":
				o.set_shader_parameter("hair", old.albedo_texture)
				if what == "hair":              # a second, see-through turn for the soft ends of the strands
					var e := ShaderMaterial.new()
					e.shader = _shader("hair_edge")
					e.set_shader_parameter("hair", old.albedo_texture)
					o.next_pass = e
			_:
				o = null
		_shaders[key] = o
	if _shaders[key] != null:
		m.set_surface_override_material(i, _shaders[key])


func _set_shape(k: String, v: float) -> void:
	if _shape.has(k) and absf(float(_face[k]) - v) > 0.002:
		_face[k] = v
		head.set_blend_shape_value(_shape[k], clampf(v, 0.0, 1.0))
		if k == "talk" or k == "round":
			head.set_instance_shader_parameter("mouth_open", clampf(maxf(float(_face["talk"]), float(_face["round"]) * 0.7) * 1.3, 0.0, 1.0))


func _process(dt: float) -> void:
	if player == null:
		return
	var cam := get_viewport().get_camera_3d()
	var dist := cam.global_position.distance_to(global_position) if cam != null else 0.0
	if _zooms and cam != null:
		dist *= tan(deg_to_rad(cam.fov) / 2.0) / 0.57735
	_owed += dt
	if dist > (_gone_at * 1.1 if _zooms else _gone_at + 5.0):
		return
	_skip = (_skip + 1) % 3
	if dist > SLOW_FROM and _skip != 0:
		return
	if player.is_playing():
		player.advance(_owed)
	if dist < (_near_to * 1.1 if _zooms else _near_to + 1.0):
		_live(_owed)
	_owed = 0.0


## Blinking, feelings, the mouth in talk, eyes on a goal.
func _live(dt: float) -> void:
	for k: String in _shape:
		if k == "blink" and _blink >= 0.0:
			continue
		var goal := float(_want.get(k, 0.0))
		if talking and k == "talk":
			_said += dt
			var a := sin(_said * 17.0) * 0.5 + sin(_said * 11.3 + 1.0) * 0.5
			var rest := smoothstep(-0.55, 0.0, sin(_said * 1.9) + 0.45 * sin(_said * 0.83))
			goal = maxf(goal, clampf(0.35 + 0.55 * a, 0.0, 0.9) * rest)
		elif talking and k == "round":
			goal = maxf(goal, clampf(sin(_said * 6.1 + 2.0) - 0.35, 0.0, 0.6))
		_set_shape(k, lerpf(float(_face[k]), goal, 1.0 - exp(-dt * (22.0 if talking else 7.0))))
	if blinks and _shape.has("blink"):
		if _blink < 0.0:
			_next_blink -= dt
			if _next_blink <= 0.0:
				_blink = 0.0
		else:
			_blink += dt / 0.19
			_set_shape("blink", maxf(float(_want.get("blink", 0.0)), sin(minf(_blink, 1.0) * PI)))
			if _blink >= 1.0:
				_blink = -1.0
				_next_blink = _dice.randf_range(1.6, 5.5) if _dice.randf() > 0.15 else 0.12
	if player.is_playing() and (_eyes_at != null or _head_turn.length() > 0.01):   # a paused body keeps its bones as they are
		_watch(dt)


func _watch(dt: float) -> void:
	var h := bones.find_bone("head")
	var g := Vector2.ZERO
	if _eyes_at != null:
		var at := bones.global_transform * bones.get_bone_global_pose(h)
		var to := (bones.global_basis.inverse() * (_eyes_at.global_position - at.origin - Vector3.UP * 0.08)).normalized()
		g = Vector2(clampf(atan2(to.x, to.z), -1.1, 1.1), clampf(-asin(to.y), -0.5, 0.5))
	_head_turn = _head_turn.lerp(g, 1.0 - exp(-dt * 5.0))
	var q := Quaternion(Vector3.UP, _head_turn.x * 0.62) * Quaternion(Vector3.RIGHT, _head_turn.y * 0.7)
	bones.set_bone_pose_rotation(h, q * bones.get_bone_pose_rotation(h))
	var e := Quaternion(Vector3.UP, _head_turn.x * 0.30) * Quaternion(Vector3.RIGHT, _head_turn.y * 0.25)
	for s: String in ["eye_l", "eye_r"]:
		bones.set_bone_pose_rotation(bones.find_bone(s), e)
