class_name WarHero
extends WarMover
## The warden: a chain of three light blows, a heavy one, blows out of a run and in the air, roll, parry, draught, carrying stones.
## One state at a time; which button leads out of which state stands in _from_free and _from_attack.

var stamina: float = H.stamina
var stamina_wait: int = 0
var tired: bool = false              ## used up: nothing costly until a third is back
var flasks: int = H.flasks
var flasks_most: int = H.flasks
var lock: WarActor
var safe: int = 0                    ## steps nobody can hurt her
var chain: String = "light_1"        ## the blow that comes next
var chain_left: int = 0
var burning: bool = false            ## the third ember: heavy blows burn
var aim: float = 0.0
var reach_way: float = 0.0           ## how far this blow carries her
var target: WarActor
var last_hurt_by: String = ""
var counts: Dictionary = {"blows": 0, "parries": 0, "rolls": 0, "hurts": 0}
var _roll_way := Vector3.ZERO
var armed: bool = false
var _dodged: bool = false
var _look: float = 0.0


func _init() -> void:
	good = true


func born() -> void:
	setup(WarClips.looks()["hero"], 0.32)
	collision_layer = WarWorld.LAYER_HERO
	collision_mask = WarWorld.LAYER | WarWorld.LAYER_THING | WarWorld.LAYER_FOE
	arm(true)
	trail.color = Color(1.0, 0.86, 0.62, 0.75)
	make_sail(Color("e2482a"))
	hp_most = H.hp
	hp = hp_most


## The blade in her hand, or put away.
func arm(on: bool) -> void:
	if armed != on:
		armed = on
		body.hold("sword" if on else "", Color(0.92, 0.95, 1.0))


func step(inp: WarInput, cam_yaw: float) -> void:
	t += 1
	safe = maxi(safe - 1, 0)
	chain_left = maxi(chain_left - 1, 0)
	if chain_left == 0 and st != "attack":
		chain = "light_1"
	var stick: Vector2 = inp.stick()
	wish = Basis(Vector3.UP, cam_yaw) * Vector3(stick.x, 0, stick.y)
	if lock != null and (not is_instance_valid(lock) or lock.dead()):
		lock = null
	if held != null and not is_instance_valid(held):
		held = null
	_breathe(inp)
	match st:
		"free": _free(inp)
		"attack": _attack(inp)
		"roll": _roll(inp)
		"parry": _parry(inp)
		"climb": step_climb()
		"drink": _drink(inp)
		"land":
			_still()
			if t > 9 or inp.waits("war_roll"):
				enter("free")
		"hurt":
			_still()
			if t >= H.hurt_steps or (t > 9 and inp.waits("war_roll")):
				enter("free")
		"down":
			_still()
			if t >= 64:
				enter("free")
				safe = 20
		_: _still()
	if st != "climb":
		travel()
		_show()
	sail.visible = gliding


## Standing under a state: braking, gravity, no steering.
func _still() -> void:
	_aim_speed(Vector3.ZERO, 0.8)
	speed.y = maxf(speed.y - H.gravity_down / 60.0, -H.fall_most)
	floor_was = is_on_floor()


func _breathe(inp: WarInput) -> void:
	sprinting = sprinting and inp.held("war_roll") and wish.length() > 0.3 and held == null and not tired
	if sprinting and is_on_floor():
		spend(0.28)
	stamina_wait = maxi(stamina_wait - 1, 0)
	if stamina_wait == 0:
		stamina = minf(stamina + float(H.stamina_back), H.stamina)
	if tired and stamina > float(H.stamina) * 0.33:
		tired = false


func spend(much: float) -> void:
	stamina -= much
	stamina_wait = H.stamina_wait
	if stamina <= 0.0:
		stamina = 0.0
		tired = true
		say("tired")


func _free(inp: WarInput) -> void:
	var locked: bool = lock != null and held == null
	if locked and not sprinting and not gliding:
		turn_to(yaw_to(flat_to(lock.global_position)), 14.0)
	move_free(inp, locked)
	if not is_on_floor():
		var ledge: Vector3 = find_ledge()
		if ledge != Vector3.INF:
			start_climb(ledge)
			return
	_from_free(inp)


func _from_free(inp: WarInput) -> void:
	if held != null:
		return                   # the game asks for "throw" and "put down"
	if not is_on_floor():
		if inp.waits("war_light") and not tired:
			inp.take("war_light")
			gliding = false
			start_blow("air")
		return
	if inp.take("war_roll"):
		start_roll()
	elif inp.waits("war_parry") and not tired:
		inp.take("war_parry")
		start_parry()
	elif inp.waits("war_heavy") and not tired:
		inp.take("war_heavy")
		start_blow("heavy")
	elif inp.waits("war_light") and not tired:
		inp.take("war_light")
		start_blow("run" if sprinting or flat_speed() > float(H.run) + 0.6 else chain)
	elif flasks > 0 and hp < hp_most and inp.take("war_drink"):
		flasks -= 1
		enter("drink")
		say("drink")


## The blade helps a little: it turns to the foe the stick means and carries her into reach, never past it.
func start_blow(id: String) -> void:
	var a: Dictionary = WarData.HERO_ATTACKS[id]
	chain = a.then
	spend(a.cost)
	counts.blows += 1
	var way: Vector3 = wish.normalized() if wish.length() > 0.3 else ahead()
	target = lock if lock != null and flat_to(lock.global_position).length() < float(H.help_reach) + 1.5 else game.pick(global_position, way, float(H.help_reach) + (2.0 if id == "run" else 0.0), H.help_arc)
	aim = yaw_to(way)
	reach_way = float(a.step) * (0.75 if wish.length() > 0.3 else 0.3)
	if target != null:
		var to: Vector3 = flat_to(target.global_position)
		aim = yaw_to(to)
		reach_way = clampf(to.length() - radius - target.radius - 0.75, 0.0, float(a.step) * 1.25)
	sprinting = false
	begin(a)
	say("swing_heavy" if a.has("heavy") else "swing")


func _attack(inp: WarInput) -> void:
	var first: int = int(attack.startup)
	var hit_over: int = first + int(attack.active)
	if t <= 6:
		turn_to(aim, 34.0)
	if attack.clip == "sword_air" and not is_on_floor():
		_aim_speed(Vector3(speed.x, 0, speed.z) * 0.97, 1.0)
		speed.y = maxf(speed.y - H.gravity / 60.0, -H.fall_most) if t > 6 else maxf(speed.y, 0.0)
	else:
		var go: Vector3 = ahead() * lunge(reach_way)
		speed.x = go.x
		speed.z = go.z
		speed.y = maxf(speed.y - H.gravity_down / 60.0, -H.fall_most)
	if t > first and t <= hit_over:
		strike({"burn": burning and attack.has("heavy")})
	floor_was = is_on_floor()
	if t >= hit_over + int(attack.next):
		_from_attack(inp, t >= hit_over + int(attack.recovery) * 0.62)
	if st == "attack" and t >= WarData.steps_of(attack):
		chain_left = 14
		enter("free")


func _from_attack(inp: WarInput, late: bool) -> void:
	if is_on_floor() and inp.take("war_roll"):
		start_roll()
	elif is_on_floor() and inp.waits("war_parry") and not tired:
		inp.take("war_parry")
		start_parry()
	elif inp.waits("war_heavy") and not tired and is_on_floor():
		inp.take("war_heavy")
		start_blow("heavy")
	elif inp.waits("war_light") and not tired and is_on_floor():
		inp.take("war_light")
		start_blow(chain)
	elif late and (wish.length() > 0.3 or inp.waits("war_jump")):
		chain_left = 14
		enter("free")


func start_roll() -> void:
	if tired:
		return
	spend(H.roll_cost)
	counts.rolls += 1
	_roll_way = wish.normalized() if wish.length() > 0.3 else -ahead()
	if wish.length() > 0.3 or lock == null:
		yaw = yaw_to(_roll_way)
	_dodged = false
	collision_mask = WarWorld.LAYER | WarWorld.LAYER_THING
	enter("roll")
	say("roll", global_position)


func _roll(inp: WarInput) -> void:
	var x: float = float(t) / int(H.roll_steps)
	var fast: float = float(H.roll_speed) * (1.0 - 0.62 * x * x)
	speed.x = _roll_way.x * fast
	speed.z = _roll_way.z * fast
	speed.y = maxf(speed.y - H.gravity_down / 60.0, -H.fall_most)
	floor_was = is_on_floor()
	if t >= H.roll_cancel:
		if inp.waits("war_light") and not tired and is_on_floor():
			inp.take("war_light")
			_end_roll()
			start_blow("run")
			return
		if inp.waits("war_parry") or inp.waits("war_jump"):
			_end_roll()
			enter("free")
			return
	if t >= H.roll_steps:
		_end_roll()
		sprinting = inp.held("war_roll") and wish.length() > 0.3
		enter("free")


func _end_roll() -> void:
	collision_mask = WarWorld.LAYER | WarWorld.LAYER_THING | WarWorld.LAYER_FOE


func rolls_safe() -> bool:
	var s: Vector2i = H.roll_safe
	return st == "roll" and t >= s.x and t <= s.y


func start_parry() -> void:
	spend(H.parry_cost)
	if lock != null:
		yaw = yaw_to(flat_to(lock.global_position))
	else:
		var near: WarActor = game.pick(global_position, ahead(), 4.0, 100.0)
		if near != null:
			yaw = yaw_to(flat_to(near.global_position))
	enter("parry")
	say("ready")


func parry_open() -> bool:
	return st == "parry" and t >= int(H.parry_from) and t <= int(H.parry_to)


func _parry(inp: WarInput) -> void:
	_still()
	if t > int(H.parry_to) + 4 and inp.take("war_roll"):
		start_roll()
	elif t >= H.parry_steps:
		enter("free")


func _drink(inp: WarInput) -> void:
	move_free(inp, true)
	if t == int(H.drink_at):
		hp = mini(hp + int(H.drink_hp), hp_most)
		say("heal")
	if t >= int(H.drink_steps):
		enter("free")
	elif t > int(H.drink_at) and inp.take("war_roll"):
		start_roll()


func hit_done(other: WarActor, how: String) -> void:
	var at: Vector3 = other.global_position + Vector3(0, 1.15 * other.size, 0) - flat_to(other.global_position).normalized() * other.radius
	say("hit" if how == "hit" else "blocked", at, {"heavy": int(attack.damage) >= 20, "shake": attack.shake, "way": ahead()})


func take(blow: Dictionary) -> String:
	if dead() or safe > 0 or st in ["talk", "rest", "climb", "down"]:
		return "missed"
	if rolls_safe():
		if not _dodged:
			_dodged = true
			say("dodge")
		return "missed"
	var by: WarActor = blow.get("by")
	if parry_open() and (blow.get("bolt", false) or ahead().dot(-(blow.way as Vector3)) > -0.1):
		counts.parries += 1
		stamina = minf(stamina + 34.0, H.stamina)
		tired = false
		enter("free")
		safe = 12
		say("parry", global_position + Vector3(0, 1.25, 0) + ahead() * 0.6)
		if by != null and not blow.get("bolt", false):
			by.call("parried", self)
		return "parry"
	_hurt(blow)
	return "hit"


func _hurt(blow: Dictionary) -> void:
	hp = maxi(hp - int(blow.damage), 0)
	counts.hurts += 1
	last_hurt_by = blow.get("name", "")
	flash = 1.0
	gliding = false
	sprinting = false
	_end_roll()
	knock = (blow.way as Vector3) * float(blow.knock)
	speed = Vector3.ZERO
	safe = int(H.safe_after) + int(H.hurt_steps)
	say("hurt", Vector3.INF, {"shake": blow.shake, "much": blow.damage})
	if hp <= 0:
		enter("dead")
		lock = null
		say("die")
	elif blow.get("down", false):
		enter("down")
	else:
		enter("hurt")


## Pain without a foe: the sea, a bolt from the sky.
func lose(much: int, why: String) -> void:
	_hurt({"damage": much, "way": Vector3.ZERO, "knock": 0.0, "shake": 0.3, "name": why})


func rest_up() -> void:
	hp = hp_most
	flasks = flasks_most
	stamina = H.stamina
	tired = false


func _show() -> void:
	_look = 0.0
	match st:
		"attack": show_attack()
		"roll":
			var x: float = float(t) / int(H.roll_steps)
			if lock != null and _roll_way.dot(ahead()) < -0.3 and wish.length() < 0.3:
				show_pose("backdash", ["startup", "active", "recovery"][clampi(int(x * 3.0), 0, 2)], fmod(x * 3.0, 1.0))
			else:
				show_pose("roll", ["startup", "active", "recovery"][0 if x < 0.16 else (1 if x < 0.72 else 2)], x / 0.16 if x < 0.16 else ((x - 0.16) / 0.56 if x < 0.72 else (x - 0.72) / 0.28))
		"parry":
			if t <= 3:
				show_pose("war_parry", "startup", t / 3.0)
			elif t <= int(H.parry_to):
				show_pose("war_parry", "active", float(t - 3) / (int(H.parry_to) - 3))
			else:
				show_pose("war_parry", "recovery", float(t - int(H.parry_to)) / (int(H.parry_steps) - int(H.parry_to)))
		"drink":
			var at: int = H.drink_at
			show_pose("war_drink", "startup" if t < 14 else ("active" if t < at + 6 else "recovery"), t / 14.0 if t < 14 else (float(t - 14) / (at - 8) if t < at + 6 else float(t - at - 6) / (int(H.drink_steps) - at - 6)))
		"land": show_pose("land", "active", t / 9.0)
		"hurt": show_pose("hit_mid", "stun", float(t) / int(H.hurt_steps))
		"down":
			if t < 38:
				show_pose("knockdown", "stun", t / 38.0)
			else:
				show_pose("get_up", ["startup", "active", "recovery"][clampi((t - 38) / 9, 0, 2)], fmod((t - 38) / 9.0, 1.0))
		"dead": show_pose("ko", "stun", minf(t / 46.0, 1.0))
		"rest": show_pose("war_kneel", "loop", fmod(t / 110.0, 1.0))
		"talk": show_pose("idle", "loop", fmod(t / 100.0, 1.0))
		_: _show_free()
	if not (st == "free" and is_on_floor()):
		twist = move_toward(twist, 0.0, 0.25)


func _show_free() -> void:
	if gliding:
		show_pose("war_glide", "loop", fmod(t / 80.0, 1.0))
	elif not is_on_floor() and coyote < int(H.coyote) - 2:
		if speed.y > 0.0:
			show_pose("jump", "active", clampf(1.0 - speed.y / H.jump, 0.0, 1.0))
		else:
			show_pose("fall", "loop", fmod(t / 40.0, 1.0))
	elif flat_speed() > 0.5:
		_show_run()
	elif held != null:
		show_pose("war_carry", "loop", fmod(t / 100.0, 1.0))
	else:
		twist = move_toward(twist, 0.0, 0.2)
		show_pose("war_ready" if lock != null or game.hot else "idle", "loop", fmod(t / 110.0, 1.0))


## Eyes on the foe, legs where they must go: the hips turn towards the way, and backwards the run plays in reverse.
func _show_run() -> void:
	var way: float = wrapf(yaw_to(Vector3(speed.x, 0, speed.z)) - yaw, -PI, PI)
	var back: bool = absf(way) > deg_to_rad(105.0)
	if back:
		way = wrapf(way + PI, -PI, PI)
	twist = move_toward(twist, way * 0.75, 0.22)
	var made: float = flat_speed() / 60.0 * (-1.0 if back else 1.0)
	if held != null:
		show_walk("war_carry_walk", made)
	else:
		show_walk("run" if flat_speed() > 3.3 else "walk", made)
