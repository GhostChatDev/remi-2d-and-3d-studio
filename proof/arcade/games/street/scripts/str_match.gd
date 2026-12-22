class_name StrMatch
extends Node2D
## One match on the screen: the rules run in FightSim, this shows them. The stage, two fighters, sparks and dust,
## the camera, sounds, the pause at a super, slow motion at the end of a round.
##   StrMatch.make({"ids": ["suna", "bram"], "stage": "market", "cpu": [0, 3], "costumes": [0, 0]}).step(bits_1, bits_2)

signal ended(winner: int)

const PX: float = 0.06                    # px per mm
const SLOW_STEPS: int = 66                # picture steps of slow motion after the last hit
const SLOW: int = 3                       # one step of the rules in so many of the picture
const STAGE_MUSIC: Dictionary = {"market": "fight_1", "quarry": "fight_2", "glass": "blade"}
const DUST: Dictionary = {"market": Color("#8a86b4"), "quarry": Color("#fbe3b8"), "glass": Color("#a08890")}
const SUPER_LOOK: Dictionary = {"suna": Color("#6ec8ff"), "bram": Color("#ffb060"), "juno": Color("#ffe04a"), "vesna": Color("#ff8a3c")}

var sim: FightSim
var ids: Array[String] = []
var costumes: Array[int] = [0, 0]
var cpus: Array[FightCpu] = [null, null]
var stage: StrStage
var hud: StrHud
var practice: StrPractice
var coach: StrCoach                       # lessons and trials: leads through tasks
var bout: NetMatch                        # only online: plays the rules over a line
var calm: bool = false
var over: bool = false
var steps: int = 0                        # of the picture
var slow: int = 0
var cam := Vector2.ZERO
var shown_flash: int = 0                  # steps since a super began, 0 = none
var flash_who: int = 0
var log: Dictionary = {}                  # what happened how often, for tests
var _sheets: Array[SprSheet] = []
var _bodies: Array[Sprite2D] = []
var _paint: Array[ShaderMaterial] = []
var _behind: StrFx
var _front: StrFx
var _light: StrFx
var _shots: StrShots
var _shake: float = 0.0
var _white: float = 0.0
var _hurt: Array[int] = [0, 0]            # steps the body still shines white
var _heat: float = 0.0
var _was: Array[int] = [0, 0]
var _dark: float = 0.0
var _ghosts: Array[Dictionary] = []


static func make(plan: Dictionary) -> StrMatch:
	var m := StrMatch.new()
	m.ids.assign(plan.ids)
	m.costumes.assign(plan.get("costumes", [0, 0]))
	if m.ids[0] == m.ids[1] and m.costumes[0] == m.costumes[1]:
		m.costumes[1] = 1 - mini(m.costumes[0], 1)
	var rules := StrRoster.rules()
	if plan.get("practice", false):
		rules.intro_steps = 0
		rules.round_steps = 0
	rules.rounds_to_win = plan.get("rounds", rules.rounds_to_win)
	rules.round_steps = plan.get("clock", rules.round_steps)
	var number: int = plan.get("seed", 1)
	m.sim = FightSim.new(rules, StrRoster.data(m.ids[0]), StrRoster.data(m.ids[1]), number)
	for who in 2:
		if plan.get("cpu", [0, 0])[who] > 0:
			m.cpus[who] = FightCpu.new(plan.cpu[who], number * 7 + who)
	m.calm = plan.get("calm", false)
	m.stage = StrStage.build(plan.stage)
	m.stage.calm = m.calm
	m._build()
	if plan.get("practice", false):
		m.practice = StrPractice.new(m)
	return m


func _build() -> void:
	add_child(stage)
	_behind = StrFx.make(StrFx.BEHIND)
	add_child(_behind)
	for who in 2:
		_sheets.append(StrArt.sheet(ids[who]))
		var body := Sprite2D.new()
		_paint.append(StrArt.material(ids[who], costumes[who]))
		body.material = _paint[who]
		_bodies.append(body)
		add_child(body)
	_shots = StrShots.new()
	_shots.game = self
	add_child(_shots)
	_light = StrFx.make(StrFx.LIGHT)
	add_child(_light)
	_front = StrFx.make(StrFx.FRONT)
	add_child(_front)
	hud = StrHud.new()
	hud.game = self
	add_child(hud)
	_look(true)


## Place in the picture of a point of the world.
func screen(x: int, y: int) -> Vector2:
	return (Vector2(x * PX, -y * PX) + cam).floor()


func world(x: int, y: int) -> Vector2:
	return Vector2(x * PX, -y * PX)


func step(in_a: int, in_b: int) -> void:
	steps += 1
	slow = maxi(0, slow - 1)
	if slow > 0 and slow % SLOW != 0:
		_look(false)
		return
	var bits: Array[int] = [in_a, in_b]
	for who in 2:
		if cpus[who] != null:
			bits[who] = cpus[who].think(sim, who)
	if coach != null:
		coach.lead(bits)
	elif practice != null:
		bits[1] = practice.dummy(bits[1])
	for who in 2:
		_was[who] = sim.fighters[who].state
	var went_on := true
	if bout != null:                     # my buttons only; every event comes once, also when steps are played again
		bout.tick(in_a)
		went_on = bout.net.stepped
	else:
		sim.step(bits[0], bits[1])
	for event in bout.events if bout != null else sim.events:
		_show(event)
	if went_on:
		_moves()
	if practice != null:
		practice.after(bits)
	if coach != null:
		coach.after()
	hud.step()
	if went_on and sim.phase_id == FightSim.INTRO and sim.phase_t == 8:
		hud.say("FINAL ROUND" if sim.round >= 3 else "ROUND %d" % sim.round, "gold", 62, 3)
		SndBox.play("coin", null, 0.0)
	if went_on and sim.phase_id == FightSim.KO and sim.phase_t == 62:
		_call_winner()
	_look(false)
	if not over and (sim.phase_id == FightSim.OVER if bout == null else bout.ended == "over"):
		over = true
		ended.emit(sim.winner)


func _call_winner() -> void:
	if sim.round_winner < 0:
		hud.say("DRAW", "steel", 80, 3)
		return
	var w := sim.fighters[sim.round_winner]
	if w.hp == w.data.hp:
		hud.say("PERFECT!", "gold", 82, 3)
	else:
		hud.say(name_of(w.who).get_slice(" ", 0).to_upper() + " WINS", "gold", 82, 3)
	SndBox.play("level_up", null, 0.0)


func name_of(who: int) -> String:
	return "Your Shadow" if costumes[who] == 2 else sim.fighters[who].data.name


# ---- what the rules say becomes picture and sound ----

func _show(e: Dictionary) -> void:
	log[e.id] = log.get(e.id, 0) + 1
	var at := world(e.x, e.y)
	var who: int = e.who
	var side := 1.0 if sim.fighters[who].looks_right else -1.0
	match e.id:
		"round":
			hud.say("FIGHT!", "fire", 44, 4)
			SndBox.play("door", null, 0.0)
		"hit", "counter":
			_hit(e, at, side)
		"block":
			_front.add("guard", at, 13, {"turn": side, "size": 9.0 + e.level * 3.0})
			for i in 3 + e.level:
				_front.add("bit", at, 12, {"v": Vector2(-side * _front.one(0.6, 2.6), _front.one(-2.0, 2.0)), "look": "block"})
			_slide_dust(1 - who, e.level)
			SndBox.play("block")
		"armor":
			_front.add("star", at, 12, {"size": 16.0, "look": "clash"})
			_front.add("word", at + Vector2(0, -20), 40, {"text": "ARMOR", "color": Color("#c8ffd8")})
			SndBox.play("block", null, 0.2)
		"throw":
			SndBox.play("throw")
			_front.add("ring", at + Vector2(0, -60), 14, {"size": 26.0, "color": Color("#ffe8b0")})
		"tech":
			_front.add("star", at + Vector2(side * 14, -62), 14, {"size": 20.0, "look": "clash"})
			_front.add("word", at + Vector2(side * 14, -96), 46, {"text": "BREAK", "color": Color("#c8ffd8")})
			SndBox.play("clash" if SndBox.has("clash") else "block", null, 0.1)
		"clash":
			_front.add("star", at, 16, {"size": 22.0, "look": "clash"})
			_light.add("glow", at, 14, {"size": 30.0, "color": Color("#8affc0")})
			SndBox.play("blast", null, 0.2)
		"whiff":
			SndBox.play("whoosh" if e.level < 3 else "slash", null, 0.12)
		"land":
			_dust(at, 5 if e.level > 1 else 3, 1.4)
			if e.level > 1:
				shake(2.0)
				SndBox.play("hit_light", null, 0.2)
			else:
				SndBox.play("step")
		"bound", "wall":
			_dust(at, 8, 2.2)
			shake(4.0)
			SndBox.play("hit_heavy")
		"shot":
			_light.add("glow", at, 16, {"size": 26.0, "color": SUPER_LOOK[ids[who]]})
			SndBox.play("shot")
		"super":
			_super(who)
		"glow":
			_light.add("glow", at + Vector2(0, -60), 40, {"size": 60.0, "color": Color("#ffb84a")})
			_front.add("ring", at + Vector2(0, -60), 26, {"size": 54.0, "color": Color("#ffcf4a")})
			SndBox.play("heal")
		"glow_end":
			for i in 5:
				_behind.add("puff", at + Vector2(_behind.one(-8, 8), -60), 26, {"v": Vector2(0, -0.6), "size": 5.0, "color": Color("#8a80a0")})
		"mark":
			_light.add("glow", at, 22, {"size": 22.0, "color": Color("#ffcf4a")})
		"ko":
			slow = SLOW_STEPS
			_white = 1.0
			shake(9.0)
			_heat = 1.0
			hud.say("K.O.", "fire", 70, 4)
			SndBox.play("ko", null, 0.0)
			SndBox.duck(-12.0, 1.6)
		"time":
			hud.say("TIME", "ice", 60, 4)
			SndBox.play("warn", null, 0.0)


func _hit(e: Dictionary, at: Vector2, side: float) -> void:
	var strong: int = e.level
	var counter: bool = e.id == "counter"
	var look := "counter" if counter else "heavy" if strong >= 3 else "hit"
	_front.add("star", at, 9 + strong * 2, {"size": 9.0 + strong * 6.0, "look": look, "turn": _front.one(0, 1)})
	_light.add("glow", at, 8 + strong * 2, {"size": 14.0 + strong * 9.0, "color": Color("#ff9a4a")})
	for i in 3 + strong * 3:
		_front.add("bit", at, 12 + strong * 3, {"v": Vector2(side * _front.one(0.5, 1.6 + strong), _front.one(-1.6 - strong * 0.5, 1.4)), "g": 0.12, "look": look, "size": float(strong)})
	if strong >= 3:
		_front.add("ring", at, 14, {"size": 20.0 + strong * 6.0, "color": Color("#fff2c0")})
		shake(strong * 1.3)
	_hurt[1 - e.who] = 3
	_heat = minf(1.0, _heat + 0.12 * strong + (0.1 if e.combo > 2 else 0.0))
	_slide_dust(1 - e.who, strong)
	hud.hit(e)
	SndBox.play(["hit_light", "hit_light", "hit_mid", "hit_heavy", "blast"][strong])
	if counter:
		SndBox.play("catch", null, 0.0)
	if strong >= 4:
		SndBox.duck(-8.0, 0.6)


func _super(who: int) -> void:
	shown_flash = 1
	flash_who = who
	_dark = 0.0
	hud.cut_in(who)
	var b := sim.fighters[who]
	var hand := world(b.x, b.y + 1100)
	_light.add("glow", hand, 40, {"size": 46.0, "color": SUPER_LOOK[ids[who]]})
	_front.add("ring", hand, 30, {"size": 70.0, "color": SUPER_LOOK[ids[who]]})
	for i in 22:
		var a := TAU * i / 22.0
		var far := Vector2(cos(a), sin(a)) * _light.one(40, 80)
		_light.add("bit", hand + far, 24, {"v": -far / 26.0, "size": 3.0})
	_heat = 1.0
	SndBox.play("warn", null, 0.0)
	SndBox.play("charge" if SndBox.has("charge") else "door", null, 0.0)
	SndBox.duck(-10.0, 1.0)


func shake(px: float) -> void:
	if not calm:
		_shake = maxf(_shake, px)


func _dust(at: Vector2, many: int, wide: float) -> void:
	for i in many:
		var v := (i / maxf(1.0, many - 1.0) - 0.5) * 2.0 * wide
		_behind.add("puff", at + Vector2(v * 4.0, -1), 22 + i % 3 * 4, {"v": Vector2(v * 0.55, -0.22), "size": 4.0 + i % 3 * 1.5, "color": DUST[stage.id]})


func _slide_dust(who: int, strong: int) -> void:
	var b := sim.fighters[who]
	if b.y == 0:
		var away := -1.0 if b.looks_right else 1.0
		for i in 1 + strong:
			_behind.add("puff", world(b.x, 0) + Vector2(_behind.one(-5, 5), -1), 18 + i * 3, {"v": Vector2(-away * _behind.one(0.1, 0.7), -0.15), "size": 3.0 + strong, "color": DUST[stage.id]})


## Dust and light that follow from what a fighter does, not from an event.
func _moves() -> void:
	for who in 2:
		var b := sim.fighters[who]
		var ahead := 1.0 if b.looks_right else -1.0
		var now := b.state
		if now != _was[who]:
			if now == FightBody.State.DASH or now == FightBody.State.BACKDASH:
				_dust(world(b.x, 0), 4, 1.2)
				SndBox.play("dash")
			elif now == FightBody.State.AIR and _was[who] == FightBody.State.PREJUMP:
				_dust(world(b.x, 0), 4, 1.6)
				SndBox.play("jump")
			elif now == FightBody.State.LAND:
				_dust(world(b.x, 0), 3, 1.2)
				SndBox.play("step")
			elif now == FightBody.State.ATTACK and _was[who] in [FightBody.State.GETUP, FightBody.State.BLOCK, FightBody.State.HIT] and b.move().kind in [FightMove.Kind.SPECIAL, FightMove.Kind.SUPER, FightMove.Kind.GETUP]:
				hud.word(who, "REVERSAL", Color("#c8ffd8"))
		if now != FightBody.State.ATTACK or b.pause > 0:
			continue
		var m := b.move()
		if m.kind == FightMove.Kind.SUPER and sim.flash == 0:
			_super_picture(who, b, m, ahead)
		if m.kind in [FightMove.Kind.SPECIAL, FightMove.Kind.SUPER] and m.shot_speed == 0 and b.t % 3 == 0 and b.t < m.startup + m.active + 6 and b.t > 2:
			var v := b.view()
			_ghosts.append({"who": who, "at": world(b.x, b.y), "v": v, "flip": not b.looks_right, "life": 11})
		if m.go.size() > 0 and b.y == 0 and b.t % 5 == 1 and b.t < m.startup + m.active:
			_behind.add("puff", world(b.x, 0) + Vector2(-ahead * 8, -1), 18, {"v": Vector2(-ahead * 0.3, -0.2), "size": 4.0, "color": DUST[stage.id]})


## Each super in its own things: paper, rocks, wind, glowing glass.
func _super_picture(who: int, b: FightBody, m: FightMove, ahead: float) -> void:
	if b.t < m.startup - 2 or b.t > m.startup + m.active + 14:
		return
	var from := world(b.x, b.y)
	var reach := m.far * PX
	match ids[who]:
		"suna":
			for i in 3:
				_front.add("leaf", from + Vector2(ahead * _front.one(-30, reach), _front.one(-120, -10)), 34, {"v": Vector2(ahead * _front.one(1.5, 5.0), _front.one(-1.2, 0.6)), "turn": _front.one(0, 6), "color": [Color("#ff5a4a"), Color("#fff2d0"), Color("#6ec8ff"), Color("#ffcf4a")][_front._rng.randi() % 4]})
		"bram":
			if b.t % 3 == 0:
				shake(4.0)
			for i in 2:
				_front.add("bit", from + Vector2(ahead * _front.one(10, reach), -2), 30, {"v": Vector2(ahead * _front.one(-0.5, 2.0), _front.one(-6.0, -2.5)), "g": 0.32, "look": "heavy", "size": 4.0})
				_behind.add("puff", from + Vector2(ahead * _front.one(0, reach + 20), -4), 30, {"v": Vector2(0, -0.7), "size": 11.0, "color": DUST[stage.id]})
		"juno":
			for i in 3:
				_light.add("bit", from + Vector2(ahead * _front.one(-50, reach), _front.one(-105, -8)), 9, {"v": Vector2(ahead * _front.one(7, 13), 0), "size": 3.0})
		"vesna":
			for i in 3:
				var p := from + Vector2(ahead * _front.one(20, reach), _front.one(-90, -10))
				_light.add("glow", p, 20, {"v": Vector2(ahead * 0.8, -1.4), "size": _front.one(8, 20), "color": Color("#ff7a2c")})
				_front.add("bit", p, 22, {"v": Vector2(ahead * _front.one(0, 2), _front.one(-3, -0.5)), "look": "heavy", "g": 0.05, "size": 3.0})


# ---- the picture ----

func _look(at_once: bool) -> void:
	var a := sim.fighters[0]
	var b := sim.fighters[1]
	var want := Vector2((a.x + b.x) * 0.5 * PX, maxf(a.y, b.y) * PX * 0.22)
	var now := Vector2(240.0 - cam.x, cam.y - StrStage.FEET)
	now = want if at_once else now.lerp(want, 0.22)
	_shake = 0.0 if _shake < 0.4 else _shake * 0.86
	var off := Vector2(sin(steps * 2.3), cos(steps * 1.9)) * _shake
	stage.dark = _dark * 0.8
	stage.live(steps, _heat)
	stage.look(now.x + off.x, now.y + off.y)
	cam = Vector2(240.0 - clampf(now.x, -StrStage.RANGE, StrStage.RANGE), StrStage.FEET + clampf(now.y, 0.0, StrStage.SPARE))
	var shaken := (cam + Vector2(-off.x, off.y)).round()
	_heat = maxf(0.0, _heat - 0.004)
	_white = maxf(0.0, _white - 0.09)
	if shown_flash > 0:
		shown_flash += 1
		_dark = minf(1.0, _dark + 0.2) if sim.flash > 0 else maxf(0.0, _dark - 0.035)
		if sim.flash == 0 and _dark <= 0.0:
			shown_flash = 0
	for who in 2:
		_body(who, shaken)
	# who strikes stands before the other one
	var first := 1 if b.state in [FightBody.State.ATTACK, FightBody.State.HOLD] and a.state not in [FightBody.State.ATTACK, FightBody.State.HOLD] else 0
	_bodies[first].z_index = 0
	move_child(_bodies[1 - first], _behind.get_index() + 1)
	move_child(_bodies[first], _bodies[1 - first].get_index() + 1 if _bodies[1 - first].get_index() < _bodies[first].get_index() else _bodies[1 - first].get_index())
	for g in _ghosts:
		g.life -= 1
	_ghosts = _ghosts.filter(func(g: Dictionary) -> bool: return g.life > 0)
	var still: bool = sim.flash > 0
	for fx: StrFx in [_behind, _front, _light]:
		if still and fx == _behind:
			fx.cam = shaken
			fx.queue_redraw()
		else:
			fx.step(shaken)
	_shots.queue_redraw()
	hud.queue_redraw()
	queue_redraw()


func _body(who: int, at: Vector2) -> void:
	var b := sim.fighters[who]
	var v := b.view()
	if sim.phase_id == FightSim.INTRO and sim.round == 1 and sim.phase_t < 60:
		v = {"clip": "win", "phase": "loop", "t": sim.phase_t * 16}
	elif sim.phase_id >= FightSim.KO and sim.phase_t < 50 and b.cheers:
		v = {"clip": "guard_idle", "phase": "loop", "t": sim.phase_t * 16 % 1000}
	var place := world(b.x, b.y) + at
	if b.pause > 0 and b.is_stunned() and not calm:          # who is hit trembles, who hits stands still
		place.x += (2.0 if b.pause > 8 else 1.0) * (1.0 if b.pause / 2 % 2 == 0 else -1.0)
	_sheets[who].show_on(_bodies[who], v.clip, v.phase, v.t / 1000.0, not b.looks_right)
	_bodies[who].position = place.floor()
	_hurt[who] = maxi(0, _hurt[who] - 1)
	_paint[who].set_shader_parameter("flash", 0.75 if _hurt[who] > 0 and not calm else 0.0)
	_bodies[who].self_modulate = Color(0.45, 0.4, 0.6) if sim.flash > 0 and who != flash_who else Color.WHITE


## Shadows and after-images; called by the node behind the bodies.
func draw_under(on: CanvasItem, at: Vector2) -> void:
	for who in 2:
		var b := sim.fighters[who]
		var feet := (world(b.x, 0) + at).floor()
		var size := clampf(1.0 - b.y / 3200.0, 0.45, 1.0) * (1.35 if b.state in [FightBody.State.DOWN, FightBody.State.LAUNCHED] else 1.0) * (1.2 if ids[who] == "bram" else 1.0)
		for row in range(-4, 5):
			var half := roundf(24.0 * size * sqrt(1.0 - row * row / 20.0))
			on.draw_rect(Rect2(feet.x - half, feet.y + row, half * 2, 1), Color(0.03, 0.01, 0.08, 0.5))
	for g in _ghosts:
		_sheets[g.who].draw(on, g.v.clip, g.v.phase, g.v.t / 1000.0, g.at + at, g.flip, Color(SUPER_LOOK[ids[g.who]] * 1.3, 0.055 * g.life))


func white() -> float:
	return 0.0 if calm else _white
