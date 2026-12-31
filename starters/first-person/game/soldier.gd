class_name GameSoldier
extends CharacterBody3D
## One of eight: he walks, crouches, jumps, shoots, loads, falls. Somebody else says what he wants: `want` is filled by the buttons (player.gd) or by a mind (mind.gd).
## Rules only stand here: the same for both.

signal shot(gun: String, from: Vector3, hits: Array)      # hits: [{at, normal, who, head}]
signal fell(by: GameSoldier, gun: String, head: bool)
signal struck(from: Vector3, much: int)

var side: String = "raider"
var called: String = ""
var want: Dictionary = {"way": Vector2.ZERO, "jump": false, "crouch": false, "walk": false, "fire": false, "aim": false, "load": false, "use": false, "slot": -1}
var yaw: float = 0.0                       # degrees are for people: these two are radians. yaw 0 looks along -z
var pitch: float = 0.0
var health: int = GameData.BODY.health
var armour: int = 0
var money: int = GameData.MONEY.start
var guns: Array[String] = ["", "wren", "knife"]
var slot: int = 1
var ammo: Dictionary = {}                  # name -> [in the magazine, in the bag]
var held: bool = false                     # may not go yet: the time to buy
var kills: int = 0
var deaths: int = 0
var charge: bool = false
var busy: float = 0.0                      # seconds he has held the button to set or stop the charge
var loading: float = 0.0
var loose: float = 0.0                     # degrees the last shots have added
var run_of: int = 0                        # shots in a row: the place in the pattern
var kick := Vector2.ZERO                   # degrees the pattern has moved the gun: side, up
var zoom: bool = false
var seen_from := Vector3.ZERO              # for tests and minds: where the last shot came from
var body: GameBody
var _rest: float = 0.0
var _since: float = 9.0
var _before: Dictionary = {}
var _shape := CollisionShape3D.new()
var _low: float = 0.0                      # 0 stands, 1 crouches
var _step: float = 0.0
var _dice := RandomNumberGenerator.new()


func _init(side_: String, name_: String) -> void:
	side = side_
	called = name_
	collision_layer = 2
	collision_mask = 1 | 2
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = GameData.BODY.tall
	_shape.shape = capsule
	_shape.position.y = GameData.BODY.tall * 0.5
	add_child(_shape)
	body = GameBody.new(self)
	add_child(body)
	_dice.seed = randi()


func gun() -> String:
	return guns[slot]


func facts() -> Dictionary:
	return GameData.GUNS[gun()]


func alive() -> bool:
	return health > 0


func eye() -> Vector3:
	return global_position + Vector3(0, lerpf(GameData.BODY.eye, GameData.BODY.eye_low, _low), 0)


func ahead(more: Vector2 = Vector2.ZERO) -> Vector3:
	return Basis.from_euler(Vector3(pitch + deg_to_rad(more.y), yaw - deg_to_rad(more.x), 0)) * Vector3.FORWARD


## A new round: whole again, at this place. He keeps what he had if he lived.
func ready_for(place: Vector3, looks: float, kept: bool) -> void:
	if not kept:
		guns = ["", "wren", "knife"]
		armour = 0
	for g in guns:
		if g != "":
			ammo[g] = [GameData.GUNS[g].mag, GameData.GUNS[g].bag]
	health = GameData.BODY.health
	charge = false
	busy = 0.0
	loading = 0.0
	loose = 0.0
	run_of = 0
	kick = Vector2.ZERO
	slot = 0 if guns[0] != "" else 1
	position = place
	velocity = Vector3.ZERO
	yaw = looks
	pitch = 0.0
	_shape.disabled = false
	body.stand()


func give(name_: String) -> void:
	var s: int = GameData.GUNS[name_].slot
	guns[s] = name_
	ammo[name_] = [GameData.GUNS[name_].mag, GameData.GUNS[name_].bag]
	slot = s
	loading = 0.0
	_rest = 0.35


func take(place: int) -> void:
	if place != slot and guns[place] != "":
		slot = place
		loading = 0.0
		_rest = 0.35
		zoom = false
		run_of = 0
		SndBox.play("equip", global_position)


func _physics_process(delta: float) -> void:
	if not alive():
		velocity.x = move_toward(velocity.x, 0.0, 9.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 9.0 * delta)
		velocity.y -= GameData.BODY.pull * delta
		move_and_slide()
		return
	var b: Dictionary = GameData.BODY
	var pressed := func(what: String) -> bool: return want[what] and not _before.get(what, false)
	_low = move_toward(_low, 1.0 if want.crouch else 0.0, delta * 6.0)
	var tall := lerpf(b.tall, b.tall_low, _low)
	(_shape.shape as CapsuleShape3D).height = tall
	_shape.position.y = tall * 0.5
	var fast: float = facts().speed * (b.crouch if _low > 0.5 else b.walk if want.walk else 1.0) * (0.6 if zoom and facts().zoom > 2.0 else 1.0)
	var way: Vector2 = Vector2.ZERO if held or busy > 0.0 else (want.way as Vector2).limit_length(1.0)
	var goal := Basis(Vector3.UP, yaw) * Vector3(way.x, 0, way.y) * fast
	var flat := Vector3(velocity.x, 0, velocity.z)
	flat = flat.move_toward(goal, (b.quick if goal.length() > flat.length() * 0.5 else b.stop) * (1.0 if is_on_floor() else 0.18) * delta)
	velocity = Vector3(flat.x, velocity.y - b.pull * delta, flat.z)
	if pressed.call("jump") and is_on_floor() and not held:
		velocity.y = sqrt(2.0 * b.pull * b.high)
		SndLayers.play("jump", {"ground": "stone"}, global_position)
	var fell_fast := velocity.y
	move_and_slide()
	if is_on_floor() and fell_fast < -5.0:
		SndLayers.play("land", {"weight": 2, "ground": "stone"}, global_position)
	if is_on_floor() and flat.length() > 1.0:
		_step += flat.length() * delta
		if _step > 1.9:
			_step = 0.0
			if not want.walk and _low < 0.5:                        # who walks is not heard
				SndLayers.play("step", {"weight": 1, "ground": "stone"}, global_position)
				GameMain.heard(self, 0.35)
	if want.slot >= 0:
		take(want.slot)
		want.slot = -1
	_weapon(delta, pressed)
	_before = want.duplicate()


## Degrees that a shot may go wrong now.
func spread() -> float:
	var g := facts()
	var b: Dictionary = GameData.BODY
	var flat := Vector2(velocity.x, velocity.z).length() / maxf(g.speed, 0.1)
	var out: float = (0.05 if zoom and g.zoom > 2.0 else g.spread) + g.run * clampf((flat - 0.30) / 0.7, 0.0, 1.0) + loose
	return (out * (0.75 if _low > 0.5 else 1.0)) + (0.0 if is_on_floor() else g.air)


func _weapon(delta: float, pressed: Callable) -> void:
	var g := facts()
	_rest -= delta
	_since += delta
	loose = maxf(loose - g.calm * delta, 0.0)
	if _since > g.gap + 0.12:                                          # he lets go: the gun comes back to where he looks
		kick = kick.lerp(Vector2.ZERO, minf(delta * 9.0, 1.0))
		if _since > 0.42:
			run_of = 0
	zoom = want.aim and loading <= 0.0 and g.slot != 2 and (_rest <= 0.0 or g.zoom < 2.0)
	if loading > 0.0:
		loading -= delta
		if loading <= 0.0:
			_loaded(g)
	var has: Array = ammo.get(gun(), [1, 0])
	if held or busy > 0.0:
		return
	if (pressed.call("load") or has[0] == 0 and want.fire and _rest <= 0.0) and loading <= 0.0 and g.slot != 2 and has[0] < g.mag and has[1] > 0:
		loading = g.load
		zoom = false
		SndBox.play("load", global_position)
	if want.fire and (g.auto or pressed.call("fire")) and _rest <= 0.0 and (loading <= 0.0 or g.one and has[0] > 0):
		if g.slot == 2:
			_cut(g)
		elif has[0] > 0:
			loading = 0.0
			_fire(g, has)
		elif pressed.call("fire"):
			SndBox.play("empty", global_position)


func _loaded(g: Dictionary) -> void:
	var has: Array = ammo[gun()]
	var more := mini(1 if g.one else g.mag - has[0], has[1])
	has[0] += more
	has[1] -= more
	SndBox.play("loaded", global_position)
	if g.one and has[0] < g.mag and has[1] > 0 and not want.fire:
		loading = g.load


func _fire(g: Dictionary, has: Array) -> void:
	has[0] -= 1
	_rest = g.gap
	_since = 0.0
	var hits: Array = []
	for i in g.pellets:
		var off := Vector2.from_angle(_dice.randf() * TAU) * spread() * sqrt(_dice.randf())
		hits.append_array(_ray(ahead(kick + off), 90.0))
	_hurt_all(hits, g)
	run_of += 1
	loose = minf(loose + g.each, g.each * 7.0)
	kick.y = minf(kick.y + g.kick * (1.0 if run_of < 9 else 0.15), g.kick * 11.0)
	kick.x += g.side * (sin(run_of * 0.55) if run_of > 6 else _dice.randf_range(-0.35, 0.35))
	SndBox.play("shot_" + gun(), global_position)
	GameMain.heard(self, 1.0)
	shot.emit(gun(), eye(), hits)


func _cut(g: Dictionary) -> void:
	_rest = g.gap
	_since = 0.0
	var hits := _ray(ahead(), GameData.REACH)
	_hurt_all(hits, g)
	SndLayers.play("swing", {"weight": 1}, global_position)
	shot.emit("knife", eye(), hits)


func _ray(way: Vector3, far: float) -> Array:
	var ask := PhysicsRayQueryParameters3D.create(eye(), eye() + way * far, 1 | 2, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ask)
	if hit.is_empty():
		return [{"at": eye() + way * far, "normal": Vector3.ZERO, "who": null, "head": false}]
	var who: GameSoldier = hit.collider as GameSoldier
	return [{"at": hit.position, "normal": hit.normal, "who": who, "head": who != null and hit.position.y - who.global_position.y > GameData.BODY.head - who._low * (GameData.BODY.tall - GameData.BODY.tall_low)}]


func _hurt_all(hits: Array, g: Dictionary) -> void:
	for h: Dictionary in hits:
		var who: GameSoldier = h.who
		if who == null or who.side == side or not who.alive():
			continue
		var much: float = g.harm * pow(g.far, eye().distance_to(h.at) / 10.0)
		if h.head:
			much *= GameData.BODY.head_times if g.slot != 2 else 1.6
		elif h.at.y - who.global_position.y < GameData.BODY.legs:
			much *= GameData.BODY.legs_times
		who.hurt(much, g.through, self, gun(), h.head)


## through: what armour lets by.
func hurt(much: float, through: float, by: GameSoldier, with: String, head: bool = false) -> void:
	if not alive():
		return
	if GameComfort.easy and self == GameMain.you:
		much *= 0.5
	if armour > 0:
		var kept := much * (1.0 - through)
		armour = maxi(armour - ceili(kept * GameData.BODY.armour_part), 0)
		much -= kept
	var lost := mini(maxi(roundi(much), 1), health)
	health -= lost
	if by != null:
		seen_from = by.global_position
		struck.emit(by.global_position, lost)
	body.flinch()
	if health <= 0:
		deaths += 1
		zoom = false
		_shape.set_deferred("disabled", true)
		body.fall(by.global_position if by != null else global_position + Vector3.RIGHT)
		SndBox.play("down", global_position)
		if by != null and by != self:
			by.kills += 1
			by.money = mini(by.money + (GameData.MONEY.knife_kill if with == "knife" else GameData.MONEY.kill), GameData.MONEY.most)
		fell.emit(by, with, head)
