class_name WarFoe
extends WarActor
## A foe: sees, warns, walks up on baked ways, circles, asks for a token, strikes, steps back. All kinds share this file;
## what differs stands in WarData.FOES.

const LOSE: float = 30.0             ## metres from home at which a foe gives up
const NEW_WAY: int = 10              ## steps between two questions to the map

static var foes_made: int = 0

var kind: String
var data: Dictionary
var home := Vector3.ZERO
var home_yaw: float = 0.0
var agent: NavigationAgent3D
var rest: int = 0                    ## steps until the next attack may be asked for
var poise: float = 0.0
var hurts: int = 0                   ## times in a row pushed out of what it did
var open_left: int = 0
var ring_way: float = 1.0
var plan: Dictionary = {}            ## the attack it goes to its hero for
var asleep: bool = false             ## far away: no thinking, no moving bones
var asks: int = 0                    ## questions to the map, for the measurement
var shots: WarShots
var seen: bool = false
var rng := RandomNumberGenerator.new()
var _safe := Vector3.ZERO
var _reach_way: float = 0.0
var _shield: Node3D
var _stuck: int = 0                  ## steps since the last look whether it gets on
var _round_left: int = 0             ## steps it still walks sideways around what stands in its way
var _round: float = 1.0
var _was := Vector3.ZERO
var _pace: float = 1.0
var _lost: int = 0


static func make(a_kind: String, a_data: Dictionary, look: Dictionary) -> WarFoe:
	var f: WarFoe = WarBoss.new() if a_kind == "boss" else WarFoe.new()
	f.kind = a_kind
	f.data = a_data
	f.setup(look, a_data.radius, a_data.get("size", 1.0))
	f.hp_most = a_data.hp
	f.hp = a_data.hp
	f.collision_layer = WarWorld.LAYER_FOE
	f.collision_mask = WarWorld.LAYER | WarWorld.LAYER_THING | WarWorld.LAYER_HERO
	if a_data.arms == "sword":
		f.body.hold("sword", Color(0.75, 0.85, 0.9))
	else:
		var arm: Array = WarArms.make(a_data.arms)
		f.body.hold_own(arm[0], arm[1])
	if a_data.has("shield"):
		f._shield = WarArms.shield()
		f._shield.top_level = true
		f.add_child(f._shield)
	f.trail.color = Color(1.0, 0.45, 0.35, 0.8)
	var a := NavigationAgent3D.new()
	a.path_desired_distance = 0.7
	a.target_desired_distance = 0.5
	a.radius = float(a_data.radius) + 0.25
	a.height = 1.8
	a.neighbor_distance = 6.0
	a.max_neighbors = 5
	a.time_horizon_agents = 0.8
	a.max_speed = 8.0
	a.avoidance_enabled = true
	a.velocity_computed.connect(func(v: Vector3) -> void: f._safe = v)
	f.agent = a
	f.add_child(a)
	return f


func _exit_tree() -> void:
	if game != null:
		game.give_back(self)


func put(at: Vector3, a_yaw: float) -> void:
	home = at
	home_yaw = a_yaw
	position = at
	yaw = a_yaw
	rng.seed = hash(at)
	ring_way = 1.0 if rng.randf() < 0.5 else -1.0
	enter("idle")
	t = foes_made % 6                # not all of them look in the same step
	foes_made += 1
	_show()


func step() -> void:
	var hero: WarActor = game.hero
	var way: Vector3 = flat_to(hero.global_position)
	var d: float = way.length()
	asleep = d > 42.0 and st == "idle"
	visible = d < 75.0
	if asleep:
		return
	# one that stands and waits needs no 60 looks a second: it moves its bones every third step and does not ask the floor
	if st == "idle" and d > 14.0 and t > 30:
		t += 1
		if t % 3 == 0:
			_idle(hero, d)
			_show()
		return
	t += 1
	rest = maxi(rest - 1, 0)
	poise = maxf(poise - float(data.poise) / 240.0, 0.0)
	speed.x = 0.0
	speed.z = 0.0
	match st:
		"idle": _idle(hero, d)
		"notice":
			turn_to(yaw_to(way), 9.0)
			if t >= 24:
				enter("ring")
				rest = 20 + rng.randi() % 40
		"ring": _ring(hero, way, d)
		"come": _come(hero, way, d)
		"attack": _attack(hero, way, d)
		"back":
			turn_to(yaw_to(way), data.turn)
			var go: Vector3 = -ahead() * (6.5 * (1.0 - t / 22.0))
			speed.x = go.x
			speed.z = go.z
			if t >= 22:
				enter("ring")
		"hurt":
			if t >= 22:
				enter("back" if hurts >= 3 and not data.get("steady", false) else "ring")
				rest = mini(rest, 12)
		"open":
			open_left -= 1
			if open_left <= 0:
				enter("ring")
		"home": _go_home(d)
	speed.y = maxf(speed.y - 0.48, -20.0)
	travel()
	_keep_room()
	_show()
	if global_position.y < -14.0 or WarIsle.lost(global_position):
		_lost += 1
		if _lost > 20:
			hp = 0
			die(Vector3.ZERO)


## The engine's steering keeps them apart a step late, on another thread, and not at all while one lunges: who stands closer to another than
## their two bodies is eased away from it.
func _keep_room() -> void:
	for o: WarActor in game.foes:
		if o == self or not o is WarFoe or o.hp <= 0 or absf(o.global_position.y - global_position.y) > 1.0:
			continue
		var away := Vector3(global_position.x - o.global_position.x, 0.0, global_position.z - o.global_position.z)
		var d: float = away.length()
		var least: float = radius + o.radius
		if d < least:
			move_and_collide((away / d if d > 0.001 else Vector3(cos(t), 0.0, sin(t))) * minf((least - d) * 0.5, 0.12))


func fights() -> bool:
	return st in ["ring", "come", "attack", "back", "hurt", "open"]


func _idle(hero: WarActor, d: float) -> void:
	if hero.dead() or d > float(data.sight) or absf(hero.global_position.y - global_position.y) > 5.0 or t % 6 != 0:
		return
	var front: bool = rad_to_deg(ahead().angle_to(flat_to(hero.global_position))) < 75.0
	if (front or d < 4.0) and game.sees(global_position + Vector3(0, 1.5, 0), hero.global_position + Vector3(0, 1.2, 0)):
		notice()


## One who sees her wakes the others near by.
func notice(tell: bool = true) -> void:
	if st != "idle" and st != "home":
		return
	enter("notice")
	seen = true
	if tell:
		say("notice", global_position + Vector3(0, 2.1 * size, 0))
		for f: WarActor in game.foes:
			if f != self and f is WarFoe and f.global_position.distance_to(global_position) < 9.0:
				(f as WarFoe).notice(false)


## Without a token: circle at a distance, look at her, wait.
func _ring(hero: WarActor, way: Vector3, d: float) -> void:
	if hero.dead() or global_position.distance_to(home) > LOSE:
		game.give_back(self)
		enter("home")
		return
	turn_to(yaw_to(way), data.turn * 1.5)
	var ring: float = data.ring
	if d > ring + 1.6 or absf(hero.global_position.y - global_position.y) > 2.0:
		go(hero.global_position, data.run)
	else:
		if t % 97 == 0 and rng.randf() < 0.5:
			ring_way = -ring_way
		var n: Vector3 = way / maxf(d, 0.01)
		var side: Vector3 = Vector3(-n.z, 0, n.x) * ring_way
		steer((side * 0.85 + n * clampf((d - ring) * 0.8, -1.0, 1.0)).limit_length(1.0) * float(data.walk))
		if _held_up():                   # not at the first touch: turning at each one he would only tremble in a corner
			ring_way = -ring_way
	if rest <= 0:
		plan = choose(d)
		if not plan.is_empty() and game.ask(self):
			enter("come")


func choose(d: float) -> Dictionary:
	return _roll_dice(data.attacks, d)


## Dice over the attacks that fit the distance; the ones that fit a little farther on count half.
func _roll_dice(list: Array, d: float) -> Dictionary:
	var sum: float = 0.0
	var odds: Array[float] = []
	for a: Dictionary in list:
		var o: float = float(a.odds) if d >= float(a.from) and d <= float(a.to) else (float(a.odds) * 0.5 if d > float(a.to) and not a.has("bolt") else 0.0)
		odds.append(o)
		sum += o
	if sum <= 0.0:
		return {}
	var roll: float = rng.randf() * sum
	for i in list.size():
		roll -= odds[i]
		if roll <= 0.0 and odds[i] > 0.0:
			return list[i]
	return list[0]


## With a token: walk up until the blow reaches.
func _come(hero: WarActor, way: Vector3, d: float) -> void:
	turn_to(yaw_to(way), float(data.turn) * 1.6)
	if d <= float(plan.to) - 0.2 and (d >= float(plan.from) or t > 50) and absf(rad_to_deg(ahead().angle_to(way))) < 30.0 and game.sees(global_position + Vector3(0, 1.2, 0), hero.global_position + Vector3(0, 1.2, 0)):
		blow(plan)
	elif d < float(plan.from) and t % 12 == 0 and not choose(d).is_empty():
		plan = choose(d)                 # she came nearer: something else fits now
	elif t > 200:
		game.give_back(self)
		rest = 40
		enter("ring")
	else:
		go(hero.global_position, data.run)


func blow(a: Dictionary) -> void:
	var made: Dictionary = a if _pace == 1.0 else a.merged({"startup": int(int(a.startup) * _pace)}, true)
	var d: float = flat_to(game.hero.global_position).length()
	_reach_way = clampf(d - radius - game.hero.radius - 0.7, 0.0, a.step)
	begin(made)
	say("warn", body.joint("tip"), {"heavy": int(a.damage) >= 24})


func _attack(_hero: WarActor, way: Vector3, d: float) -> void:
	var first: int = attack.startup
	if t < first - int(attack.lock):
		turn_to(yaw_to(way), data.turn)
		_reach_way = clampf(d - radius - game.hero.radius - 0.7, 0.0, attack.step)
	var go_on: Vector3 = ahead() * lunge(_reach_way)
	speed.x = go_on.x
	speed.z = go_on.z
	if t == first:
		_let_go(way)
	if t >= first and t < first + int(attack.active):
		strike({"name": data.name})
	if t >= WarData.steps_of(attack):
		_after_blow()


## The first step in which the blow is out: bolts, waves and rings leave now.
func _let_go(way: Vector3) -> void:
	say("swing_foe", Vector3.INF, {"heavy": int(attack.damage) >= 24})
	var blow_now: Dictionary = attack.merged({"by": self, "name": data.name}, true)
	if attack.has("ring"):
		shots.ring(global_position + ahead() * (float(attack.reach) * 0.55 if not attack.has("leap") else 0.0), attack.ring, blow_now)
	if attack.has("bolt"):
		for i in int(attack.bolt):
			shots.bolt(body.joint("tip"), way.normalized().rotated(Vector3.UP, (i - (int(attack.bolt) - 1) * 0.5) * 0.30), game.hero, blow_now)
	if attack.has("wave"):
		for i in int(attack.wave):
			shots.wave(global_position + ahead() * 1.2, ahead().rotated(Vector3.UP, (i - (int(attack.wave) - 1) * 0.5) * 0.42), blow_now)


func _after_blow() -> void:
	if attack.has("more") and not game.hero.dead():
		blow(attack.more)
		return
	game.give_back(self)
	hurts = 0
	var r: Vector2i = data.rest
	rest = int(rng.randi_range(r.x, r.y) * _pace)
	enter("back" if rng.randf() < float(data.get("back", 0.15)) else "ring")


func _go_home(d: float) -> void:
	if d < 5.0 and not game.hero.dead():
		enter("ring")
	elif global_position.distance_to(home) < 1.0 or t > 900:
		global_position = home
		yaw = home_yaw
		hp = hp_most
		enter("idle")
	else:
		go(home, data.walk * 1.6)
		if flat_speed() > 0.2:
			turn_to(yaw_to(Vector3(speed.x, 0, speed.z)), 8.0)


func flat_speed() -> float:
	return Vector2(speed.x, speed.z).length()


## Along the baked way. The agent bends the wish so that nobody runs into another.
func go(goal: Vector3, fast: float) -> void:
	if t % NEW_WAY == 1 or agent.is_navigation_finished():
		agent.target_position = goal
		asks += 1
	var next: Vector3 = agent.get_next_path_position()
	var way := Vector3(next.x - global_position.x, 0, next.z - global_position.z)
	# close to a stone the map may name a point on top of it: then feel the way round, each time to the other side
	if _held_up() and _round_left == 0:
		_round = -_round
		_round_left = 60
	if _round_left > 0:
		_round_left -= 1
		way = flat_to(goal).rotated(Vector3.UP, _round * 1.75)
	steer(way.normalized() * fast if way.length() > 0.05 else Vector3.ZERO)


## Asked in each step of walking: true once if half a second brought him less than 20 cm on.
func _held_up() -> bool:
	_stuck += 1
	if _stuck < 30:
		return false
	var stays: bool = flat_to(_was).length() < 0.20
	_stuck = 0
	_was = global_position
	return stays


func steer(want: Vector3) -> void:
	agent.velocity = want
	var got: Vector3 = _safe if _safe.length() > 0.01 or want.length() < 0.01 else want
	speed.x = got.x
	speed.z = got.z


# ---------------------------------------------------------------- being hit

func parried(_by: WarActor) -> void:
	break_open(WarData.PARRY_OPEN if not data.get("steady", false) else WarData.PARRY_OPEN * 2 / 3)


func break_open(n: int) -> void:
	game.give_back(self)
	poise = 0.0
	open_left = n
	enter("open")
	say("dazed", global_position + Vector3(0, 1.9 * size, 0))


func covers(blow_now: Dictionary) -> bool:
	return data.has("shield") and st in ["idle", "notice", "ring", "come", "back"] and rad_to_deg(ahead().angle_to(-(blow_now.way as Vector3))) < float(data.shield) * 0.5


func take(blow_now: Dictionary) -> String:
	if dead():
		return "missed"
	if st in ["idle", "home"]:
		notice()
	var push: float = blow_now.get("poise", 20)
	if covers(blow_now):
		poise += push * (1.0 if blow_now.has("heavy") else 0.35)
		knock = (blow_now.way as Vector3) * 2.0
		if poise >= float(data.poise):
			break_open(80)
			say("guard_broken")
		return "block"
	var much: float = blow_now.damage
	if st == "open":
		much *= WarData.OPEN_FACTOR
	elif st == "idle" or st == "notice" and t < 3:
		much *= 1.5
	if blow_now.get("burn", false):
		much *= 1.35
	hp = maxi(hp - roundi(much), 0)
	flash = 1.0
	poise += push
	say("wound", Vector3.INF, {"much": roundi(much), "open": st == "open"})
	if hp <= 0:
		die((blow_now.way as Vector3) * (3.0 + float(blow_now.knock) * 0.5) + Vector3(0, 2.4, 0))
		return "hit"
	if data.get("steady", false):
		if poise >= float(data.poise) and st != "open":
			break_open(100)
		return "hit"
	knock = (blow_now.way as Vector3) * float(blow_now.knock)
	if st == "open":
		return "hit"
	# the third push in a row does not stop it any more: no foe is beaten by one button
	if poise >= float(data.poise) and hurts < 3:
		hurts += 1
		game.give_back(self)
		enter("hurt")
	return "hit"


func die(push: Vector3) -> void:
	game.give_back(self)
	enter("dead")
	collision_layer = 0
	if _shield != null:
		_shield.queue_free()
		_shield = null
	say("fall", Vector3.INF, {"push": push})


# ---------------------------------------------------------------- picture

func _show() -> void:
	var slow: float = flat_speed()
	match st:
		"attack": show_attack()
		"hurt": show_pose("hit_mid", "stun", t / 22.0)
		"open": show_pose("dizzy", "loop", fmod(t / 70.0, 1.0))
		"back": show_pose("backdash", ["startup", "active", "recovery"][clampi(t / 8, 0, 2)], fmod(t / 8.0, 1.0))
		"notice": show_pose("war_ready", "loop", 0.0)
		"idle": show_pose("war_shield" if data.has("shield") else "idle", "loop", fmod(t / 130.0 + home.x, 1.0))
		_:
			if slow > 0.4:
				var way: float = wrapf(yaw_to(Vector3(speed.x, 0, speed.z)) - yaw, -PI, PI)
				var back: bool = absf(way) > 1.9
				if back:
					way = wrapf(way + PI, -PI, PI)
				twist = move_toward(twist, way * 0.7, 0.15)
				show_walk("war_shield_walk" if data.has("shield") else ("run" if slow > 3.0 * size else "walk"), slow / 60.0 * (-1.0 if back else 1.0))
			else:
				show_pose("war_shield" if data.has("shield") else "war_ready", "loop", fmod(t / 100.0, 1.0))
	if st not in ["ring", "come", "home"]:
		twist = move_toward(twist, 0.0, 0.2)
	if _shield != null:
		_carry_shield()


## The shield hangs on the left forearm but its face always looks where the body looks.
func _carry_shield() -> void:
	var hand: Vector3 = body.joint("hand_l")
	var elbow: Vector3 = body.joint("elbow_l")
	var face := Basis(Vector3.UP, yaw)
	if st == "open" or st == "hurt":
		face = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.9)
	_shield.global_transform = _shield.global_transform.interpolate_with(Transform3D(face, hand.lerp(elbow, 0.35) + ahead() * 0.10), 0.5)
