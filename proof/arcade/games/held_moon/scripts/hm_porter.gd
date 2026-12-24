class_name HmPorter
extends ActFoe
## A bearer: a stone porter that carries an arch until it is called. It steps out of its niche, and only the twelfth blow breaks it.

const DATA: Dictionary = {"hp": 1, "damage": 1, "touch": false, "size": Vector2i(14, 28), "speed": 0.55, "sight": 30, "sight_y": 40, "near": 24, "rest": 44, "juggle": 9, "bounce": 0.35, "material": "stone",
	"pattern": {"type": "strike", "warn": 40, "active": 6, "lunge": 0.5, "recover": 40, "weight": "heavy", "box": Rect2i(0, -20, 30, 20)}}
const EMBER: Array = [Color("#8a2b2c"), Color("#e06a2e"), Color("#ffb94a"), Color("#fff1a6")]     # the cord of light that holds it together
const REACH: Vector2 = Vector2(850, 1105)        # px: it never goes farther from under the moon, so that the moon can stand behind it
const ASLEEP := Color(0.42, 0.5, 0.62)
const BESIDE: float = 72.0              # px from her that it comes down at least: its stone and her blade need the room
const WAKE: int = 45                   # steps from the first tremble to the step down

signal woken(at: Vector2)              # it has landed

var call_in: int = 0                   # steps until it stirs
var niches: HmNiches
var niche: int = -1                    # where it stands; -1: it comes down out of the dark above


static func out_of(where: HmNiches, niche_: int, x: float, after: int) -> HmPorter:
	var p := HmPorter.new()
	p.niches = where
	p.niche = niche_
	p.call_in = after
	p.setup("walker", (KINDS.walker as Dictionary).merged(DATA, true))
	p.scaled(2.77)
	p.position = Vector2(x, HmNiches.FEET if niche_ >= 0 else -20)
	SprSkin.wear(p, SprSheet.open("res://games/held_moon/art/porter"))
	SndLayers.listen(p, {"as": "foe", "size": 1.5})
	p.moved.connect(p._heard)
	return p


func _ready() -> void:
	hurt.on = false
	visible = false
	modulate = ASLEEP


func awake() -> bool:
	return hurt.on and st != "dead"


func call_out(steps_: int) -> void:
	call_in = mini(call_in, steps_)


func _think() -> void:
	if hurt.on or st == "dead":
		position.x = move_toward(position.x, clampf(position.x, REACH.x, REACH.y), 4.0)
		return super()
	if call_in > 0:
		call_in -= 1
		t = 0
		if niche == HmNiches.BARE:
			visible = true
			position.x = niches.x_of(niche)
	else:
		_wake(t)


## It trembles, dust falls, light comes into it; then it jumps down, and the whole hall knows it.
func _wake(now: int) -> void:
	if now <= WAKE and niche >= 0:
		if niche not in niches.empty:
			niches.empty.append(niche)
			tell("warn", {"type": "wake", "startup": WAKE})
		visible = true
		position.x = niches.x_of(niche)
		skin.position.x = 0.0 if now == WAKE else float(now / 2 % 2)
		modulate = ASLEEP.lerp(Color.WHITE, clampf(now / float(WAKE), 0.0, 1.0))
		if now % 6 == 1:
			ActJuice.dust(position + Vector2(randf_range(-20, 20), -size.y * randf()), 0.0)
	if now < WAKE:
		return
	if now == WAKE:
		visible = true
		modulate = Color.WHITE
		on_floor = false
		vel = Vector2((_place_beside(target_feet().x) - position.x) / 26.0, -3.0 if niche >= 0 else 4.0)
	vel.y += pull()
	move(vel)
	if on_floor:
		vel.x = 0.0
		hurt.on = true
		rest_left = 50
		go("move")
		ActJuice.shake(0.6)
		woken.emit(position)


## Where it comes down: under it, but not on her nor in her face.
func _place_beside(her: float) -> float:
	var x := clampf(position.x, REACH.x, REACH.y)
	if absf(x - her) >= BESIDE:
		return x
	var side := signf(x - her) if x != her else 1.0
	return her + side * BESIDE if her + side * BESIDE == clampf(her + side * BESIDE, REACH.x, REACH.y) else her - side * BESIDE


func take(hit: Dictionary) -> String:
	hit["damage"] = int(hit.get("name", "") == "final")
	return super(hit)


func _heard(what: String, how: Dictionary) -> void:
	if what == "die":
		var p := FxPieces.shatter(self, how.at, how.push, {"cord": EMBER, "lie": 150})
		p.bounced.connect(func(at: Vector2, speed: float) -> void:
			if speed > 3.0:
				SndLayers.play("bounce", {"material": "stone"}, at, {"as": "foe", "db": -8.0, "size": 1.0}))
