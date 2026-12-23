extends SceneTree
## The twelve people of the item `people` in the arena, under its own light and lens: all in stance, two faces, a fist, a blow that lands, and the plain body of the kit beside them.
## It needs a project with the kit `rig` and a stage, so it runs in the arcade, from the folder of the studio:
##   xvfb-run -a godot --path proof/arcade --rendering-driver opengl3 --audio-driver Dummy --resolution 320x180 -s "$PWD/shelf/demo/people12.gd"
## Words after "--": where the picture goes, the folder of the people.   Picture: people12.png.

const ROWS: Array = [["nahla", "mara", "kweku", "bohdan", "runa", "ilva"], ["sumi", "greer", "anselm", "tavita", "ramiro", "jun"]]
const LENS: float = 36.0                                   # that of the camera in a fight

var here: String = (get_script() as Script).resource_path.get_base_dir()
var folder: String = here.path_join("../art/shelf/people").simplify_path()
var sheet := Image.create(1920, 1120, false, Image.FORMAT_RGB8)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var words := OS.get_cmdline_user_args()
	var to: String = words[0] if words.size() > 0 else here.path_join("people12.png")
	if words.size() > 1:
		folder = words[1]
	var view: SubViewport
	for row in 2:
		view = _view(Vector2i(960, 640), ["temple", "foundry"][row])
		for i in 6:
			_stand(view, ROWS[row][i], Vector3((i - 2.5) * 0.70, 0, -0.40 if i % 2 == 0 else 0.10), -14.0 + 5.0 * i)
		await _shoot(view, Vector3(0, 0.98, 0), Vector3(0, 1.30, 4.6), LENS, Vector2i(960 * row, 0))
	view = _view(Vector2i(480, 480), "garden")
	_head(view, _stand(view, "mara", Vector3.ZERO, 0.0), 24.0)
	await _shoot(view, Vector3.ZERO, Vector3.ZERO, 0.0, Vector2i(0, 640))
	view = _view(Vector2i(480, 480), "temple")
	_head(view, _stand(view, "anselm", Vector3.ZERO, 0.0), -30.0)
	await _shoot(view, Vector3.ZERO, Vector3.ZERO, 0.0, Vector2i(480, 640))
	view = _view(Vector2i(320, 480), "garden")
	var fist := _stand(view, "bohdan", Vector3.ZERO, 0.0)
	fist.snap("jab_r", "active", 0.6)
	var at := fist.joint("hand_r")
	await _shoot(view, at, at + Vector3(-0.34, 0.10, 0.52), 24.0, Vector2i(960, 640))
	view = _view(Vector2i(640, 480), "foundry")
	var strong := _stand(view, "runa", Vector3(0.62, 0, 0), -90.0)
	strong.snap("hook", "active", 0.7)
	RigFlesh.face(strong, "grit", 0.9)
	var weak := _stand(view, "jun", Vector3(-0.42, 0, 0), 90.0)
	weak.snap("hit_high", "stun", 0.25)
	RigFlesh.face(weak, "pain", 1.0)
	RigFlesh.of(weak).sweat = 0.7
	_stand(view, "", Vector3(-1.45, 0, -0.35), 40.0)
	await _shoot(view, Vector3(-0.25, 0.98, 0), Vector3(-0.25, 1.25, 3.3), LENS, Vector2i(1280, 640))
	sheet.save_png(to)
	print("saved ", to)
	quit()


func _view(size: Vector2i, stage: String) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var place: Node3D = load("res://games/arena/stages/arn_stage.gd").make(stage)
	place.name = "Stage"
	view.add_child(place)
	return view


## turn: degrees away from the camera, which stands at +z. "" = the plain body of the kit.
func _stand(view: SubViewport, who: String, at: Vector3, turn: float) -> RigBody3:
	var path := folder.path_join(who + ".glb")
	var body := RigBody3.build(RigFlesh.look(path) if who != "" else RigLooks.ALL["ren_hale"])
	view.add_child(body)
	if who != "":
		RigFlesh.wear(body, path)
	body.position = at
	body.rotation_degrees.y = 180.0 + turn
	var stage: Node3D = view.get_node("Stage")
	body.material.set_shader_parameter("rim_color", stage.rim)
	body.material.set_shader_parameter("rim", 0.75)
	for i in 40:
		body.snap("guard_idle", "loop", fmod(absf(at.x), 1.0))
	return body


## A camera close to the head, `turn` degrees beside its look.
func _head(view: SubViewport, body: RigBody3, turn: float) -> void:
	var face: Basis = body.global_basis * body.solved().turn[RigBones.HEAD]
	var at: Vector3 = body.joint("head") + face * Vector3(0, 0.0, -0.02)
	var eye := Camera3D.new()
	eye.name = "Eye"
	view.add_child(eye)
	eye.fov = 24.0
	eye.look_at_from_position(at + (face * Vector3(sin(deg_to_rad(turn)), 0.05, -cos(deg_to_rad(turn)))) * 0.95, at)


func _shoot(view: SubViewport, at: Vector3, from: Vector3, lens: float, to: Vector2i) -> void:
	if not view.has_node("Eye"):
		var eye := Camera3D.new()
		view.add_child(eye)
		eye.fov = lens
		eye.look_at_from_position(from, at)
	for i in 6:
		await process_frame
	var im := view.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(im, Rect2i(Vector2i.ZERO, view.size), to)
	view.free()
