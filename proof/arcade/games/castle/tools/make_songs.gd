extends SceneTree
## Renders the house's own tunes from sound/*.txt to sound/*.wav. From proof/arcade:
##   godot --headless -s games/castle/tools/make_songs.gd          then godot --headless --import

const FOLDER: String = "res://games/castle/sound/"


func _initialize() -> void:
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension() != "txt":
			continue
		var song := SndSong.from_file(FOLDER + file)
		if not song.problems.is_empty():
			printerr("%s: %s" % [file, "\n  ".join(song.problems)])
			continue
		var s := song.render()
		SndChip.save(SndChip.stream(s, SndSong.RATE, 8, true), FOLDER + file.get_basename() + ".wav")
		print("%s %.1f s, peak %.2f" % [file, song.seconds(), SndChip.peak(s)])
	quit()
