class_name SndBank
extends Resource
## Finished sounds in one small file (.res), made by a tool, loaded in a moment: the parts of SndLayers, the layers of a tune of SndBand.
## Packed by Godot itself to a fifth of a WAV (QOA), so 150 sounds are about 0.4 MB.

const BANDS: String = "res://kit/sound/bands/"
const FRAME: int = 5120          # samples that are packed together

@export var sounds: Dictionary = {}      # name -> [AudioStreamWAV, ...], brothers of the same sound
@export var levels: Dictionary = {}      # name -> [dB, ...], what each of them is played at
@export var about: Dictionary = {}       # what else belongs to it
@export var made_from: int = 0           # hash of the words it was made from; a test sees when somebody forgot to make it again


## Samples -> a packed stream. The way leads over a WAV file, because only its reader can pack. The packer needs a moment to learn the
## sound, so the first samples are rough: a loop plays its beginning once more behind its end and goes on from there, without a click.
static func pack(s: PackedFloat32Array, rate: int, loop: bool = false) -> AudioStreamWAV:
	if loop:
		s = s + s.slice(0, FRAME + 32)          # some more, because the engine looks a little ahead
	var path := OS.get_user_data_dir().path_join("snd_pack_%d.wav" % OS.get_process_id())
	SndChip.stream(s, rate).save_to_wav(path)
	var w := AudioStreamWAV.load_from_file(path, {"compress/mode": 2})
	DirAccess.remove_absolute(path)
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = FRAME
		w.loop_end = s.size() - 32
	return w


## One side or two -> a packed stream, a twentieth of a WAV, if ffmpeg is here to pack it (the player needs none). A loop in Ogg goes on to the sample.
## to: samples a second in the file, if fewer than `rate` are enough; 32000 -> 24000 saves a third.
static func pack_ogg(sides: Array, rate: int, loop: bool, quality: float = 1.0, to: int = 0) -> AudioStream:
	var both: PackedFloat32Array = sides[0]
	var how: PackedStringArray = []
	if to > 0 and to != rate:                       # a loop is thinned out with its own end before it and its beginning behind it, or it clicks there
		var more := rate / 10 if loop else 0
		if loop:
			sides = sides.map(func(s: PackedFloat32Array) -> PackedFloat32Array: return s.slice(s.size() - more) + s + s.slice(0, more))
			both = sides[0]
		how = ["-af", "aresample=%d,atrim=start_sample=%d:end_sample=%d,asetpts=PTS-STARTPTS" % [to, more * to / rate, (both.size() - more) * to / rate]]
	if sides.size() > 1:
		both = SndChip.silence(0.0, rate)
		both.resize(sides[0].size() * 2)
		for i: int in sides[0].size():
			both[i * 2] = sides[0][i]
			both[i * 2 + 1] = sides[1][i]
	var path := OS.get_user_data_dir().path_join("snd_pack_%d" % OS.get_process_id())
	var file := FileAccess.open(path + ".f32", FileAccess.WRITE)
	file.store_buffer(both.to_byte_array())
	file.close()
	var code := OS.execute("ffmpeg", ["-v", "error", "-y", "-f", "f32le", "-ar", str(rate), "-ac", str(sides.size()), "-i", path + ".f32"] + Array(how) + ["-c:a", "libvorbis", "-q:a", str(quality), path + ".ogg"])
	DirAccess.remove_absolute(path + ".f32")
	if code == 0:
		var ogg := AudioStreamOggVorbis.load_from_file(path + ".ogg")
		ogg.loop = loop
		DirAccess.remove_absolute(path + ".ogg")
		return ogg
	if loop:
		both += both.slice(0, (FRAME + 32) * sides.size())
	var wav := SndChip.stream(both, rate)
	wav.stereo = sides.size() > 1
	wav.save_to_wav(path + ".wav")
	wav = AudioStreamWAV.load_from_file(path + ".wav", {"compress/mode": 2})
	DirAccess.remove_absolute(path + ".wav")
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = FRAME
		wav.loop_end = both.size() / sides.size() - 32
	return wav


## Finished samples get their full strength in the file and are turned down when they are played, so soft ones do not hiss.
## ogg: a quality from 0 on makes the longer ones a good deal smaller.
func add(id: String, brothers: Array[PackedFloat32Array], rate: int, loud: float, ogg: float = -1.0) -> void:
	sounds[id] = brothers.map(func(s: PackedFloat32Array) -> AudioStream: return pack(s, rate) if s.size() < rate * 0.85 or ogg < 0.0 else pack_ogg([s], rate, false, ogg))
	levels[id] = brothers.map(func(s: PackedFloat32Array) -> float: return snappedf(minf(0.0, linear_to_db(loud / SndChip.loudness(s, rate))), 0.1))


## Two banks as one; neither file is changed.
func with(other: SndBank) -> SndBank:
	var out := SndBank.new()
	out.sounds = sounds.merged(other.sounds)
	out.levels = levels.merged(other.levels)
	return out


## A recording from the shelf: in a game it lies where `studio.gd -- add` put it, in the studio itself still on the shelf. null = in neither.
static func recording(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path)
	var way := on_shelf(path)
	return AudioStreamOggVorbis.load_from_file(way) if FileAccess.file_exists(way) else null


static func on_shelf(path: String) -> String:
	return ProjectSettings.globalize_path("res://../../shelf/").simplify_path().path_join(path.trim_prefix("res://"))
