class_name Yard
extends Node3D
## The 3D test room, built from code: a 12 x 12 m yard, a 15 degree ramp, a corner wall,
## a 1 m reference cube, low edge walls, the player and the camera rig.
## Axes: +X right, +Y up, -Z forward (Godot's default). 1 unit = 1 metre.
## Collision layers: 1 = world (static), 2 = player.

const YARD_SIZE: float = 12.0
const RAMP_ANGLE: float = deg_to_rad(15.0)
const RAMP_LENGTH: float = 4.0
const CUBE_SIZE: float = 1.0
const WALL_HEIGHT: float = 2.5
const SPAWN: Vector3 = Vector3(0.0, YardPlayer.HEIGHT * 0.5 + 0.01, 0.0)

var player: YardPlayer
var rig: CameraRig
var game: RunGame
var story: YardStory
var dressed: bool = true   # false = the plain graybox
var art: YardArt
var ending: Ending
var sounds: Sounds


func _ready() -> void:
	InputSetup.setup()
	if not dressed:
		_add_light()
	# Floor: top surface at y = 0.
	_add_box("Floor", Vector3(YARD_SIZE, 0.2, YARD_SIZE), Vector3(0.0, -0.1, 0.0), Color("#4a5a4f"))
	# Low edge walls keep the player in the yard.
	var h := YARD_SIZE * 0.5
	_add_box("EdgeN", Vector3(YARD_SIZE, 1.0, 0.2), Vector3(0.0, 0.5, -h - 0.1), Color("#6b6b6b"))
	_add_box("EdgeS", Vector3(YARD_SIZE, 1.0, 0.2), Vector3(0.0, 0.5, h + 0.1), Color("#6b6b6b"))
	_add_box("EdgeW", Vector3(0.2, 1.0, YARD_SIZE), Vector3(-h - 0.1, 0.5, 0.0), Color("#6b6b6b"))
	_add_box("EdgeE", Vector3(0.2, 1.0, YARD_SIZE), Vector3(h + 0.1, 0.5, 0.0), Color("#6b6b6b"))
	# Corner wall: an L, 2.5 m high, in the +X +Z corner (x 2..6 along z = 5, and z 1..5.2 along x = 5).
	_add_box("CornerWallA", Vector3(4.0, WALL_HEIGHT, 0.4), Vector3(4.0, WALL_HEIGHT * 0.5, 5.0), Color("#8c5a44"))
	_add_box("CornerWallB", Vector3(0.4, WALL_HEIGHT, 4.2), Vector3(5.0, WALL_HEIGHT * 0.5, 3.1), Color("#8c5a44"))
	# Ramp: 2 m wide, 4 m long, tilted 15 degrees, rising towards -Z; low end on the floor.
	var ramp := _add_box("Ramp", Vector3(2.0, 0.2, RAMP_LENGTH), Vector3.ZERO, Color("#c9b27c"))
	ramp.rotation.x = RAMP_ANGLE
	var rise := RAMP_LENGTH * 0.5 * sin(RAMP_ANGLE)
	ramp.position = Vector3(-3.5, rise - 0.1 * cos(RAMP_ANGLE), -2.5)
	# 1 m reference cube.
	_add_box("ReferenceCube", Vector3.ONE * CUBE_SIZE, Vector3(-3.5, CUBE_SIZE * 0.5, 3.0), Color("#3a7bd5"))

	player = YardPlayer.new()
	player.name = "Player"
	player.position = SPAWN
	add_child(player)
	rig = CameraRig.new(player)
	rig.name = "CameraRig"
	add_child(rig)
	var touch := TouchControls.new(player, rig)
	touch.name = "TouchControls"
	add_child(touch)
	game = RunGame.new(player)
	game.name = "RunGame"
	add_child(game)
	story = YardStory.new(player, game)
	story.name = "YardStory"
	add_child(story)
	if dressed:
		art = YardArt.new(self)
		art.name = "Art"
		add_child(art)
		ending = Ending.new(self)
		add_child(ending)
		sounds = Sounds.new(self)
		add_child(sounds)


## Goal, wins and quest line. Off on the title screen and while an ending plays.
func show_hud(on: bool) -> void:
	game.label.visible = on
	story.quest.visible = on


func _add_box(box_name: String, size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = box_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	body.add_child(mesh)
	add_child(body)
	return body


func _add_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1d2430")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8090a0")
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
