class_name WarBoss
extends WarFoe
## The last warden: three phases, each with its own list of attacks. Between two phases he cannot be hurt and throws everybody back.

signal phase_changed(number: int)

const CHANGE_STEPS: int = 110

var phase: int = 0
var centre: Vector3 = WarIsle.ARENA
var last: String = ""                ## never the same attack three times
var _twice: int = 0
var _leap_from := Vector3.ZERO
var _leap_to := Vector3.ZERO


func choose(d: float) -> Dictionary:
	var list: Array = []
	var ids: Array = data.phases[phase].use
	for id: String in ids:
		if id == last and _twice >= 1 and ids.size() > 1:
			continue
		list.append((data.attacks[id] as Dictionary).merged({"id": id}, true))
	return _roll_dice(list, d)


func blow(a: Dictionary) -> void:
	if a.has("id"):
		_twice = _twice + 1 if a.id == last else 0
		last = a.id
	super(a)
	if a.get("behind", false):
		_vanish()
	if a.has("leap"):
		_leap_from = global_position


## Gone in a cloud of sparks, back behind her: the warning is long, and its sound comes from the new place.
func _vanish() -> void:
	say("vanish", global_position + Vector3(0, 1, 0))
	var hero: WarActor = game.hero
	var spot: Vector3 = hero.global_position - hero.ahead() * 3.0
	var off: Vector3 = (Vector3(spot.x, centre.y, spot.z) - centre).limit_length(WarIsle.ARENA_R - 3.0)
	global_position = centre + off + Vector3(0, 0.15, 0)
	yaw = yaw_to(flat_to(hero.global_position))
	say("vanish", global_position + Vector3(0, 1, 0))


func _attack(hero: WarActor, way: Vector3, d: float) -> void:
	if attack.has("leap"):
		var first: int = attack.startup
		var up_from: int = first - 26
		if t == up_from:
			_leap_from = global_position
			_leap_to = hero.global_position - way.normalized() * 0.8
			_leap_to = global_position + (_leap_to - global_position).limit_length(attack.leap + 4.0)
			say("leap")
		if t > up_from and t <= first:
			var x: float = float(t - up_from) / 26.0
			global_position = _leap_from.lerp(_leap_to, x) + Vector3(0, sin(x * PI) * 3.4, 0)
			speed = Vector3.ZERO
	if attack.has("bolts") and t >= int(attack.startup) and (t - int(attack.startup)) % 9 == 0 and t < int(attack.startup) + int(attack.bolts) * 9:
		var around := Vector3(rng.randf_range(-3.5, 3.5), 0, rng.randf_range(-3.5, 3.5)) if t > int(attack.startup) else Vector3.ZERO
		shots.sky(hero.global_position + around, {"damage": 20, "knock": 6.0, "shake": 0.4, "freeze": 4, "name": data.name, "by": self, "down": true})
	super(hero, way, d)


func take(blow_now: Dictionary) -> String:
	if st == "change":
		return "missed"
	var how: String = super(blow_now)
	if not dead() and phase + 1 < (data.phases as Array).size() and float(hp) / hp_most <= float(data.phases[phase + 1].from):
		phase += 1
		_pace = data.phases[phase].pace
		poise = 0.0
		game.give_back(self)
		enter("change")
		phase_changed.emit(phase)
		say("roar")
	return how


func step() -> void:
	super()
	if st == "change":
		if t == 58:
			shots.ring(global_position, 9.0, {"damage": 8, "knock": 12.0, "shake": 0.6, "freeze": 6, "name": data.name, "by": self, "reach": 0.0})
			body.hold_own(_burning_sword(), Vector3(0, 0, -1.55))
			trail.color = Color(1.0, 0.62, 0.2, 0.95)
		if t >= CHANGE_STEPS:
			rest = 10
			enter("ring")


func _burning_sword() -> Node3D:
	var sword: Node3D = WarArms.make("greatsword")[0]
	var b := WarBuild.new(null, 3)
	b.glow = 2.2 if phase == 1 else 3.0
	var fire: Color = Color(1.0, 0.55, 0.16, 0.0) if phase == 1 else Color(0.55, 0.85, 1.0, 0.0)
	b.box(Vector3(0, 0, -0.82), Vector3(0.035, 0.17, 1.24), fire, Basis.IDENTITY, false, 0.015)
	sword.add_child(WarArms._node(b))
	return sword


func _show() -> void:
	if st == "change":
		show_pose("super_pose", "startup" if t < 50 else ("active" if t < 80 else "recovery"), t / 50.0 if t < 50 else (float(t - 50) / 30.0 if t < 80 else float(t - 80) / 30.0))
	elif st == "beaten":
		show_pose("war_kneel", "loop", fmod(t / 140.0, 1.0))
	elif st == "talk":
		show_pose("war_ready", "loop", fmod(t / 120.0, 1.0))
	else:
		super()
