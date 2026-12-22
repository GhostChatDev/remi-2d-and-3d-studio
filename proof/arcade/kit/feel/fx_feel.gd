class_name FxFeel
extends Node2D
## All of the feel for a hero, with one line in its _init() or wherever it is made:
##   FxFeel.wear(hero, FxStyle.from({...}))
## It listens to the hero's signal moved(what, how) and reads look_points() (see "Events" and "Points" in CONTRACT.md); it changes nothing in the rules.
## Switches for tests, settings and taste:  FxFeel.off("ghost")   FxFeel.on("ghost")      less or more of it: "amount" in FxStyle.
## ActJuice.calm ("less motion") is obeyed: CALM says what is left of each layer.

## trail: light of the blade.
const LAYERS: Array[String] = ["trail"]
const CALM: Dictionary = {}            # layer -> what is left of it with less motion; not named: all
const BODY: float = 60.0               # px of the body for which all numbers of this kit are written

static var _off: Dictionary = {}

var hero: ActBody
var style: FxStyle
var tall: float = 1.0                  # times BODY
var at: Dictionary = {}                # look_points() of this step, with a guess for what is missing
var trail := FxTrail.new()
var _back: Array[Node2D] = []          # they hang on the hero and draw in the world, behind him


static func wear(who: ActBody, look: FxStyle = FxStyle.new()) -> FxFeel:
	var f := FxFeel.new()
	f.hero = who
	f.style = look
	f.tall = who.size.y / BODY
	f._dress()
	who.add_child(f)
	return f


static func off(layer: String) -> void:
	if _named(layer):
		_off[layer] = true


static func on(layer: String) -> void:
	if _named(layer):
		_off.erase(layer)


static func _named(layer: String) -> bool:
	if not layer in LAYERS:
		push_error("FxFeel: there is no layer '%s', only %s" % [layer, ", ".join(LAYERS)])
	return layer in LAYERS


## How much of a layer there is now: 0 nothing, 1 as usual.
func much(layer: String) -> float:
	return 0.0 if _off.has(layer) else float(style.amount.get(layer, 1.0)) * (float(CALM.get(layer, 1.0)) if ActJuice.calm else 1.0)


func _init() -> void:
	top_level = true                   # drawn in the world, before everybody, not blinking with him
	z_index = 40
	process_physics_priority = 85      # after the actors, before shake and camera


func _dress() -> void:
	trail.colours = style.blade
	_behind(trail)
	if hero.has_signal("moved"):
		hero.connect("moved", heard)
	else:
		push_warning("FxFeel: the hero has no signal moved(what, how), so nothing is felt")


func _behind(n: Node2D) -> void:
	n.show_behind_parent = true
	hero.add_child(n)
	_back.append(n)


func _physics_process(_delta: float) -> void:
	at = points()
	for n in _back:
		n.global_transform = Transform2D.IDENTITY
	if ActStep.running():
		_light()


## Where things are, in world px. An actor that does not say it gets a guess from its box, so that everything works a little at once.
func points() -> Dictionary:
	var p: Dictionary = hero.call("look_points") if hero.has_method("look_points") else {}
	var feet := hero.drawn_at()
	var h := float(hero.size.y)
	var ahead := Vector2(hero.facing, 0)
	return {"feet": feet, "neck": feet + ahead * h * -0.05 - Vector2(0, h * 0.85), "hip": feet - Vector2(0, h * 0.48), "head": feet - Vector2(0, h * 0.97),
		"foot_l": feet - ahead * h * 0.1, "foot_r": feet + ahead * h * 0.1, "base": p.get("hand", feet - Vector2(0, h * 0.6))}.merged(p, true)


func heard(what: String, how: Dictionary) -> void:
	match what:
		"swing": _swing(how)


func _swing(how: Dictionary) -> void:
	trail.over = style.way.get(how.get("move", ""), "")
	if much("trail") > 0.0:
		trail.begin(how.get("weight", 1))


func _light() -> void:
	trail.ground = hero.position.y if hero.on_floor else INF
	if at.has("tip"):
		trail.step(at.base, at.tip, hero.state().phase == "active")
	else:
		trail.forget()
