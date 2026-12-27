class_name GameHero
extends ActHero
## The hero. Moves and fights by GameData (rules: kit/action), looks like hero_body.gd baked into art/hero. Everything one sees and hears of it is one
## line each: skin, feel, sound, music. They listen to what the hero tells (signal moved) and never change a rule. A rule of your own goes in here.
##
## His own rule: the last moment pays. A blow turned away (guard tapped just before it lands: ActFeel.parry steps), or dashed through while it is there,
## gives him an EDGE: his next blow hits harder, and the time goes slowly for a moment. Numbers: GameData.EDGE.

var arm: GameArm                      # what he holds
var there: bool = false               # has reached the goal: nothing hurts any more
var edge: int = 0                     ## steps in which his next blow hits harder
var _gold := Node2D.new()             # a line of gold round him while he has the edge
var _ring: int = 0                    # steps that one still sees how he turned the blow away
var _slipped: bool = false            # this dash went through a blow already
var _past: Node2D = null              # whose blow it was
var _braked: int = -1                 # steps since he turned round to it, in the dash still
var _framed: int = 0                  # steps in which the picture still holds him and the one he slipped past
var _golden: bool = false             # the blow that spends the edge
var _down_for: int = 0
var _slides: float = 0.0              # px that a blow still pushes him to where it lands
var _calls: int = 0                   # steps in which the name of his own blow stands over him
var _says := Node2D.new()
var _there_for: int = 0               # steps in which he has stood in the light


func _init() -> void:
	super()
	set_feel(GameData.feel())
	SprSkin.wear(self, SprSheet.open("res://art/hero"))
	arm = GameArm.give(self, GameData.WEAPON)              # what he holds: game/arms.json
	FxFeel.wear(self, FxStyle.from(GameData.FEEL))         # light of the blade, sparks, dust, after-images, squash, camera
	SndLayers.listen(self, GameArmory.SOUNDS.get(GameData.WEAPON, {}))                                 # steps, jumps, blows, landings
	SndBand.listen(self)                                   # the music rises with the fight
	parried.connect(_turned)
	_gold.show_behind_parent = true
	_gold.material = ShaderMaterial.new()
	(_gold.material as ShaderMaterial).shader = preload("res://kit/feel/fx_flat.gdshader")
	(_gold.material as ShaderMaterial).set_shader_parameter("rows", 1.0)
	_gold.draw.connect(_draw_gold)
	add_child(_gold)
	_says.z_index = 30
	_says.draw.connect(_draw_call)
	add_child(_says)


## The tip is that of what he holds: the light of the blade ends there.
func look_points() -> Dictionary:
	var p := super()
	if p.has("tip") and arm != null and arm.reach() > 0.0:
		p.tip = arm.tip()
	return p


## His weapon has a pace, a reach and a row of blows of its own: armory.gd.
func set_feel(f: ActFeel) -> void:
	GameArmory.fit(f, GameData.WEAPON)
	super(f)


func look_points_bare() -> Dictionary:
	return super.look_points()


func show_picture() -> void:
	super()
	if arm != null:
		arm.follow()


func take(hit: Dictionary) -> String:
	if there:
		return "miss"
	var before := st
	var answer := super(hit)
	if answer == "miss" and before == "dash" and hit.get("kind", "") != "spikes" and not _slipped:
		_slipped = true
		_past = hit.get("from") as Node2D if is_instance_valid(hit.get("from")) else null
		if _past != null and _past.has_method("passed_by"):
			_past.call("passed_by")
		ActStep.freeze(4)
		_gain(22, 0.45)
		tell("slip", {"at": hit.get("at", middle())})
	if answer == "hit":
		_to_the_blow(hit)
	if answer == "hit" and hp <= 0:              # the last one: the world holds its breath, and he flies clear of whoever it was
		var side := int(hit.get("dir", -facing))
		vel = Vector2(side * size.x * 0.24, -size.y * 0.075)
		_flash = 12
		ActStep.freeze(16)
		ActStep.slow(34, 0.45)
	return answer


## Whoever is struck is where the head of the hammer lands, not in the arms of the one who swings it.
func _to_the_blow(hit: Dictionary) -> void:
	var from := hit.get("from") as Node2D if is_instance_valid(hit.get("from")) else null
	if from == null or hit.get("kind", "") in ["shot", "touch"]:
		return
	var side := int(hit.get("dir", -facing))
	var lacks := size.y * 0.92 - (position.x - from.position.x) * side
	if lacks > 0.0:
		_slides = side * minf(lacks, size.y * 0.6)


## He is pushed there in some steps, also while the world holds its breath. In one he would leap.
func _physics_process(delta: float) -> void:
	super(delta)
	if _slides != 0.0:
		var now := clampf(_slides, -6.0, 6.0)
		_slides = move_toward(_slides, 0.0, 6.0)
		move(Vector2(now, 0.0))


func _turned(from: Node) -> void:
	_ring = 18
	vel.x = -facing * size.x * 0.2         # it pushes him back a little
	hurt.safe = 0                          # nothing happened to him: he does not flicker
	_gain(10, 0.5)
	var where := position + Vector2(facing * size.x * 0.95, -size.y * 1.05)      # where hammer and blade meet
	var feel_ := FxFeel.of(self)
	if feel_ != null:                      # metal on metal: as great a star as a heavy blow has
		feel_.contact.strike(where, Vector2(facing, -0.6).normalized(), 4, feel_.style.guard, feel_.much("star"), feel_.much("spark"))
	tell("hit", {"move": "turned", "weight": 3, "at": where, "push": Vector2(facing, -0.3).normalized(), "result": "parry", "other": from, "combo": 1})


func _gain(steps_: int, slowly: float) -> void:
	edge = GameData.EDGE.steps
	ActStep.slow(steps_, slowly)


## The blow after it: once, and one weight heavier.
func start_attack(attack_name: String) -> void:
	super(attack_name)
	if attack_name == "sign":
		_calls = 54
		ActJuice.burst(position + Vector2(0, -size.y * 0.5), 8, FxStyle.ramp(GameArmory.style(arm.id).get("light", GameData.FEEL.blade))[3])
		ActStep.slow(8, 0.6)
	_golden = edge > 0
	if edge > 0:
		edge = 0
		attack = attack.duplicate() as ActAttack
		attack.freeze = ActWeight.freeze(mini(attack.felt() + 1, ActWeight.FINISHER)) + 3
		attack.damage = ceili(attack.damage * GameData.EDGE.damage)
		attack.weight = mini(attack.felt() + 1, ActWeight.FINISHER)
		if on_floor and attack_name in feel.chain:         # with both hands from above, and it throws whoever it hits
			attack.clip = "sword_3"
			attack.knock = maxf(attack.knock, GameData.EDGE.knock)
			attack.launch = maxf(attack.launch, GameData.EDGE.launch)


func _step() -> void:
	edge = maxi(edge - 1, 0)
	_ring = maxi(_ring - 1, 0)
	_calls = maxi(_calls - 1, 0)
	_says.queue_redraw()
	_there_for = _there_for + 1 if there and on_floor else 0
	_golden = _golden and st == "attack"
	_down_for = _down_for + 1 if st == "dead" else 0
	var before := st
	super()
	_brake(before)
	_frame_both()
	if there and on_floor:                                     # beside the flame, never before it
		var room := get_parent() as GameRoom
		var place := room.goal.x + (1.0 if position.x >= room.goal.x else -1.0) * size.x * 1.1
		move(Vector2(clampf(place - position.x, -2.0, 2.0), 0.0))
	var feels := FxFeel.of(self)
	if feels != null:
		var light: Array = GameArmory.style(arm.id).get("light", [])
		feels.trail.colours = FxStyle.ramp(GameData.EDGE.light if _golden else light) if _golden or not light.is_empty() else feels.style.blade
	if st == "attack" and attack.name == "sign":
		_sign()
	if st == "attack" and on_floor and t == attack.startup + 1 and GameArmory.style(arm.id).get("ground", false) and attack.clip in ["sword_3", "sword_2"]:
		_heavy_head()


## His own blow: its name over his head, light on him while he winds up, and what it sends off.
func _sign() -> void:
	var sign: Dictionary = GameArmory.SIGNS[arm.id]
	if t == attack.startup + 1 and sign.has("wave"):
		GameWave.send(self, sign.wave)


## It comes down: the floor shakes, dust goes off to both sides, and light runs over the stones.
func _heavy_head() -> void:
	var where := Vector2(position.x + facing * arm.reach() * 0.9, position.y)
	for side: float in [-1.0, 1.0]:
		for far: float in [6.0, 22.0, 40.0]:
			ActJuice.dust(where + Vector2(side * far, 0.0), side)
	ActJuice.shake(0.3)


## While he slips past somebody and strikes back, the picture holds both.
func _frame_both() -> void:
	var camera := ActWorld.camera as ActCamera
	if camera == null:
		return
	if _slipped and is_instance_valid(_past):
		camera.compose((position + _past.position) * 0.5, Vector2(0.5, 0.72), 10)
		_framed = 34
	elif _framed > 0:
		_framed -= 1
		if _framed == 0:
			camera.let_go(24)


## Past the blow he turns round while he still slides: whoever struck stands before his blade.
func _brake(before: String) -> void:
	if st == "dash" and _slipped:
		if _braked >= 0:
			_braked += 1
		elif is_instance_valid(_past) and (position.x - _past.position.x) * dash_dir > size.x * 1.6 and t >= 9 and stick.x != dash_dir:
			_braked = 0
			dash_len = mini(dash_len, t + 9)       # no further than he has to
		return
	if before == "dash" and _braked >= 0 and st in ["stand", "attack"]:
		facing = -dash_dir
	if st != "dash":
		_slipped = false
		_braked = -1


func state() -> Dictionary:
	var s := super()
	if _braked >= 0 and st == "dash" and shows("slip_past"):
		s.merge({"clip": "slip_past", "phase": "active", "t": minf(_braked / 11.0, 1.0), "facing": -dash_dir}, true)
	elif st == "dead" and shows("flung_down"):
		s.merge({"clip": "flung_down", "phase": "stun", "t": minf(_down_for / 84.0, 1.0)}, true)
	elif there and on_floor and shows("lift_light"):
		var up := _there_for < 48
		s.merge({"clip": "lift_light" if up else "in_light", "phase": "active" if up else "loop", "t": _there_for / 48.0 if up else round_at("in_light", steps, 90.0)}, true)
	elif st == "attack" and attack.name == "sign" and arm.id == "twins" and s.phase == "active":      # five cuts, each a picture of its own
		var part: float = float(s.t) * 5.0
		s.merge({"clip": ["flick_1", "flick_2", "mow", "flick_2", "flick_1"][mini(int(part), 4)], "t": fmod(part, 1.0)}, true)
	elif st == "parry" and shows("turn_away"):
		s.merge({"clip": "turn_away", "phase": "active" if t < feel.parry else "recovery", "t": clampf(t / float(feel.parry) if t < feel.parry else (t - feel.parry) / float(feel.parry_recovery), 0.0, 1.0)}, true)
	elif _ring > 0 and st == "stand" and stick.x == 0 and shows("turned"):
		s.merge({"clip": "turned", "phase": "active", "t": 1.0 - _ring / 18.0}, true)
	if get("glad") == true and (s.clip in ["idle", "land"] or _there_for > 66) and shows("cheer"):      # in Remi Studio he can dance: when the light is his
		s.merge({"clip": "cheer", "phase": "loop", "t": round_at("cheer", steps, 100.0)}, true)
	return s


## Also while the time stands still: his picture trembles on then.
func _process(_delta: float) -> void:
	_gold.queue_redraw()


func _draw_gold() -> void:
	if not skin is SprSkin:
		return
	if edge <= 0 and not _golden:
		return
	var s: Dictionary = (skin as SprSkin).shown
	_gold.draw_set_transform_matrix((skin as SprSkin).transform)        # as he is pressed and pushed
	for off: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		(skin as SprSkin).sheet.draw(_gold, s.clip, s.phase, s.t, off, s.facing < 0, GameData.COLOURS.goal)


func _draw_call() -> void:
	if _calls > 0:
		var light: PackedColorArray = FxStyle.ramp(GameArmory.style(arm.id).get("light", GameData.FEEL.blade))
		_says.scale = Vector2(2, 2)
		ActText.write(_says, Vector2(0, roundf((-size.y * 1.72 - minf(54 - _calls, 8)) * 0.5)), GameArmory.SIGNS[arm.id].call, light[4] if _calls > 46 else light[3], true)
