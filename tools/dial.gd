extends SceneTree
func _init():
	var r := GameBout.rules(); print("as tested: g ", r.gravity, " vy ", r.jump_vy, " pause ", r.pause_steps, " walk ", GameBout.fighter(0).walk_f, " hp ", GameBout.fighter(0).hp, " half ", r.half_x)
	quit()
