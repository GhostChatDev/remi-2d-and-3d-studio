extends SceneTree
## Renders the sounds and tunes of the island to games/warden/sound. From proof/arcade:
##   godot --headless -s games/warden/tools/make_war_sounds.gd     then "godot --headless --import"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(WarSounds.FOLDER)
	var levels := {}
	for id: String in WarSounds.ALL:
		var fx: Dictionary = WarSounds.ALL[id]
		var s := SndChip.silence(fx.len, SndFx.RATE)
		for v: Dictionary in fx.voices:
			SndChip.voice(s, SndFx.RATE, v)
		s = SndChip.finish(s, SndFx.RATE, fx.loud, fx.get("squash", 0.0))
		levels[id] = snappedf(minf(0.0, linear_to_db(fx.loud / SndChip.loudness(s, SndFx.RATE))), 0.1)
		SndChip.save(SndChip.stream(s, SndFx.RATE), WarSounds.FOLDER + id + ".wav")
		print("%-12s peak %.2f at %.1f dB" % [id, SndChip.peak(s), levels[id]])
	for id: String in WarSounds.TUNES:
		var song := SndSong.from_file("res://games/warden/songs/" + id + ".txt")
		if not song.problems.is_empty():
			printerr("%s: %s" % [id, "\n  ".join(song.problems)])
			continue
		SndChip.save(SndChip.stream(song.render(), SndSong.RATE, 8, true), WarSounds.FOLDER + id + ".wav")
		print("%s %.1f s" % [id, song.seconds()])
	var f := FileAccess.open(WarSounds.FOLDER + "levels.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(levels, "\t") + "\n")
	quit()
