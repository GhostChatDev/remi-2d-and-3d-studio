extends Node3D
## The yard, light and camera, and the few words with the page around it: ready, how much is painted, and "light" for a weak phone.

const LEVELS: Dictionary = {         ## share of the screen's points in 3D; the shadow map in points, 0 = none
	"usual": {"scale": 0.8, "shadow": 2048},
	"light": {"scale": 0.55, "shadow": 0},
}
const ARM: float = 5.4               ## metres from the hero to the camera
const HIGH: float = 2.3

var people: RoomPeople
var sun := DirectionalLight3D.new()
var level: String = "usual"
var most := Vector2i.ZERO            ## the most draw calls and triangles in one picture
var _camera := Camera3D.new()
var _turn: float = 0.5               ## where the camera stands, radians
var _by_hand: float = 0.0            ## and what a finger adds
var _look := Vector3(0, 1.2, 5.0)
var _shown: int = 0
var _page: JavaScriptObject


func _ready() -> void:
	for word: String in OS.get_cmdline_user_args():
		if LEVELS.has(word):
			level = word
	var q: Dictionary = LEVELS[level]
	get_viewport().scaling_3d_scale = q.scale
	RenderingServer.directional_shadow_atlas_set_size(maxi(q.shadow, 256), true)
	add_child(RoomYard.build())
	_light(q.shadow > 0)
	people = RoomPeople.new(self)
	_camera.fov = 58.0
	_camera.far = 60.0
	add_child(_camera)
	_follow(1.0)
	if OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("Room3d")


func _light(shadow: bool) -> void:
	sun.rotation_degrees = Vector3(-48, 38, 0)
	sun.light_color = Color("ffe9c8")
	sun.light_energy = 1.5
	sun.shadow_enabled = shadow
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 26.0
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-3.4, 2.5, -6.7)
	lamp.light_color = Color("ffb85a")
	lamp.light_energy = 1.2
	lamp.omni_range = 6.0
	add_child(lamp)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("a9c3cc")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8f9cc0")
	e.ambient_light_energy = 0.55
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("a9c3cc")
	e.fog_depth_begin = 14.0
	e.fog_depth_end = 48.0
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)


func _physics_process(_delta: float) -> void:
	people.step()
	_turn += 0.0022
	_follow(0.10)


func _follow(part: float) -> void:
	_look = _look.lerp(people.hero.rig.position + Vector3(0, 1.15, 0), part)
	var a: float = _turn + _by_hand
	_camera.position = _look + Vector3(sin(a) * ARM, HIGH - 0.6, cos(a) * ARM)
	_camera.look_at(_look)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_by_hand -= (event as InputEventScreenDrag).relative.x * 0.006
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask:
		_by_hand -= (event as InputEventMouseMotion).relative.x * 0.006


## Every picture is told to the page, and only these are counted there: a yard that has died can not be called quick. It answers true when it has seen enough.
func _process(_delta: float) -> void:
	var now := Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))        # of the picture before this one
	most = most.max(now)
	_shown += 1
	if _page != null and _shown > 2 and _page.call("heard", now.x, now.y) == true:
		RenderingServer.render_loop_enabled = false           # the last picture stays behind the card; the phone may cool down
		set_physics_process(false)
		set_process(false)
