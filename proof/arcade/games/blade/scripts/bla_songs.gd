class_name BlaSongs
extends RefCounted
## The two tunes made for this game (data/foundry_song.txt, data/garden_song.txt), kept as WAV beside their text.
##   godot --headless -s games/blade/tools/songs.gd

const OWN: Array[String] = ["foundry", "garden"]


static func file(id: String) -> String:
	return "res://games/blade/data/%s_song" % id


static func add() -> void:
	for id in OWN:
		var stream := load(file(id) + ".wav") as AudioStreamWAV
		SndChip.loop_whole(stream)
		SndBox.add("bla_" + id, stream)
