class_name GameHero
extends ActHero
## The hero. Moves and fights by GameData (rules: kit/action), looks like hero_body.gd baked into art/hero. Everything one sees and hears of it is one
## line each: skin, feel, sound, music. They listen to what the hero tells (signal moved) and never change a rule. A rule of your own goes in here.
##
## His own rule: the last moment pays. A blow turned away (guard tapped just before it lands: ActFeel.parry steps), or dashed through while it is there,
## gives him an EDGE: his next blow hits harder, and the time goes slowly for a moment. Numbers: GameData.EDGE.

var there: bool = false               # has reached the goal: nothing hurts any more
var edge: int = 0                     ## steps in which his next blow hits harder
var _gold := Node2D.new()             # a line of gold round him while he has the edge
var _ring: int = 0                    # steps that one still sees how he turned the blow away
var _slipped: bool = false            # this dash went through a blow already
var _there_for: int = 0


func _init() -> void:
	super()
	set_feel(GameData.feel())
	SprSkin.wear(self, SprSheet.open("res://art/hero"))
	FxFeel.wear(self, FxStyle.from(GameData.FEEL))         # light of the blade, sparks, dust, after-images, squash, camera
	SndLayers.listen(self)                                 # steps, jumps, blows, landings
	SndBand.listen(self)                                   # the music rises with the fight
	parried.connect(_turned)
	_gold.show_behind_parent = true
	_gold.material = ShaderMaterial.new()
	(_gold.material as ShaderMaterial).shader = preload("res://kit/feel/fx_flat.gdshader")
	(_gold.material as ShaderMaterial).set_shader_parameter("rows", 1.0)
	_gold.draw.connect(_draw_gold)
	add_child(_gold)


func take(hit: Dictionary) -> String:
	if there:
		return "miss"
	var before := st
	var answer := super(hit)
	if answer == "miss" and before == "dash" and hit.get("kind", "") != "spikes" and not _slipped:
		_slipped = true
		_gain(18, 0.45)
		tell("slip", {"at": hit.get("at", middle())})
	return answer


func _turned(from: Node) -> void:
	_ring = 14
	hurt.safe = 0                          # nothing happened to him: he does not flicker
	_gain(10, 0.5)
	var where := middle() + Vector2(facing * size.x, -size.y * 0.1)
	var feel_ := FxFeel.of(self)
	if feel_ != null:                      # metal on metal: as great a star as a heavy blow has
		feel_.contact.strike(where, Vector2(-facing, -0.5).normalized(), 3, feel_.style.guard, feel_.much("star"), feel_.much("spark"))
	tell("hit", {"move": "turned", "weight": 3, "at": middle() + Vector2(facing * size.x, -size.y * 0.1), "push": Vector2(facing, -0.3).normalized(), "result": "parry", "other": from, "combo": 1})


func _gain(steps_: int, slowly: float) -> void:
	edge = GameData.EDGE.steps
	ActStep.slow(steps_, slowly)


## The blow after it: once, and one weight heavier.
func start_attack(attack_name: String) -> void:
	super(attack_name)
	if edge > 0:
		edge = 0
		attack = attack.duplicate() as ActAttack
		attack.damage = ceili(attack.damage * GameData.EDGE.damage)
		attack.weight = mini(attack.felt() + 1, ActWeight.FINISHER)


func _step() -> void:
	edge = maxi(edge - 1, 0)
	_ring = maxi(_ring - 1, 0)
	_there_for = _there_for + 1 if there and on_floor else 0
	if st != "dash":
		_slipped = false
	super()


func state() -> Dictionary:
	var s := super()
	if there and on_floor and shows("lift_light"):
		var up := _there_for < 48
		s.merge({"clip": "lift_light" if up else "in_light", "phase": "active" if up else "loop", "t": _there_for / 48.0 if up else round_at("in_light", steps, 90.0)}, true)
	elif st == "parry" and shows("turn_away"):
		s.merge({"clip": "turn_away", "phase": "active" if t < feel.parry else "recovery", "t": clampf(t / float(feel.parry) if t < feel.parry else (t - feel.parry) / float(feel.parry_recovery), 0.0, 1.0)}, true)
	elif _ring > 0 and st == "stand" and stick.x == 0 and shows("turned"):
		s.merge({"clip": "turned", "phase": "active", "t": 1.0 - _ring / 14.0}, true)
	return s


## Also while the time stands still: his picture trembles on then.
func _process(_delta: float) -> void:
	_gold.queue_redraw()


func _draw_gold() -> void:
	if edge <= 0 or not skin is SprSkin:
		return
	var s: Dictionary = (skin as SprSkin).shown
	_gold.draw_set_transform_matrix((skin as SprSkin).transform)        # as he is pressed and pushed
	for off: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		(skin as SprSkin).sheet.draw(_gold, s.clip, s.phase, s.t, off, s.facing < 0, GameData.COLOURS.goal)
