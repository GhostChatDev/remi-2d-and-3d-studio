class_name StrBody
extends Node3D
## A RigBody3 for the bake: walks through a clip step by step, so hair, scarf and coat swing the way they do in motion,
## and gives each person an own way to stand (StrPoses).

const STEPS: int = 3               # steps of the body between two frames
const TOOLS: GDScript = preload("res://kit/sprite/tools/bake.gd")
const PIPE: Color = Color("ffb84a")

var body: RigBody3
var who: String = ""
var _clip: String = ""
var _phase: String = ""
var _t: float = 0.0
var _thing: String = ""


static func build(look: Dictionary) -> StrBody:
	StrPoses.add_clips()
	var b := StrBody.new()
	b.body = RigBody3.build(look)
	b.who = look.id
	b.body.style = StrPoses.style.bind(look.id)
	b.add_child(b.body)
	return b


func pose(clip: String, phase: String, t: float) -> void:
	var as_clip := StrPoses.source(who, clip)
	_hold(StrPoses.HOLD.get(who, {}).get(clip, ""))
	if clip != _clip or phase == "loop" and t < _t:
		body.snap(as_clip, phase, 0.0 if phase == "loop" else t)
		if phase == "loop":
			for i in 80:
				body.pose(as_clip, "loop", fmod(i / 40.0, 1.0))
	elif phase != _phase:
		body.pose(as_clip, phase, 0.0)
		_t = 0.0
	for i in STEPS:
		body.pose(as_clip, phase, lerpf(_t, t, (i + 1.0) / STEPS) if clip == _clip else t)
	_clip = clip
	_phase = phase
	_t = t


## The pipe is thinner than a pixel in truth; it is made as thick as two.
func _hold(thing: String) -> void:
	if thing == _thing:
		return
	_thing = thing
	var before := body.find_children("*", "MeshInstance3D", true, false)
	body.hold(thing, PIPE)
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if not before.has(m):
			m.mesh = TOOLS.thicken(m.mesh, m.transform.basis.get_scale(), 0.034)
