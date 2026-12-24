class_name MapJoins
extends Node2D
## How Mote comes along: the lamp rattles, the glass springs, she shoots out in a crooked bow with a tail of light behind her, knocks against Old Cedar, is dizzy, and sits down on his point as if that had been the plan.
## He follows her with his eyes. MapMoments counts the steps:  joins.step(t)

const RATTLES: int = 52                  # steps until the glass springs
const FLIES: int = 128                   # steps of her way
const FALLS: int = 34                    # from the knock until she catches herself
const SITS: int = 262                    # from here on she sits
const LAST: int = 390
const TAIL: int = 34
const LIGHT: Color = Color(1.0, 0.80, 0.42)

var stage: MapStage
var _mote: CmbMote
var _from: Vector2
var _hit: Vector2
var _tail: Array[Vector2] = []
var _knock: int = RATTLES + FLIES


static func of(s: MapStage) -> MapJoins:
	var j := MapJoins.new()
	j.stage = s
	j._mote = s.scene.mote
	var sits: Array = s.row.get("mote_sits", [0, 0])
	j._from = s.floor_at(sits[0]) + Vector2(0, -float(sits[1]))
	j._mote.process_mode = Node.PROCESS_MODE_DISABLED
	s.mote_skin.process_mode = Node.PROCESS_MODE_ALWAYS
	j.z_as_relative = false
	j.z_index = 20
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	j.material = m
	s.place.add_child(j)
	return j


func _tip() -> Vector2:
	return stage.skin.look_points().get("tip", stage.remi.position + Vector2(0, -260))


func step(t: int) -> void:
	var was := _mote.position
	var skin := stage.skin
	if t == 1:
		skin.mood = "surprised"
		ActWorld.camera.compose((_from + stage.remi.position) * 0.5 + Vector2(0, -60), Vector2(0.5, 0.56), 70)
	if t < RATTLES:
		var much := float(t) / RATTLES
		_mote.position = _from + Vector2(sin(t * 2.3), cos(t * 3.1)) * 7.0 * much * much
		if t in [12, 24, 33, 40, 46]:
			MapSounds.play("tick", _from, 0.2)
			stage.place.life.push(_from + Vector2(0, 246), 200.0, 0.8 if t % 2 == 0 else -0.8)
	elif t < _knock:
		_flies(t - RATTLES)
	elif t < _knock + FALLS:
		_falls(t - _knock)
	else:
		_settles(t)
	_mote.vel = _mote.position - was
	var far := _mote.position - (stage.remi.position + Vector2(0, -190))
	if t > RATTLES and t < _knock and absf(far.x) > 90.0:
		stage.remi.facing = int(signf(far.x))
	skin.body.gaze = Vector2(0.2, clampf(-far.y / 260.0, -0.6, 0.9)) if t < SITS + 60 else Vector2(0.1, 0.45)
	if t > RATTLES and _mote.vel.length() > 2.0:
		_tail.append(_mote.position + Vector2(0, -20))
	elif not _tail.is_empty():
		_tail.pop_front()
	if _tail.size() > TAIL:
		_tail.pop_front()
	queue_redraw()


func _flies(n: int) -> void:
	if n == 0:
		_hit = _tip()
		MapSounds.play("burst", _from)
		MapSounds.voice("mote", "angry")
		MapHusk.bursts(stage, _from, MapHusk.GLASS)
		_mote.flash = 10
		ActJuice.shake(0.25)
	var over := stage.remi.position + Vector2(0, -250)
	var way: Array[Vector2] = [_from, _from + Vector2(-230, -250), over + Vector2(-260, -60), over + Vector2(-330, -330), over + Vector2(120, -420), over + Vector2(430, -210), over + Vector2(300, 20), _tip()]
	var u := clampf(float(n) / FLIES, 0.0, 1.0)
	u = u + 0.045 * sin(u * TAU * 2.0) * (1.0 - u)               # in jerks: she has not flown for a while
	var at := u * (way.size() - 1)
	var i := mini(int(at), way.size() - 2)
	_mote.position = way[i].cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, way.size() - 1)], at - i) + Vector2(sin(n * 0.7), cos(n * 0.9)) * 5.0


## Against the pencil: a dull knock, she tumbles a little way down and is offended.
func _falls(n: int) -> void:
	if n == 0:
		MapSounds.play("straw", _mote.position)
		MapSounds.voice("mote", "surprised")
		MapMote.of(stage.mote_skin).feels("scared")
		stage.skin.mood = "frightened"
		stage.feel.scratch(_mote.position, 1, Vector2(-1, 0))
		_hit = _mote.position
		ActJuice.shake(0.2)
	var u := float(n) / FALLS
	var side := signf(_from.x - stage.remi.position.x)
	_mote.position = _hit + Vector2(side * 120.0 * sin(u * PI * 0.5), -50.0 * sin(u * PI) + 110.0 * u * u)


func _settles(t: int) -> void:
	var goal := _tip() + Vector2(0, -34)
	if t < SITS:
		_mote.position = _mote.position.lerp(goal + Vector2(12.0 * sin(t * 0.3), 8.0 * cos(t * 0.23)), 0.075)
	else:
		_mote.position = _mote.position.lerp(goal, 0.3)
	if t == _knock + FALLS + 8:
		MapMote.of(stage.mote_skin).feels("offended")
		stage.skin.mood = "surprised"
		stage.remi.facing = int(signf(_from.x - stage.remi.position.x))
	if t == SITS + 12:
		MapMote.of(stage.mote_skin).feels("glad", 200)
		MapSounds.voice("mote", "glad")
	if t == SITS + 34:
		stage.skin.mood = "glad"
		MapSounds.voice("remi", "glad")


func ends() -> void:
	stage.skin.body.gaze = Vector2.ZERO
	stage.skin.mood = ""
	_mote.process_mode = Node.PROCESS_MODE_INHERIT
	_mote.vel = Vector2.ZERO
	queue_free()


## Her tail of light: broad and warm behind her, thin and gone at its end.
func _draw() -> void:
	for i in range(1, _tail.size()):
		var u := float(i) / _tail.size()
		draw_line(_tail[i - 1], _tail[i], Color(LIGHT, 0.14 * u), 46.0 * u, true)
		draw_line(_tail[i - 1], _tail[i], Color(LIGHT, 0.34 * u), 17.0 * u, true)
		draw_line(_tail[i - 1], _tail[i], Color(1.0, 0.95, 0.78, 0.8 * u * u), 5.0 * u, true)
		if i % 4 == 0:                             # sparks fall out of it
			draw_circle(_tail[i] + Vector2(9.0 * sin(i * 2.7), (1.0 - u) * 46.0), 2.0 + 2.5 * u, Color(1.0, 0.9, 0.6, 0.7 * u), true, -1.0, true)
