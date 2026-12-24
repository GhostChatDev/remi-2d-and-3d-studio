class_name RunHero
extends ActHero
## A hero of the band: the "gunner" of the kit with one life at a time, five guns to find, bombs, a knife that comes out by
## itself when a foe is close, a gun arm that sweeps from one way to the next, and a place in the walker.

signal picked(what: String, at: Vector2)
signal dry                                   # the found gun is empty

const TURN: float = 18.0                     # degrees a step that the arm sweeps
const KNIFE_REACH: int = 24                  # px
const BOMBS: int = 10
const BOMBS_MAX: int = 99
const BOMBS_OUT: int = 2                     # own bombs in the air at once
const BOMB_SPEED: Vector2 = Vector2(2.9, -3.7)
const THROW_STEPS: int = 14
const EDGE: int = 8                          # px it keeps from the side of the picture
const TALK: Dictionary = {"h": "DRUM ROLL!", "s": "BIG CHORD!", "f": "HOT HORN!", "r": "SLIDE THIS!", "l": "HIGH NOTE!"}

var who: int = 0
var gun_id: String = "pea"
var ammo: int = 0
var bombs: int = BOMBS
var deg: float = 0.0                         # where the arm points: 90 up, 0 ahead, -90 down
var throw_t: int = 0
var chute: bool = false                      # comes down under a balloon
var ride: RunWalker = null
var cheer: String = ""                       # a clip that is shown instead: "win", "salute"
var beam_t: int = 0
var beam_to: Vector2 = Vector2.ZERO
var death: String = "ko"
var _knife_other: bool = false
var _flash_art: Array = []                   # [picture, steps shown]


static func make(number: int, buttons: Callable) -> RunHero:
	var h := RunHero.new()
	h.who = number
	h.control = buttons
	h.feel = _feel()
	h.z_index = 10
	h.shot.connect(h._shot_out)
	h.landed.connect(func(_v: float) -> void:
		h._end_chute()
		SndBox.play("run_step", h.position, 0.1))
	h.jumped.connect(func(_k: String) -> void: SndBox.play("run_jump", h.position, 0.08))
	return h


static func _feel() -> ActFeel:
	var f := ActFeel.preset("gunner")
	f.size = Vector2i(12, 34)
	f.crouch_height = 20
	f.max_hp = 1
	f.jump_height = 58.0
	f.hurt_knock = Vector2(1.2, 2.6)
	f.safe_steps = 130
	f.corner = 4
	var cut := {"clip": "jab_r", "startup": 3, "active": 4, "recovery": 8, "box": Rect2i(0, -30, 28, 28), "weight": "heavy", "stun": 14, "damage": 4, "knock": 1.6, "launch": 2.0, "lunge": 0.9, "cancel": {"jump": 6, "next": 8, "shoot": 11}}
	f.add([cut.merged({"name": "knife"}), cut.merged({"name": "knife_2"})])
	f.chain = ["knife", "knife_2"]
	return f


func may_take() -> bool:
	return st != "dead" and not chute


func pick(what: String, at: Vector2) -> void:
	if RunGuns.ALL.has(what):
		if gun_id == what:
			ammo += RunGuns.ALL[what].ammo
		else:
			gun_id = what
			ammo = RunGuns.ALL[what].ammo
		RunFx.say(self, TALK[what], 50, 54)
		SndBox.play("run_gun_up", position)
	elif what == "g":
		bombs = mini(bombs + BOMBS, BOMBS_MAX)
		SndBox.play("run_gun_up", position)
	else:
		SndBox.play("coin", position)
	picked.emit(what, at)


## Comes down under a balloon at this place of the picture, untouchable for a while.
func fly_in(at: Vector2) -> void:
	revive(at)
	bombs = maxi(bombs, BOMBS)
	chute = true
	cheer = ""


func revive(at: Vector2) -> void:
	gun_id = "pea"
	ammo = 0
	ride = null
	hurt.on = true
	super(at)


func _end_chute() -> void:
	if chute:
		chute = false
		RunFx.toss("balloon", who, position - Vector2(0, 44), Vector2(-facing * 0.6, -3.0))


func _step() -> void:
	throw_t = maxi(throw_t - 1, 0)
	beam_t = maxi(beam_t - 1, 0)
	if st == "ride":
		t += 1
		steps += 1
		return
	super()
	var wanted := wanted_deg()
	deg = move_toward(deg, wanted, TURN)
	if st != "dead":
		_stay_in_view()


func _stay_in_view() -> void:
	var view := ActWorld.view()
	if view.size.x > 1000:
		return
	var x := clampf(position.x, view.position.x + EDGE, view.end.x - EDGE)
	if x != position.x and not ActWorld.solid(Rect2i(int(x) - size.x / 2, box().position.y, size.x, size.y)):
		position.x = x
		vel.x = 0.0


func _fall(part: float = 1.0) -> void:
	super(part)
	if chute:
		vel.y = minf(vel.y, 1.35)


func wanted_deg() -> float:
	if st == "crouch" or stick.y == 0:
		return 0.0
	if stick.y < 0:
		return 45.0 if stick.x != 0 else 90.0
	return -45.0 if on_floor or stick.x != 0 else -90.0


func way_of(angle: float) -> Vector2:
	var v := Vector2.RIGHT.rotated(deg_to_rad(-angle))
	return Vector2(v.x * facing, v.y)


func aim_way() -> Vector2:
	return way_of(deg if RunGuns.ALL[gun_id].get("sweep", false) else wanted_deg())


func muzzle() -> Vector2:
	var gun: Dictionary = RunGuns.ALL[gun_id]
	var angle := deg if gun.get("sweep", false) else wanted_deg()
	var m := RunGuns.muzzle(gun.sheet, angle, st == "crouch")
	var at := position + Vector2(m.x * facing, m.y)
	return at if not ActWorld.solid(Rect2i(Vector2i(at) - Vector2i(2, 2), Vector2i(4, 4))) else position + Vector2(0, m.y)


func _try_actions() -> void:
	if st == "dead" or cheer != "":
		return
	if press(ActInput.SPECIAL):
		throw_bomb()
	super()


func throw_bomb() -> bool:
	if bombs <= 0 or st == "attack" or RunBomb.count_of(self) >= BOMBS_OUT:
		return false
	bombs -= 1
	throw_t = THROW_STEPS
	var v := BOMB_SPEED + Vector2(absf(vel.x) * 0.5, 0)
	if stick.y < 0:
		v = Vector2(1.6, -5.2)
	RunBomb.throw(get_parent(), position + Vector2(facing * 4, -size.y + 4), Vector2(v.x * facing, v.y), {"team": ActBox.HERO, "owner_body": self})
	SndBox.play("run_throw", position, 0.08)
	return true


## A person of the other side within reach: the knife is faster than the gun.
func foe_close() -> bool:
	var r := Rect2i(int(position.x) - (4 if facing > 0 else KNIFE_REACH), int(position.y) - size.y, KNIFE_REACH + 4, size.y)
	return ActBox.all.any(func(b: ActBox) -> bool: return b.team == ActBox.FOE and b.on and b.safe <= 0 and b.taker.get_object() is RunFoe and (b.taker.get_object() as RunFoe).is_person() and b.rect().intersects(r))


func _try_shoot() -> void:
	if not can("shoot") or ActShots.current == null:
		return
	var gun: Dictionary = RunGuns.ALL[gun_id]
	var pressed: bool = buf[ActInput.SHOOT] > 0
	if not pressed and held & ActInput.SHOOT == 0:
		return
	if (pressed or gun_wait <= 0) and foe_close() and can("attack"):
		press(ActInput.SHOOT)
		_knife_other = not _knife_other
		start_attack("knife_2" if _knife_other else "knife")
		SndBox.play("run_knife", position, 0.1)
		return
	if gun_wait > (maxi(gun.hold - gun.every, 0) if pressed else 0):
		return
	press(ActInput.SHOOT)
	shoot(false)
	gun_wait = gun.hold


func shoot(_charged: bool) -> void:
	var gun: Dictionary = RunGuns.ALL[gun_id]
	var shots := RunShots.here()
	aim = aim_way()
	var from := muzzle()
	if gun.get("beam", false):
		beam_to = shots.ray(ActBox.HERO, from, aim, gun.damage, self)
		beam_t = 4
		if steps % 2 == 0:
			RunFx.show_at("laser_end", beam_to)
	else:
		if gun_id == "pea" and shots.count_of(self) >= 8:
			return
		var data: Dictionary = gun.shot.duplicate()
		data["owner"] = self
		data["trim"] = 0
		var jitter: float = deg_to_rad(gun.get("jitter", 0.0))
		var many: int = gun.get("count", 1)
		for i in many:
			var part := (float(i) / (many - 1) - 0.5) if many > 1 else 0.0
			var turn := deg_to_rad(gun.get("spread", 0.0)) * part + sin(steps * 2.4) * jitter
			shots.fire(ActBox.HERO, from, aim.rotated(turn) * data.speed * (1.0 - absf(part) * 0.3), data)
	shoot_t = 8 if gun_id == "l" else SHOOT_POSE
	_flash_art = [gun.flash, 5, from - position, aim]
	if gun.has("kick"):
		ActJuice.push(-aim * gun.kick)
	if gun.has("shake"):
		ActJuice.shake(gun.shake)
	for i in int(gun.shell):
		if i == 0 or gun_id == "s":
			RunFx.shell(position + Vector2(facing * 4, -size.y * 0.66), facing, gun_id == "s")
	if gun_id != "l" or steps % 6 < 3:
		SndBox.play(gun.sound, position, 0.06)
	shot.emit(false)


func _shot_out(_charged: bool) -> void:
	if gun_id == "pea":
		return
	ammo -= 1
	if ammo <= 0:
		gun_id = "pea"
		gun_wait = 14
		RunFx.say(self, "EMPTY!", 40, 54)
		dry.emit()


func take(hit: Dictionary) -> String:
	if chute or cheer != "":
		return "miss"
	var answer := super(hit)
	if answer == "hit" and st == "dead":
		death = {"blast": "launched", "fire": "kneel_fall", "spikes": "launched"}.get(hit.get("kind", ""), "ko")
		SndBox.play("run_dead", position)
	return answer


func get_in(w: RunWalker) -> void:
	ride = w
	go("ride")
	hurt.on = false
	chute = false
	vel = Vector2.ZERO


func get_out(up: float, safe: int) -> void:
	ride = null
	hurt.on = true
	hurt.safe = safe
	go("air")
	vel = Vector2(0, -up)
	_fresh = true
	on_floor = false


## The sheet, clip, phase and time of the picture now.
func look() -> Array:
	var sheet := "hero%d_" % (who + 1)
	if chute:
		return [sheet + "x", "hang", "loop", fmod(steps / 50.0, 1.0)]
	if cheer != "" and on_floor:
		return [sheet + "x", cheer, "loop", fmod(steps / 34.0, 1.0)]
	if st == "dead":
		if death == "launched" and on_floor and t > 4:
			return [sheet + "x", "knockdown", "stun", 0.999]
		return [sheet + "x", death, "stun", clampf(t / 34.0, 0.0, 0.999)]
	if st == "attack":
		var phase := attack.phase_at(t)
		return [sheet + "x", "hook" if attack.name == "knife_2" else "jab_r", phase.phase, phase.t]
	if throw_t > 0:
		return [sheet + "x", "crouch~throw_item" if st == "crouch" else "throw_item", "active", 1.0 - float(throw_t) / THROW_STEPS]
	sheet += RunGuns.ALL[gun_id].sheet
	if st == "crouch":
		return [sheet, "crouch~f", "loop", fmod(steps / 40.0, 1.0)]
	var arms := RunGuns.arms(deg)
	if st == "air":
		var part := clampf((vel.y + 5.0) / 5.0, 0.0, 0.999) if vel.y < 0.0 else clampf(vel.y / 4.0, 0.0, 0.999)
		return [sheet, ("air~" if vel.y < 0.0 else "fall~") + arms, "loop", part]
	if arms == "d90":
		arms = "d45"
	if absf(vel.x) > 0.3:
		return [sheet, "run~" + arms, "loop", fmod(walked / 44.0, 1.0)]
	return [sheet, "stand~" + arms, "loop", fmod(steps / 46.0, 1.0)]


func draw_shape() -> void:
	if st == "ride":
		return
	var l := look()
	if chute:
		RunArt.draw(self, "balloon", who, Vector2(0, -44) + Vector2(sin(steps * 0.08) * 1.5, 0).round())
	var kick := Vector2(-facing, 0) if shoot_t > SHOOT_POSE - 3 and gun_id != "pea" else Vector2.ZERO
	RunArt.person(self, l[0], l[1], l[2], l[3], kick, facing < 0)
	if beam_t > 0:
		var a := muzzle() - position
		var b := beam_to - position
		for spec: Array in [[7.0, Color("#2a5fd8")], [5.0, Color("#58c8ff")], [2.0, Color.WHITE]]:
			draw_line(a, b, spec[1], maxf(spec[0] - (steps % 2), 1.0))
		RunArt.draw(self, "laser_end", steps / 2 % 3, a)
	if not _flash_art.is_empty() and _flash_art[1] > 0:
		_flash_art[1] -= 1
		if _flash_art[0] != "":
			var n := RunArt.count(_flash_art[0])
			RunArt.along(self, _flash_art[0], n - 1 - mini(_flash_art[1] * n / 5, n - 1), _flash_art[2], _flash_art[3])
