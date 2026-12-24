class_name CasHero
extends ActHero
## Orrin Sable, warden of the candles: the hero of the action kit with two hands, a slide, a leap to the ceiling and a
## walk as mist. What he may do comes from his feel (feel.off); what he carries comes from the game.

signal threw(id: String)               # the hand opens: the game makes the thing fly
signal skill(i: int)                   # 0 or 1: the buttons for skills
signal low_wax

const SLIDE_SPEED: float = 3.3         # px a step
const SLIDE_STEPS: int = 20
const RISE_SPEED: float = 8.0          # px a step
const RISE_STEPS: int = 18             # 18 x 8 = 144 px, and a little swing at the top
const MIST_SPEED: float = 1.5
const MIST_LEAST: int = 12             # steps
const MIST_EVERY: int = 14             # steps for one drop of wax
const DROP_SKILLS: Array[String] = ["slide", "rise", "mist"]

var arms: Array[String] = ["blade", ""]
var hand: int = 0
var throws: Array[String] = ["", ""]    # what the skill buttons throw
var down_blow: String = "drop"
var wax: int = 0
var wax_max: int = 20
var grates: Array[ActSolid] = []
var view := CasHeroView.new()
var _throwing: String = ""


func _init() -> void:
	super()
	painter = view.draw
	has_clip = view.art.has
	buf[ActInput.AIM] = 0
	spike_damage = 6


## which: "hunter" for the house, "runner" for the turning house.
func learn(which: String) -> void:
	var f := ActFeel.preset(which)
	CasArms.teach(f, 1.0 if which == "hunter" else CasArms.RUN_PACE)
	f.parry = 9                          # only the candle guard opens it
	f.off.append("parry")
	if which == "hunter":
		f.off.append_array(DROP_SKILLS)
		down_blow = "drop"
	else:
		f.off.append_array(["rise", "mist"])
		down_blow = "slam"
	for st_: String in ["slide", "rise", "mist"]:
		f.table[st_] = []
	f.table["slide"] = ["jump"]
	f.table["rise"] = ["attack", "jump"]
	feel = f
	take_hand(0)


func take_hand(i: int) -> void:
	if arms[i] == "":
		return
	if i != hand:
		chain_i = 0
	hand = i
	CasArms.hold(feel, arms[i], down_blow)


func _stand_tall() -> void:
	if st != "slide":
		super()


func _step() -> void:
	super()
	for g in grates:
		g.on = st != "mist"
		g.visible = true


func _try_attack() -> void:
	for i in 2:
		if buf[[ActInput.SPECIAL, ActInput.AIM][i]] > 0:
			buf[[ActInput.SPECIAL, ActInput.AIM][i]] = 0
			skill.emit(i)
	if buf[ActInput.SHOOT] > 0 and (can("attack") or st == "attack" and attack.allows("next", t, connected)):
		buf[ActInput.SHOOT] = 0
		if arms[1] != "":
			take_hand(1)
			buf[ActInput.ATTACK] = 1
		else:
			skill.emit(2)
	elif buf[ActInput.ATTACK] > 0 and hand == 1 and (can("attack") or st == "attack" and attack.allows("next", t, connected)):
		take_hand(0)
	super()


## Throws the thing with this name, if the hand is free.
func throw(id: String) -> bool:
	if not can("attack"):
		return false
	_throwing = id
	start_attack("throw")
	return true


func _attack() -> void:
	if attack.name == "throw" and t == attack.startup:
		threw.emit(_throwing)
	super()


func _try_jump() -> void:
	if st == "crouch" and buf[ActInput.JUMP] > 0 and held & ActInput.DOWN and feel.has("slide") and ActWorld.solid(Rect2i(box().position.x, box().end.y, size.x, 1)):
		press(ActInput.JUMP)
		go("slide")
		size = Vector2i(feel.size.x, feel.crouch_height - 2)
		_done = {}
		ActJuice.dust(position, -facing)
		dashed.emit("slide")
		return
	super()


func _try_dash() -> void:
	if buf[ActInput.DASH] > 0 and held & ActInput.UP and on_floor and feel.has("rise") and can("dash"):
		press(ActInput.DASH)
		go("rise")
		on_floor = false
		ActJuice.dust(position, -1.0)
		ActJuice.dust(position, 1.0)
		ActJuice.shake(0.15)
		dashed.emit("rise")
		return
	super()


func _do_state() -> void:
	match st:
		"slide": _slide_on()
		"rise": _rise_on()
		"mist": _mist_on()
		_: super()


func _slide_on() -> void:
	var tight := not can_stand()
	vel = Vector2(facing * SLIDE_SPEED, 0.0)
	move(vel)
	if t % 3 == 0:
		ActJuice.dust(position, -facing)
	for r in ActBox.strike(ActBox.HERO, box().grow(2), {"name": "slide", "damage": 3, "knock": 1.4 * facing, "stun": 16, "freeze": 3, "weight": "light", "from": self, "dir": facing, "kind": "blow"}, _done):
		connected_hit.emit("slide", r.result)
	if not on_floor:
		go("air")
		_stand_tall()
	elif wall != 0 or (t >= SLIDE_STEPS and not tight):
		vel.x = 0.0
		if can_stand():
			go("stand")
		else:
			go("crouch")
			size = Vector2i(feel.size.x, feel.crouch_height)


func _rise_on() -> void:
	vel = Vector2(0.0, -RISE_SPEED)
	move(vel)
	ActJuice.dust(position, 0.0)
	if t >= RISE_STEPS or head_hit:
		vel = Vector2(stick.x * feel.run_speed, -1.6 if not head_hit else 0.5)
		go("air")
		_fresh = true
		_cut = false


## Holding the button costs wax; inside a grate the mist can not end.
func start_mist() -> void:
	if not feel.has("mist") or st not in ["stand", "air", "crouch"]:
		return
	if wax <= 0:
		low_wax.emit()
		return
	go("mist")
	ActJuice.burst(middle(), 10, Color("#a8b8e8"))


func _mist_on() -> void:
	hurt.safe = maxi(hurt.safe, 2)
	if t % MIST_EVERY == 1:
		wax = maxi(wax - 1, 0)
	vel = Vector2(stick.x * MIST_SPEED, clampf(vel.y + 0.04, -0.4, 0.8) if stick.y >= 0 else -0.5)
	if stick.x != 0:
		facing = stick.x
	move(vel)
	var inside := grates.any(func(g: ActSolid) -> bool: return g.rect().intersects(box()))
	if not inside and t >= MIST_LEAST and (held & ActInput.SPECIAL == 0 or wax <= 0):
		vel = Vector2.ZERO
		go("stand" if on_floor else "air")
		ActJuice.burst(middle(), 10, Color("#a8b8e8"))


func take(hit: Dictionary) -> String:
	if st in ["mist", "rise"] and hit.get("kind", "") != "spikes" or (st == "slide" and hit.get("kind", "") == "touch"):
		return "miss"
	return super(hit)


func state() -> Dictionary:
	var s := super()
	match st:
		"slide": s.merge({"clip": "slide", "phase": "active", "t": 0.0}, true)
		"rise": s.merge({"clip": "rise", "phase": "loop", "t": 0.0}, true)
		"mist": s.merge({"clip": "fall", "phase": "loop", "t": 0.0}, true)
		"dead": s.t = clampf(t / 40.0, 0.0, 1.0)
	return s


func show_picture() -> void:
	view.step(self)
	super()
	if st == "mist":
		modulate.a = 0.4
