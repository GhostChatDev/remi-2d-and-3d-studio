class_name RunMachine
extends RunFoe
## The machines of the Hush: the padded tank, the gyro, the wall gun and the boat. Same order of warn, attack, recover as the
## men, but they do not stop for a hit, show how much is broken, and end in pieces, often with a man who runs for his life.

const MACHINES: Dictionary = {
	"tank": {"size": Vector2i(62, 44), "hp": 34, "points": 3000, "speed": 0.5, "range": Vector2(110, 160), "rest": 70, "touch": true, "pattern": {"type": "cannon", "warn": 40, "active": 16, "recover": 40}},
	"gyro": {"size": Vector2i(44, 26), "hp": 16, "points": 2000, "speed": 1.4, "flies": true, "range": Vector2(0, 160), "rest": 60, "pattern": {"type": "bombs", "warn": 26, "active": 110, "recover": 20}},
	"turret": {"size": Vector2i(24, 26), "hp": 9, "points": 800, "speed": 0.0, "range": Vector2(0, 230), "rest": 60, "pattern": {"type": "burst", "warn": 30, "active": 40, "recover": 30}},
	"boat": {"size": Vector2i(100, 34), "hp": 34, "points": 3000, "speed": 0.4, "flies": true, "range": Vector2(0, 260), "rest": 60, "pattern": {"type": "fan", "warn": 40, "active": 50, "recover": 40}}}

var full: int = 1
var gun: float = 0.0                   # angle of its gun, seen facing right
var kick: int = 0
var tilt: float = 0.0


static func machine(which: String, over: Dictionary = {}) -> RunMachine:
	var m := RunMachine.new()
	var base: Dictionary = {"touch": false, "sight": 300, "sight_y": 160, "weight": 0.0, "poise": 100000, "dead_steps": 46, "colour": Color("#9fb0b8")}
	m.setup(which, base.merged(MACHINES[which], true).merged(over, true))
	m.full = m.hp
	m.gift = over.get("gift", "")
	m.z_index = 3                          # behind the walker and the people
	m.data["touch"] = false                 # only while it rolls, see _brain
	return m


func hurt_part() -> int:
	return clampi(3 - ceili(hp * 3.0 / full), 0, 2)


func _think() -> void:
	kick = maxi(kick - 1, 0)
	if hp > 0 and hp * 3 < full and t % 11 == 0:
		RunFx.puff(position + Vector2(-facing * size.x * 0.3, -size.y))
	if kind in ["tank", "turret"] and st != "dead" and target() != null:
		var d := target_middle() - (position + Vector2(0, -size.y * 0.8))
		var wanted := clampf(Vector2(absf(d.x), d.y).angle(), -1.2, 0.5) if kind == "turret" else clampf(-0.25 - absf(d.x) / 400.0, -1.0, 0.1)
		gun = move_toward(gun, wanted, 0.03)
	match st:
		"sleep":
			if ActWorld.view().grow(30).intersects(box()):
				go("move")
				if kind == "gyro":
					SndBox.play("run_rotor", position)
		"dead": _fall_apart()
		_: super()


func _brain() -> void:
	match kind:
		"tank":
			super()
			data["touch"] = absf(vel.x) > 0.1
			if t % 26 == 1 and absf(vel.x) > 0.1:
				SndBox.play("run_engine", position, 0.05)
		"gyro": _hover(target_feet().x + 90.0 * (1.0 if position.x > target_feet().x else -1.0), ActWorld.view().position.y + 34.0 + _tone * 0.4)
		"boat": _hover(ActWorld.view().get_center().x + 90.0, home.y)
		_:
			if target() != null and data.get("brain", "") != "stiff":
				facing = 1 if target_feet().x > position.x else -1


func _hover(x: float, y: float) -> void:
	var goal := Vector2(x, y + sin(steps * 0.05) * 4.0)
	vel = vel.lerp(((goal - position) * 0.05).limit_length(float(data.speed)), 0.08)
	tilt = lerpf(tilt, clampf(vel.x * 0.14, -0.3, 0.3), 0.1)
	ghost = true
	move(vel)
	if target() != null:
		facing = 1 if target_feet().x > position.x else -1


func on_picture() -> bool:
	return ActWorld.view().intersection(box()).get_area() * 2 >= box().get_area()


func _ready_to_attack() -> bool:
	return rest_left <= 0 and target() != null and on_picture()


func _warn(p: Dictionary) -> void:
	super(p)
	data["touch"] = false
	if kind == "tank":
		RunFx.say(self, "SHHH...", 40, 64)


func _gun_mouth() -> Vector2:
	var at := Vector2(facing * 12, -46) if kind == "tank" else (Vector2(0, -14) if kind == "turret" else Vector2(facing * 30, -34))
	return position + at + _gun_way() * (34.0 if kind == "tank" else 20.0)


func _gun_way() -> Vector2:
	var v := Vector2.RIGHT.rotated(gun)
	return Vector2(v.x * facing, v.y)


func _run_pattern() -> void:
	match pattern.type:
		"cannon":
			vel.x = 0.0
			fall_and_move()
			if t == 0:
				kick = 12
				RunBomb.throw(get_parent(), _gun_mouth(), RunBomb.arc(_gun_mouth(), target_feet(), 64), {"team": ActBox.FOE, "owner_body": self, "art": "ball", "hops": 0, "radius": 24.0, "damage": 1})
				RunFx.show_at("flash_g", _gun_mouth(), facing < 0)
				RunFx.puff(_gun_mouth())
				SndBox.play("run_cannon", position)
				ActJuice.shake(0.35)
		"burst", "fan":
			if kind == "boat":
				_hover(ActWorld.view().get_center().x + 90.0, home.y)
			if t % 14 == 0 and t < 40:
				kick = 5
				var way := _gun_way() if kind == "turret" else (target_middle() - _gun_mouth()).normalized()
				for i in (1 if kind == "turret" else 3):
					var v := way.rotated((i - 1) * 0.28 if kind == "boat" else 0.0) * 2.0
					RunShots.here().fire(ActBox.FOE, _gun_mouth(), v, {"speed": 2.0, "size": 5, "damage": 1, "art": "orb", "owner": self, "life": 260})
				RunFx.show_at("flash_s", _gun_mouth(), facing < 0)
				SndBox.play("run_rifle", position, 0.1)
		"bombs":
			if t == 0:
				mem = {"to": -1.0 if position.x > target_feet().x else 1.0}
			vel = vel.lerp(Vector2(mem.to * 1.9, 0), 0.06)
			tilt = lerpf(tilt, vel.x * 0.14, 0.1)
			move(vel)
			facing = int(mem.to)
			if t > 14 and t % 24 == 0 and on_picture():
				RunBomb.throw(get_parent(), position + Vector2(0, 2), Vector2(vel.x * 0.5, 0.4), {"team": ActBox.FOE, "owner_body": self, "art": "bomb", "hops": 0, "radius": 20.0, "damage": 1, "turns": false, "size": Vector2i(8, 12)})
				SndBox.play("run_whee", position, 0.1)
	if t >= int(pattern.active) and st == "attack":
		go("recover")


func _return_home() -> void:
	if kind in ["gyro", "boat"]:
		_brain()
	elif kind == "tank":
		vel.x = 0.0
		fall_and_move()


func fall_and_move() -> void:
	if kind == "tank":
		vel.y = minf(vel.y + 0.25, 5.0)
		var x := position.x
		move(vel)
		walked += absf(position.x - x)
	elif kind == "gyro":
		_hover(position.x, position.y)


func take(hit: Dictionary) -> String:
	if st in ["dead", "sleep"]:
		return "miss"
	killer = hit.get("from") if is_instance_valid(hit.get("from")) else null
	hp -= int(hit.get("damage", 1))
	_flash = 4
	was_hit.emit(hit.get("damage", 1), "hit")
	if hp <= 0:
		_die(hit.get("dir", 1))
	return "hit"


func _die(dir: int) -> void:
	go("dead")
	hurt.on = false
	data["touch"] = false
	vel = Vector2(dir * 0.8, -1.2)
	if kind == "turret":
		data["dead_steps"] = 1
	elif kind != "gyro":
		RunFx.chain(Rect2(box()), 7, 6, -1)
	died.emit(self)


func _fall_apart() -> void:
	if kind == "gyro":
		ghost = false
		vel.y = minf(vel.y + 0.12, 4.0)
		tilt += 0.09
		move(vel)
		if t % 4 == 0:
			RunFx.show_at("boom_s", middle() + Vector2(sin(t) * 12, 0))
		if not on_floor and t < 200 and position.y < ActWorld.bottom():
			return
	elif t < int(data.dead_steps):
		if kind == "boat":
			position.y += t % 2
		return
	var kinds: Array = {"tank": ["bit_olive", "bit_steel", "wheel"], "gyro": ["bit_olive", "bit_steel"], "turret": ["bit_steel", "bit_red"], "boat": ["bit_steel", "bit_red", "bit_wood"]}[kind]
	RunFx.blast(ActBox.HERO, middle(), 30.0 if kind == "turret" else 48.0, 4)
	RunFx.scrap(middle(), kinds, 10 if kind == "turret" else 26, 4.6)
	if kind == "tank":
		RunFx.toss("tank_top2", 0, position - Vector2(0, 40), Vector2(-facing * 1.6, -6.0))
	if kind != "turret":
		var man := RunFoe.person("soldier", {"hp": 1})
		get_parent().add_child(man)
		man.place(position - Vector2(0, 10) if kind != "boat" else home + Vector2(0, -20))
		man.go("panic")
		RunFx.say(man, "MAMA!", 50)
		if gift != "":
			RunPickup.lay(get_parent(), gift, middle())
	queue_free()


func draw_shape() -> void:
	var tint := RunArt.WHITE_HOT if _flash > 2 else Color.WHITE
	var left := facing < 0
	var jolt := Vector2(randi_range(-1, 1), 0) if st == "dead" or (st == "warn" and t > 20) else Vector2.ZERO
	match kind:
		"tank":
			var n := hurt_part()
			var bob := Vector2(0, int(walked / 3.0) % 2)
			RunArt.along(self, "tank_gun", 0, jolt + bob + Vector2(facing * 12, -46) - _gun_way() * (kick * 0.6), _gun_way(), tint)
			RunArt.draw(self, "tank_top%d" % n, 0, jolt + bob + Vector2(0, -32), left, 0.0, tint)
			RunArt.draw(self, "tank%d" % n, int(walked / 2.0) * (1 if int(signf(vel.x)) == facing else -1) & 3, jolt, left, 0.0, tint)
			if st in ["recover", "warn"]:
				RunArt.person(self, "soldier", "laugh" if st == "recover" else "talk", "loop", fmod(steps / 30.0, 1.0), Vector2(-facing * 4, -36), left)
				RunArt.draw(self, "tank_top%d" % n, 0, jolt + bob + Vector2(0, -32), left, 0.0, tint)
			RunArt.draw(self, "tank_lid", 0, jolt + bob + Vector2(-facing * 8, -54), left, -facing * (1.5 if st in ["recover", "warn"] else 0.0), tint)
		"gyro":
			RunArt.draw(self, "gyro%d" % int(hp * 2 < full), 0, Vector2(0, -12), left, tilt, tint)
			RunArt.draw(self, "rotor", steps / 2 % 3, Vector2(-facing * 1, -30).rotated(tilt), false, tilt)
		"boat":
			var roll := sin(steps * 0.05) * 0.04
			RunArt.person(self, "soldier", "stand~f", "loop", fmod(steps / 40.0, 1.0), Vector2(facing * 8, -18), left)
			RunArt.draw(self, "boat%d" % int(hp * 2 < full), 0, jolt, left, roll, tint)
			RunArt.draw(self, "turret%d" % int(hp * 2 < full), 0, jolt + Vector2(facing * 30, -16), left, roll, tint)
		"turret":
			RunArt.along(self, "turret_gun", 0, jolt + Vector2(0, -14) - _gun_way() * kick * 0.6, _gun_way(), tint)
			RunArt.draw(self, "turret%d" % int(hp * 2 < full), 0, jolt, left, 0.0, tint)
