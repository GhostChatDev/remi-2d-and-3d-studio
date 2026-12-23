extends TestKit
## The blow of a held button seen: light gathers on the blade, burns until the blow is through, and is gone when it is broken off.

var stage: FxStage
var bits: int = 0


func run() -> void:
	await _open()
	bits = ActInput.ATTACK
	var parts: Array[float] = []
	for i in 60:
		await physics_frame
		parts.append(stage.feel.gather.part)
	check(parts[10] == 0.0 and parts[34] > 0.0 and parts[34] < 1.0 and parts[59] == 1.0, "it grows with the hand that stays: %.2f, %.2f, %.2f" % [parts[10], parts[34], parts[59]])
	bits = 0
	await frames(3)
	check(stage.hero.attack != null and stage.hero.attack.name == "great" and stage.feel.gather.part == 1.0, "it burns on in the blow")
	await frames(70)
	check(stage.feel.gather.part == 0.0, "and goes out when that is over")
	stage.free()
	await _open()
	bits = ActInput.ATTACK
	await frames(60)
	stage.hero.take({"damage": 1, "dir": -1})
	await frames(2)
	check(stage.feel.gather.part == 0.0, "a hit puts it out")
	stage.free()
	await _open()
	FxFeel.off("trail")
	bits = ActInput.ATTACK
	await frames(60)
	check(stage.hero.st == "gather" and stage.feel.gather.part == 0.0, "off with all the light of the blade; the rule stays")
	FxFeel.on("trail")
	stage.free()


func _open() -> void:
	bits = 0
	stage = FxStage.new()
	stage.look_for("great")
	root.add_child(stage)
	var feel := stage.hero.feel
	feel.gather = {"move": "great", "wait": 22, "full": 24, "at": 6}
	stage.hero.control = func() -> int: return bits
	await frames(5)
