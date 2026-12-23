extends TestKit
## Base of the tests of this kit that need a picture: they start themselves again in a program that draws (xvfb-run). A machine without it checks nothing and says so.

const SIZE := Vector2i(320, 200)

var view: SubViewport
var world: Node3D
var camera: Camera3D


func run() -> void:
	if DisplayServer.get_name() != "headless":
		await seen()
		return
	await unseen()
	if OS.execute("sh", ["-c", "command -v xvfb-run"]) != 0:
		print("NOT CHECKED: no xvfb-run here, so nobody looked at the picture")
		check(OS.get_environment("CI") == "", "the build machine must have xvfb-run, or nobody looks")
		return
	var said := []
	OS.execute("xvfb-run", ["-a", OS.get_executable_path(), "--path", ProjectSettings.globalize_path("res://"), "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--resolution", "320x200", "-s", get_script().resource_path], said, true)
	print(said[0])
	check("RESULT: PASS" in said[0] and not "ERROR" in said[0] and not "FAIL:" in said[0], "the program that draws found all well")


## Overridden: what can be checked without a picture.
func unseen() -> void:
	pass


## Overridden: with a picture.
func seen() -> void:
	pass


## A new empty world with a camera; the old one goes.
func fresh(from := Vector3(0, 3, 5), to := Vector3(0, 0.5, 0)) -> void:
	if view != null:
		view.free()
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	world = Node3D.new()
	view.add_child(world)
	camera = Camera3D.new()
	camera.fov = 45.0
	world.add_child(camera)
	camera.look_at_from_position(from, to)


func thing(mesh: Mesh, at: Vector3, colour: Color, rough: float = 1.0, gloss: float = 0.0) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic_specular = gloss
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = at
	n.material_override = m
	world.add_child(n)
	return n


func shot() -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()


func colour_at(im: Image, place: Vector3) -> Color:
	var p := Vector2i(camera.unproject_position(place))
	return im.get_pixelv(p)


## The greatest step between two colours, 0 to 255.
static func apart(a: Color, b: Color) -> int:
	return maxi(absi(a.r8 - b.r8), maxi(absi(a.g8 - b.g8), absi(a.b8 - b.b8)))
