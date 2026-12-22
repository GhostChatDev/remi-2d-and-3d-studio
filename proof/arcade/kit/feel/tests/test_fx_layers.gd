extends TestKit
## Every layer has a name and a switch: the same minute is played with everything on, then with one layer off at a time. What is off is gone, and
## nothing else goes with it. Then once more with less motion. And all of it together is quick.

const MOVES: Array[String] = ["great", "run", "dash", "jump"]
const MOST_MS: float = 1.5             # a step of the kit, for a hero and three foes in the worst moment
const ALONE: Array[String] = ["squash", "ghost", "camera", "light"]            # gone with less motion

var stage: FxStage
var wet: FxWet
var usual: Dictionary = {}


func run() -> void:
	usual = await _played()
	for layer in FxFeel.LAYERS:
		check(usual[layer] > 0.0, "%s is there: %.0f" % [layer, usual[layer]])
	for layer in FxFeel.LAYERS:
		FxFeel.off(layer)
		var now := await _played()
		FxFeel.on(layer)
		var lost: Array = FxFeel.LAYERS.filter(func(other: String) -> bool: return now[other] == 0.0)
		check(lost == [layer], "%s off: %s is gone, and nothing else" % [layer, ", ".join(lost)])
	ActJuice.calm = true
	var calm := await _played()
	ActJuice.calm = false
	for layer in FxFeel.LAYERS:
		check((calm[layer] == 0.0) == (layer in ALONE), "less motion: %s %s" % [layer, "is gone" if layer in ALONE else "stays"])
	check(calm.spark < usual.spark and calm.dust < usual.dust, "less motion: fewer sparks and less dust")
	await _speed()


## How much of each layer there was in one round of the moves.
func _played() -> Dictionary:
	var out: Dictionary = {}
	for layer in FxFeel.LAYERS:
		out[layer] = 0.0
	stage = FxStage.new()
	stage.style = FxStyle.from({"loose": [{"kind": "tail"}, {"kind": "coat"}]})
	stage.look_for("great")
	stage.many = 2
	root.add_child(stage)
	wet = FxWet.make(Rect2(0, 224, 900, 16))
	stage.view.world.add_child(wet)
	await frames(5)
	FxCamera.rumbled = []
	for move in MOVES:
		stage.hero.look_play(move)
		for i in 50:
			await physics_frame
			await process_frame
			_count(out)
	for f in stage.foes:
		f.hp = 0
		f.emit_signal("moved", "die", {"at": f.middle(), "push": Vector2(1, -0.3)})
	for i in 30:
		await physics_frame
		out.slow += int(not ActStep.running())
	out.rumble = FxCamera.rumbled.size()
	stage.free()
	ActStep.reset()
	return out


func _count(out: Dictionary) -> void:
	var f := stage.feel
	out.trail += f.trail.hands.size()
	out.star += f.contact.stars.size()
	out.spark += f.contact.sparks.size()
	out.debris += f.contact.pieces.size()
	out.white += f.white.now.size()
	out.ghost += f.ghosts.list.size()
	out.cloth += int(f.loose[0].visible)
	out.dust += f.dust.balls.size()
	out.squash += absi(f.squash.rows)
	out.camera += int(f.camera._t >= 0)
	out.light += int(f.light.t < FxPulse.OPENS.size())
	out.wet += int(wet.visible)


## The worst moment: great blow into three foes, with tail and coat. The calmest of five rounds counts, and nine of ten steps in it: what
## else the machine does can only make it slower.
func _speed() -> void:
	stage = FxStage.new()
	stage.style = FxStyle.from({"loose": [{"kind": "tail"}, {"kind": "coat"}]})
	stage.look_for("great")
	stage.many = 3
	root.add_child(stage)
	await frames(5)
	var best := INF
	for turn in 5:
		var each: Array[int] = []
		stage.hero.look_play("great")
		for i in 50:
			await physics_frame
			var t := Time.get_ticks_usec()
			stage.feel._physics_process(0.0)
			stage.feel.camera._physics_process(0.0)
			for n: Node2D in stage.feel.loose + [stage.feel.dust, stage.feel.trail, stage.feel.contact]:
				n._draw()              # what is left out here, after-images and light, is a handful of pictures
			each.append(Time.get_ticks_usec() - t)
		each.sort()
		best = minf(best, each[each.size() * 9 / 10] / 1000.0)
	check(stage.foes.all(func(f: ActFoe) -> bool: return f.hp < 40), "all three foes were hit")
	check(best < MOST_MS, "nine of ten steps take less than %.2f ms (allowed %.1f)" % [best, MOST_MS])
	stage.free()
