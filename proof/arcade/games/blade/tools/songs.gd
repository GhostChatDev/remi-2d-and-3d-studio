extends SceneTree
## Renders the tunes of the game from their text. From proof/arcade: godot --headless -s games/blade/tools/songs.gd


func _initialize() -> void:
	for id in BlaSongs.OWN:
		var song := SndSong.from_file(BlaSongs.file(id) + ".txt")
		if not song.problems.is_empty():
			printerr("%s: %s" % [id, "\n  ".join(song.problems)])
			continue
		SndChip.save(SndChip.stream(song.render(), SndSong.RATE, 8, true), BlaSongs.file(id) + ".wav")
		print("%s: %.1f s" % [id, song.seconds()])
	quit()
