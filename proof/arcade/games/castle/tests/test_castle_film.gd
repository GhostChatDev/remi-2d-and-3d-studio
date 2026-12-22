extends TestKit
## The stage for the motion viewer: every blow in its list really strikes and lands, and the tip it names is the end of the drawn weapon.

const STAGE: String = "res://games/castle/tools/look_stage.gd"
const CLEAR: float = 3.0               # px
const STRIKES: Dictionary = {"blade": 1, "blade_combo": 2, "blade_air": 1, "knife_combo": 3, "maul": 1, "lance": 1, "rope": 1, "chime_combo": 3}


func run() -> void:
	await _blows()
	_tips()


func _blows() -> void:
	for move: String in STRIKES:
		var stage: Node = (load(STAGE) as GDScript).new()
		stage.look_for(move)
		root.add_child(stage)
		await frames(20)
		var hands: Node = get_first_node_in_group("look")
		var strikes := 0
		var hits := 0
		var was := ["", false]
		hands.look_play(move)
		for i in 110:
			await frames(1)
			var now := [LookEye.phase_of(hands), LookEye.frozen(hands)]
			strikes += int(now[0] == "active" and was[0] != "active")
			hits += int(now[1] and not was[1])
			was = now
		check(strikes == STRIKES[move] and hits >= 1, "%s: %d strikes, %d hits" % [move, strikes, hits])
		stage.free()
		await frames(1)


## Where the points say the tip is, something is drawn, and 5 px farther on nothing (but for blades in front of the body).
func _tips() -> void:
	var hands: Node = (load(STAGE) as GDScript).Hands.new()
	var sheet := SprSheet.open("res://games/castle/art/hero")
	var image := sheet.texture.get_image()
	var free := 0
	var all := 0
	for clip: String in ["cut_1", "cut_2", "cut_air", "cut_low", "stab_1", "stab_2", "lance_1", "maul_1", "chime_1", "chime_2", "chime_3"]:
		for phase: String in ["startup", "active", "recovery"]:
			for k in sheet.count(clip, phase):
				var t := (k + 0.5) / sheet.count(clip, phase)
				var p: Dictionary = hands.bones.points(sheet, clip, phase, t)
				var part := image.get_region(Rect2i(sheet.region(clip, phase, t)))
				var tip: Vector2 = p.tip + sheet.pivot(clip, phase, t)
				var off := _near(part, tip)
				check(off <= CLEAR, "%s %s %d: something is drawn %.0f px from the tip" % [clip, phase, k, off])
				all += 1
				free += int(_near(part, tip + (p.tip - p.hand as Vector2).normalized() * 5.0) > 2.0)
	check(free > all * 0.7, "in %d of %d pictures nothing is drawn beyond the tip" % [free, all])
	hands.free()


func _near(image: Image, at: Vector2) -> float:
	var best := INF
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				best = minf(best, at.distance_to(Vector2(x + 0.5, y + 0.5)))
	return best
