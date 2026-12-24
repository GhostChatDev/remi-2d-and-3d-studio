class_name RunCrab
extends RunBoss
## The scrap crab, half way: a crane that has eaten a yard. Four legs that really step, a claw that comes along the floor,
## a magnet that lets bales of scrap fall on you, a gun, and a jump that sends a wave along the floor.
## `position` is the middle of the floor under it.

const FLOOR_Y: float = 0.0
const HIGH: float = 62.0                    # px of the body over the floor
const THIGH: float = 38.0
const SHIN: float = 44.0
const ARM: float = 46.0

var home: Vector2 = Vector2.ZERO
var lift: float = 0.0                       # px it is in the air
var squat: float = 0.0
var feet: Array[Vector2] = []               # places in the world
var goals: Array[Vector2] = []
var swing: Array[int] = [0, 0, 0, 0]
var claw: Vector2 = Vector2(-110, -60)      # seen from the feet
var claw_goal: Vector2 = Vector2(-110, -60)
var bite: float = 0.4                       # how far it is open
var magnet: Vector2 = Vector2(30, -140)
var bale_on: bool = false
var drop_x: float = 0.0


static func put(into: Node, at: Vector2) -> RunCrab:
	var b := RunCrab.new()
	b.size = Vector2i(120, 80)
	into.add_child(b)
	b.home = at
	b.position = at + Vector2(230, 0)
	b.title = "SCRAP CRAB"
	b.points = 10000
	b.attacks = {"snip": {"warn": 40, "active": 46, "recover": 34, "needs": "claw"}, "bale": {"warn": 54, "active": 30, "recover": 26, "needs": "magnet"},
		"fan": {"warn": 32, "active": 50, "recover": 26, "needs": "gun"}, "stomp": {"warn": 34, "active": 60, "recover": 46}, "embers": {"warn": 34, "active": 70, "recover": 20}}
	b.add_part("body", 150)
	b.add_part("claw", 46)
	b.add_part("magnet", 34)
	b.add_part("gun", 30)
	for i in 4:
		b.feet.append(b.position + Vector2(b._hip_x(i) * 1.5, 0))
		b.goals.append(b.feet[i])
	return b


func _hip_x(i: int) -> float:
	return [-52.0, 50.0, -30.0, 28.0][i]


func _order() -> Array:
	return ["snip", "fan", "bale", "stomp"] if not angry else ["snip", "embers", "stomp", "fan", "bale", "snip"]


func _enter_step() -> bool:
	position.x = move_toward(position.x, home.x, 1.6)
	return position.x == home.x


func _move_step() -> void:
	var goal := clampf(target_feet().x + 120.0, home.x - 60.0, home.x + 24.0)
	position.x = move_toward(position.x, goal, 0.9 if angry else 0.6)
	claw_goal = Vector2(-104, -52 + sin(steps * 0.05) * 6)
	bite = 0.35 + sin(steps * 0.1) * 0.12
	magnet = magnet.lerp(Vector2(20 + sin(steps * 0.03) * 30, -142), 0.05)


func _warn_step() -> void:
	match now:
		"snip":
			claw_goal = Vector2(-88, -84)
			bite = 0.9 + sin(t * 0.9) * 0.1
			if t == 1:
				SndBox.play("run_servo", position)
		"bale":
			bale_on = true
			if t < 34:
				drop_x = clampf(target_feet().x, ActWorld.view().position.x + 20, ActWorld.view().end.x - 20)
			magnet = magnet.lerp(Vector2(drop_x - position.x, -150), 0.14)
			if t == 1:
				SndBox.play("run_servo", position)
		"stomp", "embers":
			squat = lerpf(squat, 16.0, 0.14)
		"fan":
			if t % 8 == 0:
				RunFx.show_at("flash_s", gun_at(), true)


func _attack_step() -> void:
	match now:
		"snip":
			if t < 18:                          # low along the floor: jump it
				claw_goal = Vector2(clampf(target_feet().x - position.x + 10.0, -220, -90) if t < 3 else claw_goal.x, -16)
				claw = claw.lerp(claw_goal, 0.3)
			bite = 0.95 if t < 20 else 0.0
			if t == 20:
				SndBox.play("run_snap", position + claw)
				ActJuice.shake(0.4)
			if t >= 8 and t < 26:
				strike(Rect2(position + claw + Vector2(-46, -16), Vector2(48, 30)))
		"bale":
			if t == 1:
				bale_on = false
				RunBomb.throw(get_parent(), position + magnet + Vector2(0, 50), Vector2(0, 1), {"team": ActBox.FOE, "owner_body": self, "art": "bale", "hops": 0, "radius": 24.0, "damage": 1, "size": Vector2i(26, 26)})
		"fan":
			if t % 16 == 1:
				var way := (target_feet() - Vector2(0, 16) - gun_at()).normalized()
				for i in 5:
					shoot(gun_at(), way.rotated((i - 2) * 0.26) * 1.7)
				RunFx.show_at("flash_g", gun_at(), true)
				SndBox.play("run_rifle", position)
		"stomp":
			squat = lerpf(squat, -4.0, 0.3)
			lift = maxf(sin(minf(t / 44.0, 1.0) * PI) * 58.0, 0.0)
			position.x = move_toward(position.x, clampf(target_feet().x + 90.0, home.x - 90.0, home.x + 24.0), 1.6 if t < 44 else 0.0)
			if t == 44:
				squat = 18.0
				ActJuice.shake(0.9)
				SndBox.play("run_big_stomp", position)
				for side: int in [-1, 1]:
					RunFx.dust(position + Vector2(side * 60, 0), side < 0)
					shoot(position + Vector2(side * 50, -7), Vector2(side * 2.6, 0), "orb_big", {"through": true})
				strike(Rect2(position + Vector2(-60, -40), Vector2(120, 40)))
		"embers":
			squat = lerpf(squat, 0.0, 0.2)
			if t % 7 == 0:
				var from := position + Vector2(-38 + (t / 7 % 3) * 11, -HIGH - 56)
				RunFx.puff(from)
				shoot(from, Vector2(dice.randf_range(-2.4, 0.9), -dice.randf_range(2.6, 3.8)), "orb", {"pull": 0.055})
				SndBox.play("run_pop", from, 0.2)


func _recover_step() -> void:
	lift = 0.0
	squat = lerpf(squat, 0.0, 0.07)
	if now == "snip" and t > 16:
		claw_goal = Vector2(-104, -52)


func _part_gone(id: String) -> void:
	var at: Vector2 = position + ({"claw": claw, "magnet": magnet, "gun": Vector2(-60, -44)}[id] as Vector2)
	RunFx.boom(at, 2)
	RunFx.scrap(at, ["bit_red", "bit_steel", "bit_brass"], 18, 4.4)
	if id == "claw":
		RunFx.toss("claw_top1", 0, at, Vector2(-1.4, -5.4))
		RunFx.toss("claw_low1", 0, at, Vector2(1.0, -4.0))
	elif id == "magnet":
		bale_on = false
		RunFx.toss("magnet1", 0, at, Vector2(0.6, -2.0))
	parts[core].hp = maxi(parts[core].hp - 14, 1)
	if st in ["warn", "attack"] and attacks[now].get("needs", "") == id:
		go("recover")


func gun_at() -> Vector2:
	return position + Vector2(-96, _body_y() + 2)


func _body_y() -> float:
	return -HIGH - lift + squat


func _pose() -> void:
	if not angry and health() < 0.5 and st != "dead":
		angry = true
		RunFx.say(self, "MY LUNCH BREAK!", 70, 130)
		SndBox.play("run_whistle", position)
	for i in 4:
		var rest_ := position + Vector2(_hip_x(i) * 1.55, 0)
		if lift > 1.0 or st == "enter" and absf(feet[i].x - rest_.x) > 70:
			feet[i] = Vector2(rest_.x, position.y - lift * 0.8)
			continue
		if swing[i] > 0:
			swing[i] -= 1
			feet[i] = feet[i].lerp(goals[i], 1.0 / (swing[i] + 1))
			feet[i].y = position.y - sin(swing[i] / 10.0 * PI) * 12.0
			if swing[i] == 0:
				SndBox.play("run_stomp", feet[i], 0.12)
				RunFx.dust(feet[i])
		elif absf(feet[i].x - rest_.x) > 13.0 and swing[(i + 1) % 4] == 0 and swing[(i + 3) % 4] == 0:
			goals[i] = Vector2(rest_.x + signf(rest_.x - feet[i].x) * 9.0, position.y)
			swing[i] = 10
	claw = claw.lerp(claw_goal, 0.12)
	box_at("body", Vector2(0, _body_y() - 16), Vector2i(112, 58))
	box_at("claw", claw + Vector2(-14, 0), Vector2i(44, 34))
	box_at("magnet", magnet + Vector2(0, 10), Vector2i(40, 26))
	box_at("gun", Vector2(-80, _body_y() + 2), Vector2i(28, 16))
	if hurt_state() > 0 and steps % 12 == 0:
		RunFx.puff(position + Vector2(dice.randf_range(-40, 40), _body_y() - 40))


func hurt_state() -> int:
	return clampi(int(worn(core) * 3.0), 0, 2)


func _dead_step() -> void:
	lift = 0.0
	squat = minf(squat + 0.25, 34.0)
	if t == 1:
		RunFx.chain(Rect2(position + Vector2(-70, -110), Vector2(140, 100)), 26, 5, 2)
	if t % 20 == 0:
		RunFx.scrap(position + Vector2(dice.randf_range(-50, 50), -70), ["bit_brass", "bit_steel", "wheel"], 7, 4.0)
	if t == 134:
		ActJuice.flash(0.7)
		RunFx.scrap(position + Vector2(0, -50), ["bit_brass", "bit_steel", "bit_red", "wheel"], 40, 6.0)
		var man := RunFoe.person("soldier", {"hp": 1})
		get_parent().add_child(man)
		man.place(position + Vector2(20, -50))
		man.go("panic")
		RunFx.say(man, "I QUIT!", 70)
		queue_free()


func _leg(i: int, dark: float) -> void:
	var hip := Vector2(_hip_x(i), _body_y() + 6)
	var foot := feet[i] - position - Vector2(0, 8)
	var k := RunWalker.knee(hip, foot, THIGH, SHIN, 1.0 if i % 2 == 0 else -1.0)
	var c := tint(core).darkened(dark)
	RunArt.draw(self, "crab_thigh", 0, hip, false, (k - hip).angle() - PI / 2.0, c)
	RunArt.draw(self, "crab_shin", 0, k, false, (foot - k).angle() - PI / 2.0, c)
	RunArt.draw(self, "crab_foot", 0, foot, false, 0.0, c)


func _draw() -> void:
	if st == "sleep":
		return
	_leg(2, 0.4)
	_leg(3, 0.4)
	var shake := Vector2(dice.randi_range(-1, 1), 0) if st == "dead" or (st == "warn" and t > 24) else Vector2.ZERO
	var top := Vector2(26, _body_y() - 44)
	if has("magnet"):
		var c := tint("magnet")
		var bow := RunWalker.knee(top, magnet - Vector2(0, 12), 58.0, 58.0, -1.0)
		RunArt.draw(self, "crab_arm", 0, top, false, (bow - top).angle() - PI / 2.0, c)
		RunArt.draw(self, "crab_arm", 0, bow, false, (magnet - bow).angle() - PI / 2.0, c)
		draw_line(magnet - Vector2(0, 14), magnet, Color("#12141f"), 2.0)
		if bale_on:
			RunArt.draw(self, "bale", 0, magnet + Vector2(0, 54))
		RunArt.draw(self, "magnet%d" % int(worn("magnet") > 0.5), 0, magnet, false, sin(steps * 0.08) * 0.08, c)
	if st == "warn" and now == "bale":
		var x := drop_x - position.x
		for q in 3:
			draw_rect(Rect2(x - 14 + q * 11, -2, 7, 2), Color("#ff5a3c") if t % 8 < 4 else Color("#ffe06a"))
	RunArt.draw(self, "crab%d" % hurt_state(), 0, Vector2(0, _body_y()) + shake, true, 0.0, tint(core))
	if has("gun"):
		RunArt.along(self, "crab_gun", 0, Vector2(-62, _body_y() + 2) + shake, Vector2(-1, 0.1), tint("gun"))
	_leg(0, 0.0)
	_leg(1, 0.0)
	if has("claw"):
		var c := tint("claw")
		var sh := Vector2(-56, _body_y() - 4)
		var el := RunWalker.knee(sh, claw, 50.0, 50.0, -1.0) if sh.distance_to(claw) < 98.0 else sh.lerp(claw, 0.5)
		RunArt.draw(self, "crab_arm", 0, sh, false, (el - sh).angle() - PI / 2.0, c)
		RunArt.draw(self, "crab_arm", 0, el, false, (claw - el).angle() - PI / 2.0, c)
		var n := int(worn("claw") > 0.5)
		RunArt.draw(self, "claw_low%d" % n, 0, claw, true, -bite * 0.5, c)
		RunArt.draw(self, "claw_top%d" % n, 0, claw, true, bite * 0.6, c)
