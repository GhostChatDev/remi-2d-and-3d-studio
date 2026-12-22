class_name NhWalker
extends CharacterBody3D
## One player of the haul. The host moves everybody by the buttons they send. The player's own machine does not wait: it moves
## its own body at once with the same code and is corrected softly when the host saw it differently.

const WALK: float = 3.0              # m a second
const RUN: float = 4.8
const CARRY: float = 2.3
const LOOKS: Array[String] = ["pip_arlo", "oda_ferrin", "unit_osric", "ren_hale"]
const COLORS: Array[Color] = [Color("#ffc27a"), Color("#5ff2c8"), Color("#8fb4ff"), Color("#ff8fa8")]
const SLACK: float = 0.22            # m a carrier may be off the place behind his handle
const KEEP: int = 90                 # own places remembered, steps

# told by the host
var id: int = 1
var title: String = ""
var place_no: int = 0
var net_pos := Vector3.ZERO
var net_vel := Vector3.ZERO
var net_yaw: float = 0.0
var hold: int = -1                   # handle, -1 = free hands
var ack: int = 0                     # the last input the host has used

# input, on the host for everybody, elsewhere only for the own body
var move := Vector2.ZERO             # x to the east, y to the south
var runs: bool = false
var grabs: int = 0                   # counts presses: a lost packet cannot lose one
var seq: int = 0

var mine: bool = false
var host: bool = false
var coil: NhLoad
var body: RigBody3
var speaker: NetSpeaker
var yaw: float = 0.0
var went := Vector3.ZERO             # the speed it really had in the last step
var corrected: float = 0.0           # metres of the last correction, for tests
var _grabs_seen: int = 0
var _past: Dictionary[int, Vector3] = {}
var _ack_seen: int = 0
var _walk_t: float = 0.0
var _hands: float = 0.0
var _tag: Label3D
var _silent: int = 0


static func make(data: Dictionary) -> NhWalker:
	var w := NhWalker.new()
	w.id = data.id
	w.name = "W%d" % absi(data.id) if data.id > 0 else "Bot%d" % absi(data.id)
	w.title = data.title
	w.place_no = data.place
	w.position = data.at
	w.net_pos = data.at
	w.collision_layer = 2
	w.collision_mask = 1 | 4
	w.floor_max_angle = deg_to_rad(40)
	w.floor_snap_length = 0.3
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.6
	shape.shape = capsule
	shape.position.y = 0.8
	w.add_child(shape)
	w.body = RigBody3.build(RigLooks.ALL[LOOKS[w.place_no % 4]])
	w.add_child(w.body)
	w._tag = Label3D.new()
	w._tag.text = w.title
	w._tag.font = NdUi.bold()
	w._tag.font_size = 44
	w._tag.pixel_size = 0.0042
	w._tag.outline_size = 12
	w._tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	w._tag.no_depth_test = true
	w._tag.modulate = COLORS[w.place_no % 4]
	w._tag.position.y = 2.15
	w.add_child(w._tag)
	w.speaker = NetSpeaker.new()
	w.speaker.position.y = 1.6
	w.add_child(w.speaker)
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	sync.replication_interval = 0.033
	sync.replication_config = NhWalker.shared(["net_pos", "net_vel", "net_yaw", "ack"], ["hold"])
	w.add_child(sync)
	return w


## `often` goes out all the time and may get lost, `rare` only on change and always arrives. Both come with the first picture of a late joiner.
static func shared(often: Array[String], rare: Array[String]) -> SceneReplicationConfig:
	var c := SceneReplicationConfig.new()
	for p in often + rare:
		var path := NodePath(p if p.contains(":") else ".:" + p)
		c.add_property(path)
		c.property_set_spawn(path, true)
		c.property_set_replication_mode(path, SceneReplicationConfig.REPLICATION_MODE_ALWAYS if often.has(p) else SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	return c


## The same step on the host and in the own guess.
func walk(delta: float) -> void:
	var wish := Vector3(move.x, 0, move.y).limit_length(1.0) * (CARRY if hold >= 0 else (RUN if runs else WALK))
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(wish, (9.0 if hold >= 0 else 24.0) * delta)
	collision_mask = 1 if hold >= 0 else 1 | 4
	var drag := Vector3.ZERO         # of this step alone: kept in the speed it would add up and swing the load round for ever
	if hold >= 0:                    # who carries stands behind the end of the load, and it holds back who runs ahead
		var to := coil.stand(hold) - global_position
		to.y = 0.0
		var far: float = to.length()
		if far > SLACK:
			drag = to / far * minf((far - SLACK) * 9.0, 3.0)
	var both := (flat + drag).limit_length(3.2) if hold >= 0 else flat
	velocity = Vector3(both.x, velocity.y - 14.0 * delta if not is_on_floor() else -0.5, both.z)
	move_and_slide()
	went = get_real_velocity()
	velocity -= Vector3(both.x - flat.x, 0, both.z - flat.z)
	if hold >= 0:
		var to := coil.handle(hold) - global_position
		yaw = lerp_angle(yaw, atan2(-to.x, -to.z), 0.25)
	elif move.length() > 0.1:
		yaw = lerp_angle(yaw, atan2(-move.x, -move.y), 0.22)


## Host: moves this one by its last buttons and looks after the grip.
func host_step(delta: float, taken: Array[int]) -> void:
	if grabs != _grabs_seen:
		_grabs_seen = grabs
		if hold >= 0:
			hold = -1
		else:
			hold = nearest_handle(taken)
	walk(delta)
	if hold >= 0 and not coil.pull(hold, global_position, went):
		hold = -1
	net_pos = global_position
	net_vel = went
	net_yaw = yaw
	ack = seq


## The free handle within reach, or -1.
func nearest_handle(taken: Array[int]) -> int:
	var best: int = -1
	var near: float = 1.25
	for i in NhLoad.HANDLES.size():
		var to := coil.handle(i) - global_position
		if taken.has(i) or absf(to.y - 0.6) > 1.0:
			continue
		var d := Vector2(to.x, to.z).length()
		if d < near:
			near = d
			best = i
	return best


## Own machine, not the host: walk at once, remember, and take in what the host says about an older step.
func own_step(delta: float) -> void:
	walk(delta)
	_past[seq] = global_position
	_past.erase(seq - KEEP)
	if ack == _ack_seen or not _past.has(ack):
		if ack > 0 and not _past.has(ack) and global_position.distance_to(net_pos) > 2.0:
			global_position = net_pos
		return
	_ack_seen = ack
	var off := net_pos - _past[ack]
	corrected = off.length()
	var part := off if corrected > 1.5 else off * 0.12
	global_position += part
	for s in _past:
		_past[s] += part


## Somebody else's body on a machine that is not the host.
func other_step() -> void:
	if global_position.distance_to(net_pos) > 3.0:
		global_position = net_pos
	went = net_vel
	global_position = global_position.lerp(net_pos + net_vel * 0.05, 0.3)
	yaw = lerp_angle(yaw, net_yaw, 0.3)


## Picture: legs by the way really gone, hands on the handle.
func show_step(delta: float) -> void:
	body.rotation.y = yaw
	var flat := Vector2(went.x, went.z)
	var speed: float = flat.length()
	var forward: bool = flat.dot(Vector2(-sin(yaw), -cos(yaw))) > -0.2
	_hands = move_toward(_hands, 1.0 if hold >= 0 else 0.0, 0.12)
	if hold >= 0:
		var h := coil.handle(hold)
		var side := coil.global_basis.x * 0.13
		if side.dot(global_basis.x.rotated(Vector3.UP, yaw)) < 0.0:
			side = -side
		body.hands(h - side, h + side, _hands)
	else:
		body.hands(body.joint("hand_l"), body.joint("hand_r"), 0.0)
	if speed < 0.25:
		_walk_t = 0.0
		body.pose("idle", "loop", fposmod(Time.get_ticks_msec() / 3000.0, 1.0))
	else:
		var clip := "run" if speed > 3.6 else ("walk" if forward else "walk_b")
		var before := _walk_t
		_walk_t = fposmod(_walk_t + speed * delta / maxf(absf(RigClips.stride(clip)), 0.3), 1.0)
		body.pose(clip, "loop", _walk_t)
		if int(before * 2.0) != int(_walk_t * 2.0):
			SndBox.play("step", global_position, 0.12)
	_silent = 0 if speaker.level > 0.02 else _silent + 1
	_tag.text = title + ("  )))" if _silent < 12 else "")
	_tag.visible = not mine
