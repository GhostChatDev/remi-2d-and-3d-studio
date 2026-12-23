extends SceneTree
## Bakes blasts into sheets. Needs no screen. From the project folder:
##   godot --headless -s kit/bang/tools/bake.gd                                             all kinds, looks and loose bits of the kit again, about a minute
##   godot --headless -s kit/bang/tools/bake.gd -- kind=fuel size=40 look=pixel out=art/bang        for a smaller hero; then say BngSheet.also("res://art/bang")
##   fire=ffffff,c8fff0,80f0c0,40d090,28a070,1c7058,164c44,122e34      eight colours of your own from hot to cold; smoke= and earth= take five
## kind and look may be several, with commas. look: pixel, painted. size: px from the middle of the picture to its edge. throws=4
## Then once: godot --headless --import

func _init() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var kinds := (o.get("kind", ",".join(BngKinds.ALL.keys())) as String).split(",")
	var looks := (o.get("look", "pixel,painted") as String).split(",")
	for kind in kinds:
		if not BngKinds.ALL.has(kind):
			printerr("BANG: there is no kind '%s'. next: one of %s" % [kind, ", ".join(BngKinds.ALL.keys())])
			quit(1)
			return
	var out: String = o.get("out", "res://kit/bang/sheets")
	DirAccess.make_dir_recursive_absolute(out)
	var start := Time.get_ticks_msec()
	var bytes := 0
	for kind in kinds:
		var ramps := BngKinds.ramps_of(kind)
		for i in 3:
			var word: String = ["fire", "smoke", "earth"][i]
			if o.has(word):
				ramps[i] = Array((o[word] as String).split(","))
				if ramps[i].size() != [8, 5, 5][i] or not ramps[i].all(func(c: String) -> bool: return Color.html_is_valid(c)):
					printerr("BANG: %s= needs %d colours such as ffb038. next: give all of them, from %s" % [word, [8, 5, 5][i], ["hot to cold", "light to dark", "light to dark"][i]])
					quit(1)
					return
		for look in looks:
			var sizes: Array = [int(o.size)] if o.has("size") else ([BngKinds.ALL[kind].size] + BngKinds.ALL[kind].get("also", []) if look == "pixel" else [BngSheet.PAINTED])
			for size: int in sizes:
				var file := BngSheet.bake(out, kind, size, look, int(o.get("throws", 4)), ramps)
				bytes += FileAccess.get_file_as_bytes(file).size()
				print("BANG: %s, %d KB" % [file, FileAccess.get_file_as_bytes(file).size() / 1024])
	if not o.has("kind"):
		BngBits.bake(out)
	print("BANG: %d KB in %.1f s. next: godot --headless --import" % [bytes / 1024, (Time.get_ticks_msec() - start) / 1000.0])
	quit()
