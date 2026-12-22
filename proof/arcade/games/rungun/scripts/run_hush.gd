class_name RunHush
extends RunBoss
## The end: the face of the walking factory, as high as the picture. It wears two giant ear muffs and hears nothing.
## First its hands: a fist that falls and a hand with three barrels. Shoot the muffs off, and it hears the band: it goes mad,
## the eyes open (a ray along the floor), the jaw drops (coals), and behind the jaw is the stove, its heart.
## `position` is the middle of the face.

const SEAT: Vector2 = Vector2(0, -34)                 # the glass house in the forehead
const MUFF: Vector2 = Vector2(84, -6)
const EYE: Vector2 = Vector2(34, -10)
const HEART: Vector2 = Vector2(0, 44)
const RAY_HIGH: float = 14.0

var home: Vector2 = Vector2.ZERO
var floor_y: float = 160.0
var fist: Vector2 = Vector2(-104, 20)
var fist_goal: Vector2 = Vector2(-104, 20)
var barrel: Vector2 = Vector2(100, 30)
var barrel_goal: Vector2 = Vector2(100, 30)
var barrel_way: Vector2 = Vector2.LEFT
var jaw: float = 0.0                        # px it hangs open
var lid: int = 0                            # frame of the eyes
var ray_x: float = 0.0
var mad: bool = false
var shake_: Vector2 = Vector2.ZERO


static func put(into: Node, at: Vector2, ground: float) -> RunHush:
	var b := RunHush.new()
	b.size = Vector2i(170, 170)
	into.add_child(b)
	b.home = at
	b.floor_y = ground
	b.position = at + Vector2(0, 190)
	b.title = "THE GREAT HUSH"
	b.points = 30000
	b.core = "heart"
	b.attacks = {"slam": {"warn": 46, "active": 30, "recover": 44, "needs": "fist"}, "volley": {"warn": 34, "active": 62, "recover": 24, "needs": "barrel"},
		"sweep": {"warn": 30, "active": 70, "recover": 30, "needs": "fist"}, "ray": {"warn": 50, "active": 74, "recover": 44}, "coals": {"warn": 30, "active": 90, "recover": 60}}
	b.add_part("heart", 140, false)
	b.add_part("muff_l", 44)
	b.add_part("muff_r", 44)
	b.add_part("fist", 70)
	b.add_part("barrel", 60)
	b.add_part("eye_l", 30, false)
	b.add_part("eye_r", 30, false)
	return b


func _order() -> Array:
	return ["slam", "volley", "sweep", "volley"] if not mad else ["coals", "ray", "slam", "coals", "volley", "ray", "sweep"]


func _enter_step() -> bool:
	position.y = move_toward(position.y, home.y, 1.1)
	if t % 10 == 0:
		ActJuice.shake(0.35)
		SndBox.play("run_big_stomp", position)
	if t == 60:
		lid = 1
	return position.y == home.y and t > 200


func _pose() -> void:
	shake_ = Vector2(dice.randi_range(-1, 1), dice.randi_range(-1, 1)) if mad and st in ["change", "dead"] else Vector2.ZERO
	if st not in ["enter", "dead", "sleep"]:
		position = home + Vector2(sin(steps * 0.021) * (6.0 if not mad else 12.0), sin(steps * 0.05) * 2.0).round()
	fist = fist.lerp(fist_goal, 0.12)
	barrel = barrel.lerp(barrel_goal, 0.1)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		box_at(["muff_l", "muff_r"][i], Vector2(MUFF.x * s, MUFF.y), Vector2i(46, 62))
		box_at(["eye_l", "eye_r"][i], Vector2(EYE.x * s, EYE.y), Vector2i(24, 24))
	box_at("heart", HEART + Vector2(0, 2), Vector2i(74, 36))
	box_at("fist", fist + Vector2(0, 22), Vector2i(50, 46))
	box_at("barrel", barrel + barrel_way * 24.0, Vector2i(48, 34))
	open("heart", mad and jaw > 14.0 and st != "dead")
	for id: String in ["eye_l", "eye_r"]:
		open(id, mad and lid >= 2 and st != "dead")
	if st == "move":
		fist_goal = Vector2(-104, 8 + sin(steps * 0.06) * 6)
		barrel_goal = Vector2(104, 24 + sin(steps * 0.05 + 2.0) * 8)
		barrel_way = barrel_way.lerp(Vector2(-1, 0.3).normalized(), 0.1)
		jaw = lerpf(jaw, 3.0 if mad else 0.0, 0.1)
		lid = 3 if mad else (0 if steps % 300 > 14 else 1)
	if worn(core) > 0.3 and steps % 9 == 0:
		RunFx.puff(position + Vector2(dice.randf_range(-60, 60), -80))


func _warn_step() -> void:
	match now:
		"slam":
			if t < 34:
				fist_goal = Vector2(clampf(target_feet().x - position.x, -170, 120), -70)
			fist = fist.lerp(fist_goal, 0.12)
			if t == 1:
				SndBox.play("run_servo", position)
		"sweep":
			fist_goal = Vector2(-158, floor_y - position.y - 46)
		"volley":
			barrel_goal = Vector2(70, 34)
			barrel_way = barrel_way.lerp((target_feet() - Vector2(0, 16) - position - barrel).normalized(), 0.12)
		"ray":
			lid = 3 if t % 8 < 4 else 2
			ray_x = -170.0 if _turn % 2 == 0 else 150.0
			if t % 12 == 1:
				SndBox.play("run_charge", position)
		"coals":
			jaw = lerpf(jaw, 30.0, 0.1)


func _attack_step() -> void:
	match now:
		"slam":
			if t < 10:
				fist_goal.y = floor_y - position.y - 50.0
				fist.y = lerpf(fist.y, fist_goal.y, 0.5)
				strike(Rect2(position + fist + Vector2(-26, 0), Vector2(52, 52)))
			if t == 7:
				ActJuice.shake(1.0)
				SndBox.play("run_big_stomp", position + fist)
				for side: int in [-1, 1]:
					RunFx.dust(Vector2(position.x + fist.x + side * 30, floor_y), side < 0)
					shoot(Vector2(position.x + fist.x + side * 26, floor_y - 6), Vector2(side * 2.3, 0), "orb_big", {"through": true})
		"sweep":                                     # along the floor: jump over it
			fist_goal = Vector2(-158.0 + t * 4.2, floor_y - position.y - 46)
			fist = fist.lerp(fist_goal, 0.5)
			if t % 6 == 0:
				RunFx.dust(Vector2(position.x + fist.x - 20, floor_y))
			if t > 4 and t < 66:
				strike(Rect2(position + fist + Vector2(-22, 20), Vector2(44, 30)))
		"volley":
			if t % 20 == 2:
				barrel_way = barrel_way.lerp((target_feet() - Vector2(0, 16) - position - barrel).normalized(), 0.6).normalized()
				var from := position + barrel + barrel_way * 54.0
				for i in 3:
					shoot(from, barrel_way.rotated((i - 1) * 0.3) * 1.9)
				RunFx.show_at("flash_g", from, true)
				SndBox.play("run_cannon", position)
				barrel += Vector2(9, 0)
		"ray":
			lid = 3
			ray_x = move_toward(ray_x, 150.0 if _turn % 2 == 0 else -170.0, 4.6)
			if has("eye_l") or has("eye_r"):
				var hit := Vector2(position.x + ray_x, floor_y)
				if t % 3 == 0:
					RunFx.show_at("spark", hit)
					SndBox.play("run_laser", hit)
				if t % 10 == 0:
					RunFx.show_at("boom_s", hit - Vector2(0, 6))
				strike(Rect2(hit + Vector2(-6, -RAY_HIGH), Vector2(12, RAY_HIGH)), "fire")
			elif t == 1:
				go("recover")
		"coals":
			jaw = 30.0
			if t % 15 == 5:
				var from := position + HEART + Vector2(0, 8)
				var v := RunBomb.arc(from, Vector2(target_feet().x + dice.randf_range(-50, 50), floor_y), 46)
				RunBomb.throw(get_parent(), from, v, {"team": ActBox.FOE, "owner_body": self, "art": "orb_big", "hops": 1, "radius": 18.0, "damage": 1, "spin": 4})
				RunFx.puff(from)
				SndBox.play("run_pop", from)


func _recover_step() -> void:
	if now == "coals":
		jaw = 30.0 if t < 44 else lerpf(jaw, 3.0, 0.15)
	elif now in ["slam", "sweep"] and t > 26:
		fist_goal = Vector2(-104, 10)


func _part_gone(id: String) -> void:
	var at := position + ({"muff_l": Vector2(-MUFF.x, MUFF.y), "muff_r": MUFF, "fist": fist + Vector2(0, 20), "barrel": barrel, "eye_l": Vector2(-EYE.x, EYE.y), "eye_r": EYE}[id] as Vector2)
	RunFx.boom(at, 2)
	RunFx.scrap(at, ["bit_steel", "bit_red"] if id.begins_with("muff") else ["bit_steel", "bit_brass"], 20, 4.6)
	match id:
		"muff_l", "muff_r":
			RunFx.toss("hush_muff1", 0, at, Vector2(-2.0 if id == "muff_l" else 1.2, -4.4))
			if not has("muff_l") and not has("muff_r") and not mad:
				mad = true
				angry = true
				_turn = 0
				RunShots.here().clear(ActBox.FOE)
				go("change")
				SndBox.play("run_fanfare", position)
				RunFx.say(self, "MUUUSIC?! NOOO!", 100, 24)
		"fist": RunFx.toss("hush_fist1", 0, at, Vector2(-1.0, -5.0))
		"barrel": RunFx.toss("hush_gun1", 0, at, Vector2(1.0, -5.0))
	if st in ["warn", "attack"] and attacks[now].get("needs", "") == id:
		go("recover")


func _change_step() -> bool:
	lid = 3 if t % 10 < 5 else 1
	jaw = 14.0 + sin(t * 0.6) * 12.0
	if t % 12 == 0:
		ActJuice.shake(0.5)
		RunFx.pop(position + Vector2(dice.randf_range(-90, 90), -40), "!?", Color("#ffe06a"))
	return t > 100


func _dead_step() -> void:
	jaw = 30.0
	lid = 3 if t % 6 < 3 else 4
	if t == 1:
		RunFx.chain(Rect2(position - Vector2(80, 80), Vector2(160, 150)), 44, 5, 2)
	if t % 14 == 0:
		RunFx.scrap(position + Vector2(dice.randf_range(-70, 70), dice.randf_range(-70, 40)), ["bit_steel", "bit_brass", "bit_red"], 8, 4.2)
	if t > 60:
		position.y += 0.5 if t % 2 else 1.0
		ActJuice.shake(0.3)
	if t == 226:
		ActJuice.flash(0.9)
		RunFx.boom(Vector2(position.x, floor_y - 30), 2)
		RunFx.scrap(Vector2(position.x, floor_y - 40), ["bit_steel", "bit_brass", "bit_red", "wheel"], 50, 7.0)
		var marshal := RunFoe.person("officer", {"hp": 1, "points": 5000, "gift": "medal"})
		get_parent().add_child(marshal)
		marshal.place(Vector2(position.x, floor_y - 60))
		marshal.go("panic")
		RunFx.say(marshal, "I ONLY WANTED TO NAP!", 110)
		queue_free()


func hurt_state() -> int:
	var broken := 0
	for id: String in ["muff_l", "muff_r", "eye_l", "eye_r"]:
		broken += int(not has(id))
	return clampi(maxi(broken, ceili(worn(core) * 3.0)), 0, 3)


func _arm(from: Vector2, to: Vector2, side: float, c: Color) -> void:
	var el := RunWalker.knee(from, to, 62.0, 62.0, side) if from.distance_to(to) < 122.0 else from.lerp(to, 0.5)
	for pair: Array in [[from, el], [el, to]]:
		RunArt.draw(self, "hush_arm", 0, pair[0], false, ((pair[1] as Vector2) - pair[0]).angle() - PI / 2.0, c)


func _draw() -> void:
	if st == "sleep":
		return
	var o := shake_
	RunArt.draw(self, "hush%d" % hurt_state(), 0, o)
	if jaw > 2.0:
		RunArt.draw(self, "hush_heart", steps / 6 % 4, o + HEART, false, 0.0, tint(core))
	RunArt.draw(self, "hush_jaw%d" % int(worn(core) > 0.5), 0, o + Vector2(0, 26 + jaw))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var eye: String = ["eye_l", "eye_r"][i]
		RunArt.draw(self, "hush_eye", lid if has(eye) else 4, o + Vector2(EYE.x * s, EYE.y), false, 0.0, tint(eye))
		var muff: String = ["muff_l", "muff_r"][i]
		if has(muff):
			RunArt.draw(self, "hush_muff%d" % int(worn(muff) > 0.5), 0, o + Vector2(MUFF.x * s, MUFF.y) + Vector2(sin(steps * 0.2) * 1.4, 0), i == 1, 0.0, tint(muff))
	RunArt.draw(self, "hush_seat", 0, o + SEAT)
	if st != "dead":
		RunArt.person(self, "officer", "fright" if mad and steps % 120 < 40 else ("laugh" if not mad else "talk"), "loop" if not (mad and steps % 120 < 40) else "stun", fmod(steps / 34.0, 1.0), o + SEAT + Vector2(0, 9), true)
	draw_rect(Rect2(o + SEAT + Vector2(-24, -6), Vector2(48, 16)), Color("#15121c"))
	draw_rect(Rect2(o + SEAT + Vector2(-23, -5), Vector2(46, 14)), Color("#f0b840"))
	draw_rect(Rect2(o + SEAT + Vector2(-23, -5), Vector2(46, 2)), Color("#ffe890"))
	draw_rect(Rect2(o + SEAT + Vector2(-23, 6), Vector2(46, 3)), Color("#8a5028"))
	if has("fist") and st != "dead":
		_arm(Vector2(-70, 50), fist, 1.0, tint("fist"))
		RunArt.draw(self, "hush_fist%d" % int(worn("fist") > 0.5), 0, fist, false, 0.0, tint("fist"))
	if has("barrel") and st != "dead":
		_arm(Vector2(70, 50), barrel, -1.0, tint("barrel"))
		RunArt.along(self, "hush_gun%d" % int(worn("barrel") > 0.5), 0, barrel, barrel_way, tint("barrel"))
	_draw_marks()


func _draw_marks() -> void:
	var ground := floor_y - position.y
	if st == "warn" and now == "slam":
		var half := 26.0
		draw_rect(Rect2(fist.x - half, ground - 2, half * 2, 2), Color("#ff5a3c") if t % 8 < 4 else Color("#ffe06a"))
	if now == "ray" and st in ["warn", "attack"]:
		for i in 2:
			if has(["eye_l", "eye_r"][i]):
				var a := Vector2(EYE.x * (-1.0 if i == 0 else 1.0), EYE.y)
				var b := Vector2(ray_x, ground)
				if st == "warn":
					if t % 6 < 3:
						draw_line(a, b, Color("#ff8a5a"), 1.0)
				else:
					draw_line(a, b, Color("#e0332a"), 6.0)
					draw_line(a, b, Color("#ffb04a"), 4.0)
					draw_line(a, b, Color.WHITE, 2.0)
