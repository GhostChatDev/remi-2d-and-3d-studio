extends TestKit
## The stage for the motion viewer: every blow in its list is really made with its buttons, and hands and feet land.

const STAGE: String = "res://games/street/tools/look_stage.gd"
const LANDS: Array[String] = ["suna_lp", "suna_hp", "suna_lk", "suna_hk", "suna_low_hp", "suna_sweep", "suna_jump_kick", "vesna_hp", "bram_hp", "juno_hk"]


func run() -> void:
	for move: String in LANDS + ["suna_special"]:
		var stage: Node = (load(STAGE) as GDScript).new()
		stage.look_for(move)
		root.add_child(stage)
		await frames(20)
		var hands: Node = get_first_node_in_group("look")
		var strikes := 0
		var hits := 0
		var tips := 0
		var was := ["", false]
		hands.look_play(move)
		for i in 80:
			await frames(1)
			var now := [LookEye.phase_of(hands), LookEye.frozen(hands)]
			strikes += int(now[0] == "active" and was[0] != "active")
			hits += int(now[1] and not was[1])
			tips += int(now[0] == "active" and hands.look_points().has("tip"))
			was = now
		check(strikes == 1 and tips > 0, "%s: %d strike, the limb that strikes is known in %d steps" % [move, strikes, tips])
		if move in LANDS:
			check(hits >= 1, "%s: it lands" % move)
		stage.free()
		await frames(1)
