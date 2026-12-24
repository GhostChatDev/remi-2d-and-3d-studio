extends SceneTree
## Makes the sounds of the duel by maths from data/duel_sounds.json: nothing is recorded, nothing is taken from elsewhere.
##   godot --headless --audio-driver Dummy -s res://game/sounds_duel/make_duel_sounds.gd [-- repel_1 block ...]        only these; without: all. ffmpeg writes the .ogg

const RATE: int = 32000
const ROOMS: Dictionary = {"room": "aecho=0.9:0.9:17|31|53:0.16|0.11|0.06", "hall": "aecho=0.9:0.9:41|83|139|211:0.24|0.17|0.11|0.06"}


func _initialize() -> void:
	var home := (get_script() as Script).resource_path.get_base_dir()
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(home.get_base_dir() + "/data/duel_sounds.json"))
	var only := OS.get_cmdline_user_args()
	for id: String in book.noises:
		if not only.is_empty() and not id in only:
			continue
		var row: Dictionary = book.noises[id]
		var out := SndChip.silence(float(row.len) + 0.3, RATE)
		for v: Dictionary in row.of:
			for i in int(v.get("times", 1)):
				var one := v.duplicate()
				one.at = float(v.get("at", 0.0)) + i * float(v.get("every", 0.1))
				one.f0 = float(v.get("f0", 440.0)) * pow(float(v.get("up", 1.0)), i)
				one.vol = float(v.get("vol", 1.0)) * pow(float(v.get("fades", 1.0)), i)
				SndTone.voice(out, RATE, one)
		_save(out, home, id, ROOMS[row.get("in", "room")])
	quit()


func _save(s: PackedFloat32Array, home: String, id: String, room: String) -> void:
	var gain := 0.8 / maxf(SndChip.peak(s), 0.0001)
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		bytes.encode_s16(i * 2, clampi(roundi(s[i] * gain * 32767.0), -32768, 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	var dry := OS.get_cache_dir().path_join("duel_%s.wav" % id)
	w.save_to_wav(dry)
	var said: Array = []
	var to := ProjectSettings.globalize_path("%s/%s.ogg" % [home, id])
	if OS.execute("ffmpeg", ["-y", "-v", "error", "-i", dry, "-af", room + ",alimiter=limit=0.89,areverse,silenceremove=start_periods=1:start_threshold=-55dB,areverse", "-c:a", "libvorbis", "-b:a", "64k", to], said, true) != 0:
		printerr(id, ": ", "".join(said))
	DirAccess.remove_absolute(dry)
