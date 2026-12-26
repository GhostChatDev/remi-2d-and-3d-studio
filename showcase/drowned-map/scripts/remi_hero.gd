class_name RemiHero
extends CmbHero
## Remi in the game: the hero of kit combo with what only a frog can do on top. His list is data/hero.json; RemiAir has the numbers of wheel and whirligig, RemiTongue those of the tongue.
##   var s := CmbScene.make(world, map, {"hero": RemiHero.new(), "feel": false, "list": CmbList.open("res://data/hero.json")})
##   PntSkin.wear(s.hero, "res://art/remi");  RemiFeel.wear(s.hero, skin)
## Buttons: jump again in the air = the pond leap; after it a tap of the stroke = the pencil wheel, holding it = the whirligig; AIM = the tongue (with down: the next kind of spark).
## What he has not learned yet:  hero.feel.lock("wall" | "tongue" | "pencil_wheel" | "whirligig" | "skip")
## The button guard (CmbGuard): block and repel; the final stroke is the stroke itself when a foe kneels. Numbers and duelists: data/duel.json.
##   hero.guard.wakes = 1        Mote wakes him once where he falls; signals fell and woke. A lamp by the way sets it again
## Others may put him into a state:  hero.throws(vel)   hero.snatch(true)   hero.strolls = true

signal wheeled(hits: int)
signal licked(what: Object)
signal dodged(kind: String, from: CmbFoe)            # a perfect one, see RemiDodge

const SAILS: float = 0.016                  # body heights he falls in a step under the umbrella
const HOT: float = 1.25
const THROWN_FROM: int = 3                 # a blow so heavy throws him onto his back (ActWeight.HEAVY)
const THROWN: Vector2 = Vector2(4.6, 7.2)      # body heights a second: back and up
const STEPS_BACK: Vector2 = Vector2(1.7, 1.5)       # what lighter blows do: he hops back, body heights a second, twice as much for one of middle weight
const LIES: int = 52                       # steps on his back; each button he presses takes MASH off
const MASH: int = 5
const UP: int = 18                         # steps from his back onto his feet
const STICKS: int = 40                     # steps he clings to a wall before he begins to slide
const SLIDES: float = 0.9                  # body heights a second
const LEAPS_OFF: Vector2 = Vector2(1.15, 1.25)       # off a wall: times his run, body heights
const STROLL: float = 0.30                 # of his run
const WADES: float = 0.45

var air := RemiAir.new()
var tongue := RemiTongue.new()
var skill := RemiSkill.new()
var form: NerinForm = null                 # the two of them: who leads
var dodge := RemiDodge.new()
var sharp: int = 0                         # steps in which his next stroke is stronger, after a perfect dodge
var strolls: bool = false
var in_water: bool = false
var skips: bool = true                     # the skipping stone; the end of story 1 brings it
var _lies: int = 0
var _grip: int = 0
var _keys: int = 0


func _init() -> void:
	super()
	tongue.hero = self
	add_child(tongue)
	skill.hero = self
	dodge.hero = self
	add_child(skill)
	skill.arts = RemiArts.new()
	skill.arts.hero = self
	add_child(skill.arts)
	repelled.connect(func(_hit: Dictionary, _chain: int, _at: Vector2) -> void: skill.gain(float(SkillBook.book().mana.repel)); _answers = 60)
	guarded.connect(_thorns)
	dodged.connect(func(_k: String, _f: CmbFoe) -> void: _tailwind = 180 if gifts.has("tailwind") else 0)


func takes(from: CmbList, tall_px: float = 240.0) -> void:
	super(from, tall_px)
	var h := float(feel.size.y)
	feel.wall_slide = SLIDES * h / 60.0
	feel.wall_reach = roundi(0.05 * h)
	feel.kick_height = LEAPS_OFF.y * h
	feel.kick_speed = feel.run_speed * LEAPS_OFF.x
	feel.kick_lock = 11
	feel.ledge = true
	feel.ledge_steps = 24
	feel.table["gather"] = []
	feel.table["pencil_wheel"] = ["jump"]
	feel.table["whirligig"] = []
	feel.table["tongue"] = []
	feel.table["swing"] = []
	feel.table["thrown"] = []
	feel.table["beetle"] = []
	feel.table["up"] = []
	feel.table["snatched"] = []
	feel.table["dodge"] = []
	guards(CmbDuel.learn((get_script() as Script).resource_path.get_base_dir().get_base_dir().path_join("data/duel.json")).get("guard", {}))


var _turned: bool = false
var _tailwind: int = 0                     # steps in which he runs faster, Rose's gift after a dodge
var _dew: int = 0                          # the last twenty of a chain that brought mana
var gifts: Dictionary = {}                 # what his skills give together (SkillBook.sums)
var hot: int = 0                           # steps in which he strikes harder: a pepper bun
var _luck := RandomNumberGenerator.new()
var _answers: int = 0                      # steps in which a stroke after a repel still counts twice


## After takes(): the skills that work by themselves.
func gifted(sum: Dictionary) -> void:
	gifts = sum
	var numbers: Dictionary = CmbDuel.learn((get_script() as Script).resource_path.get_base_dir().get_base_dir().path_join("data/duel.json")).get("guard", {}).duplicate(true)
	guards(numbers)
	var n: Dictionary = guard.n
	n.window = (n.window as Array).map(func(w: float) -> float: return w + float(sum.get("ward", 0)) if w > 0 else w)
	n.back_block = float(n.back_block) * (1.0 - float(sum.get("firm", 0.0)))
	n.back_repel = float(n.back_repel) * (1.0 - float(sum.get("firm", 0.0)))
	feel.air_dashes += int(sum.get("breath", 0))
	skill.most = float(SkillBook.book().mana.most) + float(sum.get("mana", 0))
	skill.thrift = float(sum.get("thrift", 0.0))
	skill.mana = minf(skill.mana, skill.most)


func _step() -> void:
	_answers = maxi(_answers - 1, 0)
	hot = maxi(hot - 1, 0)
	if gifts.has("glide") and st == "air" and held & ActInput.JUMP and vel.y > SAILS * feel.size.y:
		vel.y = SAILS * feel.size.y                # under his umbrella
	sharp = maxi(sharp - 1, 0)
	_tailwind = maxi(_tailwind - 1, 0)
	if st == "attack" and gifts.has("flow") and _steps % 7 == 0 and CmbCounter.current != null and CmbCounter.current.count >= 30 and not attack.is_active(t):
		t += 1
	if on_floor or st in ["wall", "ledge", "swing"]:
		air.rests()
	_keys = held
	in_water = RemiAir.wet(position - Vector2(0, 4))
	super()


func jump(height: float, kind: String) -> void:
	var out := st
	super(height, kind)
	if kind == "air":
		air.leapt = true
	elif kind == "floor" and in_water:
		vel.y *= 0.92
		tell("out_of_water")
	if out == "pencil_wheel":
		air.used_wheel = false                 # from foe to foe


func go(to: String) -> void:
	var was := st
	super(to)
	if was == "pencil_wheel" and to != "pencil_wheel":
		wheeled.emit(air.hits)
	if to == "wall":
		_grip = 0
	if was == "swing" and to != "swing":
		tongue.let_go()


func _try_actions() -> void:
	if st == "dead":
		return
	if dodge.tries() or st == "dodge":
		return
	if skill.tries() or skill.now != "" and st != "stand":
		return
	if st in ["thrown", "beetle", "up", "snatched"] or guard.tries():
		return
	if st == "whirligig":                      # a stroke, a full stop or a roll ends it at once
		if air.t > RemiAir.STAYS and (held & ActInput.ATTACK == 0 or buf[ActInput.DASH] > 0 or stick.y > 0 and buf[ActInput.ATTACK] > 0):
			go("air")
		else:
			return
	if held & ActInput.SPECIAL == 0:
		_whirl_anew = true
	tongue.tries()
	super()
	if st == "spin":
		_whirl_anew = false


func _try_jump() -> void:
	if st == "pencil_wheel":                   # the skipping stone: off what the wheel hit
		if buf[ActInput.JUMP] > 0 and air.hits > 0 and skips and feel.has("skip") and air.t > 6:
			jump(feel.air_jump_height, "air")
		return
	super()


## His compass needs the ground, and the button pressed anew: whoever leaps out of it with the button still held leaps, and that is all.
func can(action: String) -> bool:
	if action == "spin" and (not on_floor or not _whirl_anew):
		return false
	return super(action)


var _whirl_anew: bool = true


## The buttons still held begin neither the tongue nor the whirl until they were let go.
func hushes() -> void:
	_whirl_anew = false
	tongue.hushes()


## Nerin's own row: a stroke in her slide, and she leaps out of it with the blade round over her head; the flat stroke and the crash of ice come after it.
const OUT: Vector2 = Vector2(1.15, 0.78)   # times her run ahead, body heights up
var _wants_out: bool = false


func _leaps_out() -> bool:
	if not feel.attacks.has("ice_leap"):
		return false
	if t < 2:
		_wants_out = false
	if buf[ActInput.ATTACK] > 0:
		press(ActInput.ATTACK)
		_wants_out = true
	if not _wants_out or t < 9 or not can_stand():
		return true
	_wants_out = false
	go("air")
	on_floor = false
	vel = Vector2(facing * feel.run_speed * OUT.x, -feel.speed_for(OUT.y * feel.size.y))
	start_attack("ice_leap")
	_book = "air"
	path = "hit, hit"
	return true


## The first stroke after the pond leap: is it a tap or is it held? Everything else is a row of the list.
func _try_attack() -> void:
	if form != null and form.leads and st == "roll" and _leaps_out():
		return
	if buf[ActInput.ATTACK] > 0 and st == "air" and air.may(self) and stick.y == 0:
		press(ActInput.ATTACK)
		_forget()
		go("gather")
		air.begins(self)
		return
	if st in ["gather", "pencil_wheel", "whirligig", "tongue", "swing"]:
		return
	super()


## The point of his pencil meets them, not his feet: in the step of the first hit he stops with the point just in what he hits, so nothing freezes in the empty air.
func _stops_on_them(before: float) -> void:
	var mine := box()
	var top := INF
	for f: CmbFoe in CmbFoe.all:
		if f.st == "dead":
			continue
		var b := f.box()
		if b.position.x < mine.end.x + REACHES * feel.size.y and b.end.x > mine.position.x - REACHES * feel.size.y and float(b.position.y) >= before - 4.0:
			top = minf(top, b.position.y)
	var there := top + POINT * feel.size.y + 10.0
	if position.y > there and there >= before:
		position.y = there


## While he falls he steers a little, so that the point comes down on somebody and not beside him.
func _aims() -> void:
	var h := float(feel.size.y)
	var by := INF
	for f: CmbFoe in CmbFoe.all:
		if f.st != "dead" and f.box().position.y > position.y - 0.3 * h:
			var d := f.position.x - (position.x + facing * POINT_AHEAD * h)
			if absf(d) < STEERS.x * h and absf(d) < absf(by):
				by = d
	if by != INF:
		var step := clampf(by, -STEERS.y * h, STEERS.y * h)
		var there := Rect2i(int(position.x + step) - size.x / 2, int(position.y) - size.y, size.x, size.y - 24)
		if not ActWorld.solid(there):
			position.x = roundf(position.x + step)


const POINT_AHEAD: float = 0.32            # and so far ahead of him
const STEERS: Vector2 = Vector2(0.60, 0.05)      # from how far, and how much in a step
const POINT: float = 0.045                 # body heights: so far the point of the pencil is over his feet in the full stop
const REACHES: float = 0.25
const DARTS: float = 0.135                 # body heights a step, stretched out behind his pencil


func _answer(results: Array[Dictionary]) -> void:
	super(results)
	if form != null and form.leads:
		form.hits(attack.name if attack != null else "", results)
	if skill.now == "":
		skill.gain(float(SkillBook.book().mana.hit) * results.size())
	if gifts.has("dew") and CmbCounter.current != null:
		var twenty := CmbCounter.current.count / 20
		if twenty > _dew:
			skill.gain(float(gifts.dew))
		_dew = twenty


func _hit_with(r: Rect2i) -> void:
	var usual := attack.damage
	var blow := attack
	if _answers > 0 and gifts.has("answer") or gifts.has("crit") and _luck.randf() < float(gifts.crit):
		blow.damage = roundi(usual * 2.0)
	if hot > 0:
		blow.damage = roundi(blow.damage * HOT)
	if sharp > 0:
		blow.damage = roundi(blow.damage * RemiDodge.TIMES)
	if attack.name == "full_stop" and not connected and vel.y > 0.0:
		_stops_on_them(position.y - vel.y)
	super(r)
	blow.damage = usual


func _do_state() -> void:
	if st == "attack" and attack != null and attack.name == "full_stop" and not on_floor and not connected and t < attack.startup + 30:
		_aims()
	if st == "attack" and attack != null and attack.name == "air_dart" and not on_floor:
		if t <= attack.startup:                    # he hangs for a moment, and then he shoots off
			vel.y *= 0.5
		elif t <= attack.startup + attack.active and not connected:
			vel = Vector2(facing * DARTS * feel.size.y, minf(vel.y, 0.0))
	match st:
		"gather": air.gathers(self)
		"pencil_wheel": air.wheels(self)
		"whirligig": air.hangs(self)
		"tongue": tongue.shoots()
		"swing": tongue.swings()
		"thrown": _flies()
		"beetle": _on_his_back()
		"up": _gets_up()
		"snatched": vel = Vector2.ZERO
		"dodge": dodge.runs()
		_: super()
	skill.runs()
	if st == "dodge" or _turned:               # his picture turns, his numbers do not
		_turned = st == "dodge"
		var skin: Node = get_node_or_null("skin")
		if skin != null:
			skin.set("turned_by", dodge.turns())


## The list steers him also here.
func steers() -> void:
	_steer()


func falls(part: float = 1.0) -> void:
	_fall(part)


func lands(down: float) -> void:
	_land(down)


## Slower in water, and slowly when he only strolls.
func _stand() -> void:
	var usual := feel.run_speed
	if in_water or strolls:
		feel.run_speed *= WADES if in_water else STROLL
	elif _tailwind > 0:
		feel.run_speed *= 1.0 + float(gifts.get("tailwind", 0.0))
	super()
	feel.run_speed = usual


## Sticky feet: first he holds, then he slides.
func _wall() -> void:
	var ahead := box().end.x if wall_side > 0 else box().position.x - 1
	if not ActWorld.solid(Rect2i(ahead, int(position.y - 0.42 * feel.size.y), 1, 1)):      # only his feet touch it: he hops over the edge
		go("air")
		vel = Vector2(wall_side * feel.run_speed * 0.5, -0.045 * feel.size.y)
		return
	var usual := feel.wall_slide
	_grip += 1
	feel.wall_slide = usual * smoothstep(STICKS, STICKS + 20.0, _grip) + 0.001
	super()
	feel.wall_slide = usual


func _sparks() -> void:
	var was := held
	if stick.y <= 0:
		held &= ~ActInput.AIM                   # alone it is the tongue
	super()
	held = was


# --- being hit -------------------------------------------------------------------------------------------------------------------------------------

func take(hit: Dictionary) -> String:
	if st in ["beetle", "up", "snatched"]:
		return "miss"
	var by: Variant = hit.get("from")
	if by is CmbFoe and (by as CmbFoe).has_meta("bite"):                   # a duelist's blow, as hard as was chosen
		hit = hit.duplicate()
		hit["damage"] = maxi(1, roundi(float(hit.get("damage", 1)) * float((by as CmbFoe).get_meta("bite"))))
	if skill.mate != null and is_instance_valid(skill.mate) and st != "guard" and hit.get("kind", "") == "blow" and skill.mate.arts.shields(hit):          # Nerin's coat or her mirror
		hurt.safe = maxi(hurt.safe, 26)
		return "block"
	if skill.arts.bark > 0 and hit.get("kind", "") == "blow":            # bark: it costs him something, and he does not even look up
		var left := maxi(roundi(float(hit.get("damage", 1)) * RemiArts.BARK.y), 1)
		if left < hp:
			hp -= left
			hurt.safe = maxi(hurt.safe, 22)
			SndBox.play("duel_block", self, 0.05)
			_thorns(hit)
			return "block"
	var flew := not on_floor
	var looks := facing
	var got := super(hit)
	if st == "fallen":                         # Mote will wake him where he lies
		return got
	if got == "hit" and hp > 0 and (ActWeight.of(hit.get("weight", 1)) >= THROWN_FROM or flew and ActWeight.of(hit.get("weight", 1)) >= 2) and hit.get("kind", "") != "spikes":
		throws(Vector2(-facing * THROWN.x, -THROWN.y) * feel.size.y / 60.0)
	elif got == "hit" and hp > 0 and not flew:
		var away := -facing
		facing = looks                         # from behind he does not turn round first
		vel = Vector2(away, -1.0) * STEPS_BACK * feel.size.y / 60.0 * clampf(ActWeight.of(hit.get("weight", 1)), 1, 2)
	return got


## Rose's gift for strength: who strikes at his guard or his bark is pricked.
func _thorns(hit: Dictionary) -> void:
	var f: Variant = hit.get("from")
	if gifts.has("thorns") and f is CmbFoe and is_instance_valid(f) and f.st != "dead" and f.duel == null:
		ActBox.strike(ActBox.HERO, (f as CmbFoe).box(), {"name": "thorns", "damage": int(gifts.thorns), "knock": facing * 0.6 * feel.size.y / 60.0, "lifts": 0.0, "pop": 0.0, "stun": 16, "freeze": 0, "weight": 1, "cost": 0.0, "from": self, "dir": facing, "kind": "blow"}, {})


## In the air a repel gives him his pond leap back, and wheel and whirligig with it.
func air_again() -> void:
	super()
	air.rests()


## Thrown through the air, and onto his back like a beetle.
func throws(with: Vector2) -> void:
	go("thrown")
	vel = with
	on_floor = false
	_fresh = true
	hurt.safe = maxi(hurt.safe, LIES + UP + 40)


func _flies() -> void:
	_fall()
	move(vel)
	if wall != 0:
		vel.x = -vel.x * 0.35
	if on_floor and t > 2:
		tell("land", {"weight": 3})
		go("beetle")
		_lies = LIES


func _on_his_back() -> void:
	vel.x = move_toward(vel.x, 0.0, feel.run_speed * 0.06)
	vel.y = 0.0
	move(vel)
	for b: int in buf:
		if buf[b] >= feel.buffer:
			buf[b] = 0
			_lies -= MASH
	_lies -= 1
	if _lies <= 0:
		go("up")


func _gets_up() -> void:
	vel = Vector2.ZERO
	move(vel)
	if t >= UP:
		go("stand")


## The great fish has him, or lets him go.
func snatch(yes: bool) -> void:
	go("snatched" if yes else "air")
	on_floor = false


# --- picture ---------------------------------------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	var s := super()
	if st == "stand" and _spun > 0 and stick.x == 0 and s.clip == "run":           # out of the whirl he comes down first, whatever speed is left
		s.merge({"clip": "spin", "phase": "recovery", "t": 1.0 - float(_spun) / SPUN_STEPS}, true)
	if st in ["gather", "pencil_wheel", "whirligig", "tongue", "swing", "thrown", "beetle", "up", "snatched", "dodge"]:
		s.attack = ""
	match st:
		"gather", "pencil_wheel", "whirligig":
			s.merge({"clip": st, "phase": "loop", "t": 0.0}, true)
			s.merge(air.told(self), true)
		"tongue" when tongue.hook != Vector2.INF: s.merge({"clip": "swing", "phase": "loop", "t": 0.0, "hangs": tongue.towards(), "goes": 0.0, "still": 0.0}, true)      # his snout goes up to the hook
		"tongue": s.merge({"clip": "tongue" if on_floor else "fall", "phase": "active", "t": tongue.part()}, true)
		"swing": s.merge({"clip": "swing", "phase": "loop", "t": 0.0, "hangs": tongue.lean(), "goes": tongue.goes(), "still": tongue.still()}, true)
		"thrown": s.merge({"clip": "launched", "phase": "stun", "t": clampf(t / 24.0, 0.0, 1.0)}, true)
		"beetle": s.merge({"clip": "beetle", "phase": "loop", "t": 0.0}, true)
		"up": s.merge({"clip": "up", "phase": "active", "t": float(t) / UP}, true)
		"dodge": s.merge({"clip": "idle" if dodge.kind == "aside" else "fall", "phase": "loop", "t": 0.0}, true)
		"snatched": s.merge({"clip": "snatched", "phase": "loop", "t": 0.0}, true)
		"wall": s.merge({"clip": "wall_slide", "phase": "loop"}, true)
		"stand":
			if s.clip == "run" and (strolls or in_water):
				s.clip = "wade" if in_water else "walk"
	if form != null and form.shown:
		form.tells(s)
	return s
