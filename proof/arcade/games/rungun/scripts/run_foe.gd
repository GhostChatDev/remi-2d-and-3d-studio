class_name RunFoe
extends ActFoe
## The men of the Hush. They fight, but they are people: they chat, eat, sleep, jump with fright, run away with waving arms,
## burn, laugh when you fall, and give up when their officer is gone. ActFoe gives the order warn, attack, recover;
## the attacks here are own ones, because each throws or fires something with its own picture.
##   act   what it is busy with before it sees you: "", "talk", "sit", "laugh"; or "climb": it comes up a ladder
##         between two cars and hops onto the roof, side 1 to the right
##   from  "walk", "hang" (comes down under a balloon), "water" (a diver)

const PEOPLE: Dictionary = {
	"soldier": {"sheet": "soldier", "hp": 1, "points": 100, "range": Vector2(70, 150), "speed": 0.9, "rest": 80, "pattern": {"type": "rifle", "warn": 30, "active": 12, "recover": 26}},
	"thrower": {"sheet": "soldier", "hp": 1, "points": 150, "range": Vector2(70, 130), "speed": 0.9, "rest": 90, "pattern": {"type": "sock", "warn": 24, "active": 14, "recover": 24}},
	"guard": {"sheet": "guard", "hp": 2, "points": 300, "range": Vector2(16, 26), "speed": 0.5, "rest": 40, "shield": 9, "pattern": {"type": "ram", "warn": 26, "active": 12, "recover": 40}},
	"cook": {"sheet": "cook", "hp": 4, "points": 300, "range": Vector2(14, 28), "speed": 1.6, "rest": 30, "pattern": {"type": "ladle", "warn": 18, "active": 14, "recover": 36}},
	"bomber": {"sheet": "bomber", "hp": 3, "points": 400, "range": Vector2(110, 170), "speed": 0.6, "rest": 110, "pattern": {"type": "tube", "warn": 44, "active": 10, "recover": 46}},
	"officer": {"sheet": "officer", "hp": 3, "points": 1000, "range": Vector2(130, 190), "speed": 1.3, "rest": 150, "pattern": {"type": "whistle", "warn": 30, "active": 30, "recover": 30}},
	"diver": {"sheet": "diver", "hp": 2, "points": 300, "range": Vector2(0, 170), "speed": 0.0, "rest": 60, "pattern": {"type": "harpoon", "warn": 34, "active": 10, "recover": 20}}}
const CRIES: Dictionary = {
	"see": ["EEK!", "NOISE!", "SHHH!", "WHO?!", "MY EARS!"], "run": ["MAMA!", "NOT THE TUBA!", "HELP!", "NOPE!", "TOO LOUD!"], "laugh": ["HI HI!", "QUIET NOW!", "HA!"],
	"alone": ["WE GIVE UP!", "HE IS GONE!"], "talk": ["PSST...", "SOUP?", "SO QUIET.", "NICE HAT.", "I MISS MUSIC", "SHH! OK."]}
const FRIGHT: int = 26                 # steps
const LAUGH: int = 90
const BURN: int = 54
const PANIC_SPEED: float = 1.9
const HOP: float = 4.6                 # px a step up, enough for two tiles
const HEAR: int = 130                  # px: a man who is busy notices you that near
const LADDER: float = 40.0             # px he climbs up to the edge
const CLIMB: float = 0.5               # px a step
const HOP_ON: Vector2 = Vector2(1.5, -3.0)
const KIND_POSE: Dictionary = {"rifle": "stand~f", "tube": "crouch~f", "harpoon": "stand~f"}

var act: String = ""
var from: String = "walk"
var gift: String = ""                  # what it leaves behind
var killer: Node = null
var shield: int = 0
var post: bool = false                 # keeps its place
var walked: float = 0.0
var how: String = "ko"                 # picture of its death
var aim_way: Vector2 = Vector2.LEFT
var called: int = 0                    # men the officer has called
var friends: Array = []                # who loses heart when this one falls
var _done: Dictionary = {}
var _tone: int = 0                     # picks its words, and small differences


static func person(which: String, over: Dictionary = {}) -> RunFoe:
	var f := RunFoe.new()
	var base: Dictionary = {"size": Vector2i(14, 32), "touch": false, "sight": 180, "sight_y": 90, "weight": 1.0, "dead_steps": 60, "colour": Color("#7a8a4a")}
	f.setup(which, base.merged(PEOPLE[which], true).merged(over, true))
	f.shield = f.data.get("shield", 0)
	f.act = over.get("act", "")
	f.from = over.get("from", "water" if which == "diver" else "walk")
	f.gift = over.get("gift", "")
	f.post = over.get("post", false)
	f.z_index = 5
	return f


func is_person() -> bool:
	return data.has("sheet")


func place(at: Vector2) -> void:
	super(at)
	_tone = absi(int(at.x) / 7 + int(at.y)) % 60
	rest_left = 20 + _tone
	if from == "water":
		hurt.on = false                     # under water
	if act == "climb":
		position.y += LADDER


## The nearest hero that can be hurt.
func target() -> ActBody:
	var best: ActBody = null
	for a in ActWorld.actors:
		var h := a as RunHero
		if h != null and h.st != "dead" and not h.chute and (best == null or absf(h.position.x - position.x) < absf(best.position.x - position.x)):
			best = h
	return best


func _cry(list: String, steps_: int = 50) -> void:
	RunFx.say(self, CRIES[list][(_tone + steps) % CRIES[list].size()], steps_, 44)


func _think() -> void:
	match st:
		"sleep":
			if from == "hang":
				go("hang")
				SndBox.play("run_whee", position, 0.1)
			elif from == "water":
				_dive()
			elif act == "climb":
				if position.x < ActWorld.view().end.x - 8:
					go("climb")
			elif ActWorld.view().grow(20).intersects(box()):
				go("busy" if act != "" else "move")
		"busy": _busy()
		"climb": _climb()
		"hop":
			vel.x = facing * HOP_ON.x
			fall_and_move()
			if on_floor:
				go("move")
		"fright":
			fall_and_move()
			if t >= FRIGHT:
				go("panic" if _tone % 5 == 0 and kind == "soldier" else "move")
		"hang": _hang()
		"dive": _dive()
		"panic": _panic()
		"burn": _burn()
		"laugh":
			vel.x = 0.0
			fall_and_move()
			if t >= LAUGH:
				go("move")
		"cower":
			vel.x = 0.0
			fall_and_move()
			if t > 160:
				go("panic")
		_: super()


func _busy() -> void:
	vel.x = 0.0
	fall_and_move()
	if act == "talk" and t % 150 == 20 + _tone:
		_cry("talk", 60)
	var way := target_feet() - position
	if target() != null and absf(way.x) < HEAR and absf(way.y) < 90 and on_picture():
		notice()


## Up the ladder with his face to the car; only on the roof he takes up his gun.
func _climb() -> void:
	position = home + Vector2(0, maxf(LADDER - t * CLIMB, 0.0))
	vel = Vector2.ZERO
	on_floor = false
	walked += CLIMB
	if t * CLIMB >= LADDER:
		vel.y = HOP_ON.y
		go("hop")


## Something loud: whoever is busy drops everything.
func notice() -> void:
	if st == "busy":
		act = ""
		face_target()
		go("fright")
		vel = Vector2(0, -2.0)
		on_floor = false
		_cry("see", 34)


func scare() -> void:
	if is_person() and st in ["busy", "move", "warn", "recover", "fright"] and kind in ["soldier", "thrower", "guard", "cook"]:
		_cry("run", 60)
		go("panic")


func laugh() -> void:
	if is_person() and st in ["move", "warn", "recover"] and on_picture() and kind != "diver":
		_cry("laugh", 60)
		go("laugh")


func _brain() -> void:
	if kind == "diver":
		if t > 110 + _tone:
			from = "water"
			go("dive")
		return
	var goal: Vector2 = data.range
	var dx := target_feet().x - position.x
	if target() != null and dx != 0.0:
		facing = signi(int(signf(dx)))
	var far := absf(dx)
	var way := 0
	if far > goal.y - _tone * 0.5:
		way = facing
	elif far < goal.x and kind in ["soldier", "thrower", "officer", "bomber"]:
		way = -facing
	var view := ActWorld.view()
	var out := position.x < view.position.x + 14 or position.x > view.end.x - 14
	if out:                                 # nobody waits where he can not be seen
		way = 1 if position.x < view.get_center().x else -1
	if post and not out:
		way = 0
	if way != 0 and on_floor:
		if wall_near(way, 3):
			vel.y = -HOP                    # up the step
			on_floor = false
		elif not ground_ahead(way) and not _floor_under(way):
			way = 0
	vel.x = way * float(data.speed)
	if kind == "guard" and shield <= 0:
		vel.x = facing * 1.3
	if way == -facing and kind != "guard":
		facing = way                        # it does not walk backwards, it runs
	var before := position.x
	fall_and_move()
	walked += absf(position.x - before)


## Is there a floor to jump down to?
func _floor_under(way: int) -> bool:
	var x := box().end.x + 6 if way > 0 else box().position.x - 8
	return ActWorld.solid(Rect2i(x, int(position.y), 2, 72)) and position.y + 72 < ActWorld.bottom() + 40


func _ready_to_attack() -> bool:
	if rest_left > 0 or target() == null or not on_picture() or not on_floor and kind != "diver":
		return false
	var d := target_feet() - position
	var goal: Vector2 = data.range
	if kind == "officer":
		return called < 5
	return absf(d.x) <= maxf(goal.y, 34.0) + 10 and absf(d.y) < (34 if goal.y < 40 else 110)


func _warn(p: Dictionary) -> void:
	face_target()
	pattern = p
	_done = {}
	var d := target_middle() - muzzle()
	aim_way = Vector2(signf(d.x) if d.x != 0 else facing, 0)
	if kind in ["soldier", "bomber", "diver"] and absf(d.y) > absf(d.x) * 0.45:
		aim_way = Vector2(facing, signf(d.y)).normalized()
	go("warn")
	warned.emit(p.type)


func muzzle() -> Vector2:
	if kind == "bomber":
		return position + Vector2(facing * 20, -17)
	if absf(aim_way.y) < 0.1:
		return position + Vector2(facing * 17, -21)
	return position + (Vector2(facing * 11, -36) if aim_way.y < 0.0 else Vector2(facing * 13, -6))


func _run_pattern() -> void:
	vel.x = 0.0
	match pattern.type:
		"rifle":
			if t == 0:
				_fire("orb", aim_way * 2.0, "run_rifle")
		"tube":
			if t == 0:
				RunShots.here().fire(ActBox.FOE, muzzle(), aim_way * 1.2, {"speed": 1.2, "faster": 0.06, "most": 3.0, "size": 7, "damage": 1, "art": "rocket", "trail": true, "boom": 16, "owner": self, "turn": 0.5})
				RunFx.puff(position + Vector2(-facing * 16, -18))
				SndBox.play("run_rocket", position)
		"harpoon":
			if t == 0:
				_fire("harpoon", aim_way * 3.0, "run_throw")
		"sock":
			if t == 5:
				RunBomb.throw(get_parent(), position + Vector2(facing * 4, -34), RunBomb.arc(position + Vector2(0, -34), target_feet() + Vector2(target().vel.x * 12 if target() != null else 0.0, 0), 50 + _tone / 6),
						{"team": ActBox.FOE, "owner_body": self, "art": "sock", "hops": 0, "radius": 18.0, "damage": 1, "spin": 4})
				SndBox.play("run_throw", position, 0.1)
		"ladle", "ram":
			vel.x = facing * (2.0 if t < 7 else 0.4)
			if t >= 2 and t < 9:
				ActBox.strike(ActBox.FOE, Rect2i(int(position.x) + (4 if facing > 0 else -28), int(position.y) - 32, 24, 28), {"damage": 1, "dir": facing, "from": self, "kind": "blow", "freeze": 4, "strength": 2}, _done)
			if t == 2:
				SndBox.play("run_knife", position)
		"whistle":
			if t == 4:
				SndBox.play("run_whistle", position)
				RunFx.say(self, "TWEEEET!", 40)
				called += 1
				attacked.emit("call")
	fall_and_move()
	if t >= int(pattern.active) and st == "attack":
		go("recover")


func _fire(art: String, v: Vector2, sound: String) -> void:
	if RunShots.here().fire(ActBox.FOE, muzzle(), v, {"speed": v.length(), "size": 5, "damage": 1, "art": art, "owner": self, "life": 260}):
		RunFx.show_at("flash_s" if art == "orb" else "puff", muzzle(), facing < 0)
		SndBox.play(sound, position, 0.08)


func _panic() -> void:
	if t % 70 == 1 and t > 1:
		_cry("run", 40)
	var away := -1 if target_feet().x > position.x else 1
	if t == 1 or t % 50 == 0:
		facing = away
	if wall_near(facing, 2):
		facing = -facing
	vel.x = facing * PANIC_SPEED
	var x := position.x
	fall_and_move()
	walked += absf(position.x - x)
	if not ActWorld.view().grow(26).intersects(box()):
		killer = null
		died.emit(self)
		queue_free()


func _burn() -> void:
	if t % 18 == 0:
		facing = -facing
	vel.x = facing * 1.5
	var x := position.x
	fall_and_move()
	walked += absf(position.x - x)
	if t >= BURN:
		how = "kneel_fall"
		_die(facing)


## Slowly down under the balloon; a shot into the balloon, or the floor, ends the ride.
func _hang() -> void:
	vel = Vector2(sin(steps * 0.04) * 0.5, 0.75)
	move(vel)
	if target() != null:
		facing = 1 if target_feet().x > position.x else -1
	if on_floor:
		RunFx.toss("balloon", 1, position - Vector2(0, 44), Vector2(0.4, -2.6))
		go("move")


## A diver: first bubbles, then the head, then he stands to the hips in water.
func _dive() -> void:
	if st == "sleep":
		if not ActWorld.view().grow(-10).has_point(Vector2i(position)):
			return
		go("dive")
	hurt.on = false
	if t % 14 == 0:
		RunFx.show_at("splash", home)
	if t > 70 + _tone:
		hurt.on = true
		position = home
		RunFx.splash(home)
		go("move")
		rest_left = 24


func take(hit: Dictionary) -> String:
	if st in ["dead", "dive"]:
		return "miss"
	killer = hit.get("from") if is_instance_valid(hit.get("from")) else null
	var dir: int = hit.get("dir", 1)
	var hit_kind: String = hit.get("kind", "")
	if shield > 0 and dir == -facing and hit_kind != "blow" and not hit.get("pierces_guard", false):
		shield -= int(hit.get("damage", 1))
		_flash = 3
		if shield <= 0:
			_lose_shield(dir)
		return "block"
	if shield > 0 and hit.get("pierces_guard", false):
		_lose_shield(dir)
	if hit_kind == "fire" and st != "burn" and is_person() and kind != "diver":
		RunFx.say(self, "HOT! HOT!", 50)
		SndBox.play("run_yell", position, 0.2)
		hp = 1
		go("burn")
		return "hit"
	if st == "burn" and hit_kind == "fire":
		return "hit"
	how = {"blast": "launched", "shot": "ko", "laser": "kneel_fall"}.get(hit_kind, "knockdown") if hit.get("launch", 0.0) < 3.0 else "launched"
	if st == "hang":
		RunFx.boom(position - Vector2(0, 60), 0)
	hp -= int(hit.get("damage", 1))
	_flash = 5
	was_hit.emit(hit.get("damage", 1), "hit")
	if hp <= 0:
		_die(dir)
		if how == "launched":
			vel = Vector2(dir * (2.0 + _tone * 0.02), -4.4 - _tone * 0.02)
	elif st == "busy":
		notice()
	return "hit"


func _lose_shield(dir: int) -> void:
	shield = 0
	RunFx.toss("shield", 2, middle(), Vector2(dir * 2.4, -4.0))
	SndBox.play("run_crash", position)
	how = "ko"
	go("fright")
	_cry("see", 34)


func _die(dir: int) -> void:
	go("dead")
	hurt.on = false
	vel = Vector2(dir * 1.2, -2.0)
	SndBox.play("run_yell", position, 0.25)
	if _tone % 3 != 1:
		RunFx.toss("helmet", 0, position - Vector2(0, 34), Vector2(dir * 1.5, -3.6))
	if gift != "":
		RunPickup.lay(get_parent(), gift, middle())
	for f: Variant in friends:
		if is_instance_valid(f) and f is RunFoe:
			(f as RunFoe).scare()
	died.emit(self)


## Clip, phase and time of the picture now.
func look() -> Array:
	var loop := fmod((steps + _tone * 3) / 44.0, 1.0)
	match st:
		"busy": return [{"talk": "talk", "sit": "sit", "laugh": "laugh"}.get(act, "talk"), "loop", fmod((steps + _tone * 3) / 60.0, 1.0)]
		"climb": return ["climb", "loop", fmod(walked / 18.0, 1.0)]
		"hop": return ["hang", "loop", 0.5]
		"fright": return ["fright", "stun", clampf(float(t) / FRIGHT, 0.0, 0.999)]
		"laugh": return ["laugh", "loop", fmod(steps / 26.0, 1.0)]
		"cower": return ["cower", "loop", loop]
		"hang": return ["hang", "loop", fmod(steps / 60.0, 1.0)]
		"panic", "burn": return ["run~panic", "loop", fmod(walked / 40.0, 1.0)]
		"dead" when how == "launched" and on_floor and t > 4: return ["knockdown", "stun", 0.999]
		"dead": return [how, "stun", clampf(t / 38.0, 0.0, 0.999)]
		"warn", "attack", "recover": return _attack_look(loop)
	if absf(vel.x) > 0.1:
		return ["walk~f" if kind == "guard" and shield > 0 else "run~f", "loop", fmod(walked / (28.0 if kind == "guard" else 44.0), 1.0)]
	return ["flag" if kind == "officer" else "stand~f", "loop", fmod(steps / (30.0 if kind == "officer" else 46.0), 1.0)]


func _attack_look(loop: float) -> Array:
	var part := clampf(float(t) / (int(pattern.warn) if st == "warn" else (int(pattern.active) if st == "attack" else 14)), 0.0, 0.999)
	var phase: String = {"warn": "startup", "attack": "active", "recover": "recovery"}[st]
	match pattern.type:
		"sock": return ["throw_item", phase, part]
		"ladle": return ["sword_1", phase, part]
		"ram": return ["sword_1", phase, part] if shield <= 0 else ["stand~f", "loop", loop]
		"whistle": return ["salute" if st == "warn" else "flag", "loop", fmod(steps / 24.0, 1.0)]
	if absf(aim_way.y) > 0.1:
		return ["stand~u45" if aim_way.y < 0 else "stand~d45", "loop", loop]
	return [KIND_POSE.get(pattern.type, "stand~f"), "loop", loop]


func draw_shape() -> void:
	if st == "dive" or (st == "sleep" and from == "water") or (st == "dead" and t > 40 and t % 4 < 2):
		return
	var l := look()
	var tint := RunArt.WHITE_HOT if _flash > 2 else Color.WHITE
	var at := Vector2.ZERO
	if st == "warn" and t > int(pattern.warn) - 10:
		at.x = -facing * (1 + t % 2)                        # it shakes before it does it
	if st == "hang":
		RunArt.draw(self, "balloon", 1, Vector2(0, -44))
	RunArt.person(self, data.sheet, l[0], l[1], l[2], at, facing < 0, tint if st != "burn" else Color(0.45, 0.35, 0.35))
	if shield > 0:
		RunArt.draw(self, "shield", clampi(2 - (shield - 1) / 3, 0, 2), at + Vector2(facing * (12 if not (st == "attack") else 18), 0), facing < 0, 0.0, tint)
	if kind == "officer" and l[0] == "flag":
		RunArt.draw(self, "flag", steps / 5 % 6, at + Vector2(facing * 6, -46), facing < 0)
	if st == "burn":
		for i in 3:
			RunArt.draw(self, "fire", (steps / 3 + i * 2) % 6, Vector2(-5 + i * 5, -4 - i * 11))


func _draw() -> void:
	draw_shape()
	if st == "warn" and t % 8 < 6:
		SprFont.draw(self, "!", Vector2(-1, -size.y - 18), Color("#ffe06a"), {"outline": Color("#2a0f1c"), "scale": 1})
