class_name Ending
extends Node3D
## Three short in-engine endings: a shot list, a camera and lights. The words are in the dialogue
## box, so the player reads at their own pace. Retry or closing the box ends it at once.

const EASE_SECONDS: float = 3.0
## which -> shots: [seconds before the next shot, camera from, camera to, look at, field of view, what happens]
const SHOTS: Dictionary = {
	"send": [[3.2, Vector3(-1.6, 1.5, 1.6), Vector3(-1.9, 1.8, 1.9), Vector3(-4.5, 2.2, 4.5), 45.0, "gate"],
		[99.0, Vector3(-3.0, 3.2, 3.2), Vector3(-1.5, 3.6, 0.5), Vector3(6.0, -1.0, -60.0), 38.0, "boat"]],
	"keep": [[3.2, Vector3(-1.6, 1.5, 1.6), Vector3(-1.9, 1.8, 1.9), Vector3(-4.5, 2.2, 4.5), 45.0, "gate"],
		[99.0, Vector3(1.0, 3.0, 4.2), Vector3(-0.5, 3.8, 5.2), Vector3(1.2, 0.6, -3.5), 55.0, "wall"]],
	"quiet": [[99.0, Vector3(1.5, 1.4, 0.5), Vector3(2.5, 2.6, -1.0), Vector3(-4.5, 1.8, 4.5), 50.0, "gate"]],
}

var yard: Yard
var camera: Camera3D
var playing: String = ""
var shot: int = 0
var clock: float = 0.0


func _init(p_yard: Yard) -> void:
	yard = p_yard


func _ready() -> void:
	camera = Camera3D.new()
	add_child(camera)
	yard.story.ending_started.connect(play)
	yard.story.box.finished.connect(stop)
	yard.game.run_started.connect(stop)


func play(which: String) -> void:
	playing = which
	yard.show_hud(false)
	_cut_to(0)
	camera.current = true


## Always leaves the finished state: lamps as they should be, the player's camera back.
func stop() -> void:
	if playing == "":
		return
	yard.show_hud(true)
	if yard.game.state == RunGame.State.WON:
		yard.art.set_night(1.0)
		yard.art.set_gate(1.0)
		yard.art.light_wall(YardArt.WALL_LAMPS if playing == "keep" else 0)
		yard.art.boat_light.visible = playing == "send"
	playing = ""
	yard.rig.camera.current = true


func _cut_to(index: int) -> void:
	shot = index
	clock = 0.0
	camera.fov = SHOTS[playing][shot][4]
	_process(0.0)


func _process(delta: float) -> void:
	if playing == "":
		return
	clock += delta
	var s: Array = SHOTS[playing][shot]
	var k := 1.0 if yard.rig.reduced_motion else smoothstep(0.0, 1.0, clock / (EASE_SECONDS * 2.0))
	camera.look_at_from_position((s[1] as Vector3).lerp(s[2], k), s[3])
	var t := clampf(clock / EASE_SECONDS, 0.0, 1.0)
	match s[5]:
		"gate":
			yard.art.set_gate(t)
			yard.art.set_night(t)
		"wall":
			yard.art.light_wall(int(t * YardArt.WALL_LAMPS))
		"boat":
			yard.art.boat_light.visible = t > 0.6
	if clock > s[0]:
		_cut_to(shot + 1)
