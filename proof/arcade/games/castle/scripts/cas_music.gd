class_name CasMusic
extends RefCounted
## Which tune belongs to which part of the house. Two of them are the house's own, rendered by tools/make_songs.gd.

const OWN: Array[String] = ["cas_night", "cas_stacks", "cas_below"]
const OF: Dictionary = {"title": "cas_night", "hall": "castle", "cellar": "cas_below", "library": "cas_stacks", "attic": "castle", "lord": "boss", "rest": "cas_night"}


static func ready() -> void:
	for id in OWN:
		var path := "res://games/castle/sound/%s.wav" % id
		if not SndBox.has(id) and ResourceLoader.exists(path):
			var s := load(path) as AudioStreamWAV
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
			SndBox.add(id, s, -4.0)


static func play(where: String) -> void:
	SndBox.music(OF[where], 0.8)
