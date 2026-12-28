extends SceneTree
# many fresh scripts, each called for the first time by several threads at once. typed: the same sums with types
const LOOSE := "extends RefCounted\nstatic func width_of(json: Dictionary, layer: Dictionary) -> int:\n\treturn int(layer.get(\"wide\", ceili(json.picture[0] + (json.size[0] - json.picture[0]) * float(layer.get(\"depth\", 1.0)))))\n"
const TYPED := "extends RefCounted\nstatic func width_of(json: Dictionary, layer: Dictionary) -> int:\n\tvar p: float = json.picture[0]\n\tvar s: float = json.size[0]\n\tvar d: float = layer.get(\"depth\", 1.0)\n\treturn int(layer.get(\"wide\", ceili(p + (s - p) * d)))\n"
func _init():
	var how := OS.get_cmdline_user_args()[0]; var n := int(OS.get_cmdline_user_args()[1]); var wrong := 0
	var json := {"picture": [480, 270], "size": [2400, 270]}; var layers := []
	for i in 16: layers.append({"depth": 0.1 * i})
	for k in n:
		var g := GDScript.new(); g.source_code = TYPED if how == "typed" else LOOSE; g.reload()
		var out := []; out.resize(16); var gate := [0]
		if how == "warm": g.width_of(json, layers[0])
		var t0 := Time.get_ticks_usec() + 60
		var work := func(i: int) -> void:
			while Time.get_ticks_usec() < t0: pass
			out[i] = g.width_of(json, layers[i])
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, 4, 4, true))
		for i in 4:
			if out[i] == null or absi(out[i] -  ceili(480 + 1920 * 0.1 * i)) > 1: wrong += 1
	print("DONE ", how, " ", n, " fresh scripts, wrong ", wrong); quit()
