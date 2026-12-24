extends SceneTree
## Makes the tunes, the noises and the voices of this game by maths: nothing is recorded, nothing is taken from elsewhere.
##   godot --headless --audio-driver Dummy -s res://game/tools/make_sounds.gd [-- fight glass ...]      only these; without: all
## Tunes: tools/songs/*.txt in the text form of SndSong. Noises, drums and voices: tools/noises.json. Out come sounds/*.ogg; ffmpeg gives them a room.

const RATE: int = 32000
const HOME: String = "res://game/tools/"
const PANS: Dictionary = {"p1": 0.08, "p2": -0.38, "w": 0.0, "o1": 0.36, "o2": -0.2, "b": 0.45, "d": -0.05}
const LOUDS: Dictionary = {"p1": 0.34, "p2": 0.34, "w": 0.40, "o1": 0.16, "o2": 0.16, "b": 0.22, "d": 0.50}
const VOWELS: Dictionary = {"a": [800, 1200, 2500], "e": [480, 1900, 2500], "i": [300, 2200, 3000], "o": [450, 850, 2500], "u": [320, 700, 2300], "m": [250, 1000, 2200], "z": [330, 1700, 2600]}

var book: Dictionary
var tmp: String = OS.get_cache_dir().path_join("map_sounds")


func _initialize() -> void:
	book = JSON.parse_string(FileAccess.get_file_as_string(HOME + "noises.json"))
	DirAccess.make_dir_recursive_absolute(tmp)
	var only := OS.get_cmdline_user_args()
	_room("room", 0.7, 0.4)
	_room("hall", 2.2, 0.55)
	for file in DirAccess.get_files_at(HOME + "songs"):
		if only.is_empty() or file.get_basename() in only:
			_tune(file.get_basename())
	for id: String in book.noises:
		if only.is_empty() or id in only:
			_noise(id, book.noises[id])
	for who: String in book.voices:
		for mood: String in book.voices[who].moods:
			if only.is_empty() or who in only:
				_speaks(who, mood)
	quit()


# --- tunes -----------------------------------------------------------------------------------------------------------------------------------------

func _tune(id: String) -> void:
	var song := SndSong.from_file(HOME + "songs/" + id + ".txt")
	for slip in song.problems:
		printerr("%s: %s" % [id, slip])
	var size := int(song.seconds() * RATE)
	var parts := {}
	var drums := {}
	for n in song.notes():
		if not parts.has(n.channel):
			parts[n.channel] = SndChip.silence(song.seconds(), RATE)
		var to: PackedFloat32Array = parts[n.channel]
		var first := int(n.t * RATE)
		if n.drum != "":
			if not drums.has(n.drum):
				drums[n.drum] = _mix(book.drums[n.drum], 0.4)
			var hit: PackedFloat32Array = drums[n.drum]
			var loud: float = n.vol * (0.8 + 0.2 * absf(sin(first * 0.37)))
			for i in hit.size():
				to[(first + i) % size] += hit[i] * loud
			parts[n.channel] = to
			continue
		var v: Dictionary = song.voices[n.voice].duplicate()
		var late := 0.004 * sin(first * 1.7)                      # hands are not a clock
		v.merge({"at": maxf(n.t + late, 0.0), "len": n.s * 0.95 + v.get("ring", 0.0), "vol": n.vol * v.get("vol", 1.0) * (0.92 + 0.08 * sin(first * 0.9)), "f0": 440.0 * pow(2.0, (n.midi - 69) / 12.0)}, true)
		if n.chord.is_empty():
			MapBow.voice(to, RATE, v, true)
		else:
			for up: int in n.chord:
				MapBow.voice(to, RATE, v.merged({"f0": v.f0 * pow(2.0, up / 12.0), "vol": v.vol * 0.6}, true), true)
		parts[n.channel] = to
	var left := SndChip.silence(song.seconds(), RATE)
	var right := SndChip.silence(song.seconds(), RATE)
	for c: String in parts:
		var loud: float = LOUDS.get(c, 0.3)
		var pan: float = PANS.get(c, 0.0)
		var part: PackedFloat32Array = parts[c]
		for i in size:
			left[i] += part[i] * loud * sqrt(0.5 - pan * 0.5)
			right[i] += part[i] * loud * sqrt(0.5 + pan * 0.5)
	_save(id, left, right, true, "hall", 0.26, 88)
	print("%s: %.1f s" % [id, song.seconds()])


# --- noises ----------------------------------------------------------------------------------------------------------------------------------------

func _mix(voices: Array, seconds: float) -> PackedFloat32Array:
	var out := SndChip.silence(seconds, RATE)
	for v: Dictionary in voices:
		var times := int(v.get("times", 1))
		for i in times:                                           # the same again and again, each a little otherwise
			var one := v.duplicate()
			one.at = float(v.get("at", 0.0)) + i * float(v.get("every", 0.1)) * (1.0 + 0.3 * sin(i * 2.4))
			one.f0 = float(v.get("f0", 440.0)) * pow(float(v.get("up", 1.0)), i) * (1.0 + float(v.get("loose", 0.0)) * sin(i * 5.1))
			one.vol = float(v.get("vol", 1.0)) * pow(float(v.get("fades", 1.0)), i)
			one.seed = 0x4a35 + i * 77
			SndTone.voice(out, RATE, one)
	return out


func _noise(id: String, row: Dictionary) -> void:
	var s := _mix(row.of, row.len)
	_save(id, s, s, row.get("loop", false), row.get("in", "room"), row.get("wet", 0.2), 64)


## Somebody opens the mouth: a buzz from the throat through three rooms of the mouth, from one vowel to the next.
func _speaks(who: String, mood: String) -> void:
	var one: Dictionary = book.voices[who]
	var m: Array = one.moods[mood]                              # vowels, seconds, pitch at the start, middle, end
	var count := int(float(m[1]) * RATE)
	var out := SndChip.silence(float(m[1]) + 0.05, RATE)
	var phase := 0.0
	var mem := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var from: Array = VOWELS[m[0][0]]
	var to: Array = VOWELS[m[0][-1]]
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(who + mood)
	for i in count:
		var u := float(i) / count
		var bend := lerpf(m[2], m[3], u * 2.0) if u < 0.5 else lerpf(m[3], m[4], u * 2.0 - 1.0)
		var hz: float = float(one.hz) * bend * (1.0 + 0.012 * sin(i * TAU * 5.5 / RATE))
		phase = fmod(phase + hz / RATE, 1.0)
		var buzz := (1.0 - phase * 2.6 if phase < 0.6 else -0.56) + dice.randf_range(-1.0, 1.0) * float(one.breath)
		if one.has("croak"):
			buzz *= 0.35 + 0.65 * absf(sin(i * PI * float(one.croak) / RATE))
		var sum := 0.0
		for k in 3:
			var f: float = lerpf(from[k], to[k], smoothstep(0.15, 0.75, u)) * float(one.mouth)
			var r := exp(-PI * (90.0 + k * 50.0) / RATE)
			var y: float = buzz * (1.0 - r) + 2.0 * r * cos(TAU * f / RATE) * mem[k * 2] - r * r * mem[k * 2 + 1]
			mem[k * 2 + 1] = mem[k * 2]
			mem[k * 2] = y
			sum += y * [1.0, 0.7, 0.35][k]
		out[i] = sum * minf(u * 14.0, 1.0) * pow(1.0 - u, 0.6)
	if one.has("glass"):
		SndTone.voice(out, RATE, {"wave": "bell", "f0": float(one.hz) * float(m[3]) * 2.0, "len": float(m[1]), "decay": 9.0, "vol": SndChip.peak(out) * float(one.glass)})
	_save("%s_%s" % [who, mood], out, out, false, "room", 0.12, 64)


# --- the room, and out -----------------------------------------------------------------------------------------------------------------------------

## What a room answers to a clap: noise that dies away and grows dull, another for each ear.
func _room(id: String, seconds: float, dull: float) -> void:
	var ears: Array[PackedFloat32Array] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(id)
	for ear in 2:
		var s := SndChip.silence(seconds, RATE)
		var low := 0.0
		for i in range(int((0.011 + 0.004 * ear) * RATE), s.size()):
			var u := float(i) / s.size()
			low += (dice.randf_range(-1.0, 1.0) - low) * lerpf(dull, dull * 0.25, u)
			s[i] = low * exp(-6.2 * u)
		ears.append(s)
	_wav(tmp.path_join(id + ".wav"), ears[0], ears[1], 0.5)


func _wav(path: String, left: PackedFloat32Array, right: PackedFloat32Array, peak: float, times: int = 1) -> void:
	var gain := peak / maxf(maxf(SndChip.peak(left), SndChip.peak(right)), 0.0001)
	var bytes := PackedByteArray()
	bytes.resize(left.size() * 4)
	for i in left.size():
		bytes.encode_s16(i * 4, clampi(roundi(left[i] * gain * 32767.0), -32768, 32767))
		bytes.encode_s16(i * 4 + 2, clampi(roundi(right[i] * gain * 32767.0), -32768, 32767))
	var all := bytes.duplicate()
	for i in times - 1:
		all.append_array(bytes)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = true
	w.data = all
	w.save_to_wav(path)


## A loop is played twice through the room, and the second time is kept: so its end rings on into its start.
## The limiter looks 5 ms ahead and hands everything out that much later. Behind the cut that was 5 ms of silence at every beginning and as much
## music lost at every end, a hole at each turn of a tune. So for a loop it stands before the cut and gives the time back (latency=1).
func _save(id: String, left: PackedFloat32Array, right: PackedFloat32Array, loop: bool, room: String, wet: float, kilobits: int) -> void:
	var dry := tmp.path_join(id + ".dry.wav")
	_wav(dry, left, right, 0.7, 2 if loop else 1)
	var tail := "" if loop else "apad=pad_dur=%.2f," % (0.5 if room == "room" else 1.6)
	var ends := "alimiter=limit=0.89:latency=1,atrim=start_sample=%d,asetpts=PTS-STARTPTS" % left.size() if loop else "areverse,silenceremove=start_periods=1:start_threshold=-55dB,areverse,alimiter=limit=0.89"
	var graph := "[0]%sasplit[a][b];[b][1]afir=gtype=gn[c];[a][c]amix=inputs=2:weights=1 %.2f:normalize=0[m];[m]%s[o]" % [tail, wet, ends]
	var out: Array = []
	var to := ProjectSettings.globalize_path("res://game/sounds/%s.ogg" % id)
	var code := OS.execute("ffmpeg", ["-y", "-v", "error", "-i", dry, "-i", tmp.path_join(room + ".wav"), "-filter_complex", graph, "-map", "[o]", "-ac", "2" if loop else "1", "-c:a", "libvorbis", "-b:a", "%dk" % kilobits, to], out, true)
	if code != 0:
		printerr(id, ": ", "".join(out))
	DirAccess.remove_absolute(dry)
