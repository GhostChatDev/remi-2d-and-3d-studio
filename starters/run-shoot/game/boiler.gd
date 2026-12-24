class_name GameBoiler
extends ActBoss
## The big one at the end. It sleeps until he comes near; then nobody leaves until one of them lies there. What it does: GameKitchen.BOSS.

var shown: float = 0.0                 # 0..1, the bar of its health comes in


static func make_at(place_: Vector2) -> GameBoiler:
	var b := GameBoiler.new()
	var with: Dictionary = GameKitchen.BOSS.duplicate(true)
	with.hp = maxi(roundi(with.hp * GameData.FOE.hp * GameKitchen.TIMES.boss), 1)
	for name_: String in with.patterns:
		with.patterns[name_] = GameKitchen.pattern(with.patterns[name_])
	b.setup("boss", REST_BOSS.merged(with, true))
	b.tall = GameData.feel().tall()                         # its numbers are written for this picture; this is for the marks it draws
	b.dice.seed = 1
	SprSkin.wear(b, SprSheet.open(GameKettle.art(with.look)))
	SndLayers.listen(b, {"as": "foe", "material": "metal", "size": 2.2})
	b.position = place_
	return b


func awake() -> bool:
	return st != "sleep"


func part_left() -> float:
	return clampf(float(hp) / int(data.hp), 0.0, 1.0)


## Out of the door in its belly; a coal out of its raised hand.
func muzzle() -> Vector2:
	return position + (Vector2(facing * 34, -118) if pattern.get("type") == "lob" else Vector2(facing * 40, -56))


func _physics_process(delta: float) -> void:
	shown = move_toward(shown, 1.0 if awake() and st != "dead" else 0.0, 0.03)
	super(delta)
