extends SceneTree
## Paints the layers of the stages into games/street/stages. No screen needed. From proof/arcade:
##   godot --headless -s games/street/tools/make_stages.gd -- [stages]        then: godot --headless --import


func _initialize() -> void:
	var wanted := OS.get_cmdline_user_args()
	for id in StrStage.ids():
		if wanted.is_empty() or wanted.has(id):
			for i in StrStage.PAINTERS[id].LAYERS.size():
				var start := Time.get_ticks_msec()
				var image := StrStage.paint(id, i)
				image.save_png(StrStage.file(id, i))
				print("%s %s, %d ms" % [StrStage.file(id, i), image.get_size(), Time.get_ticks_msec() - start])
	quit()
