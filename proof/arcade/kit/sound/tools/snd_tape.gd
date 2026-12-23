class_name SndTape
extends RefCounted
## A tape of two tracks for whoever wants to hear, or measure, what a game would play: lay any sound of the kit on it and write it down.
## The engine itself unpacks and bends the sounds, so this is what a player gets.
##   var tape := SndTape.new(60.0)
##   tape.lay(stream, 2.5, -3.0, 1.0, -0.4)        at 2.5 s, 3 dB softer, its own pitch, a little to the left
##   tape.event("shot", {"kind": "rifle"}, 4.0)      a line of SndLayers, all its parts, in the hall of the tape
##   tape.tune("stone_remembers", 0.0)               all layers once, and its last blow behind them
##   tape.save("/tmp/hear.wav")

const RATE: int = 44100

var dry: Array[PackedFloat32Array] = []       # left, right
var wet: Array[PackedFloat32Array] = []       # what the hall hears


func _init(seconds: float) -> void:
	for side in 2:
		dry.append(SndChip.silence(seconds, RATE))
		wet.append(SndChip.silence(seconds, RATE))


## side: -1 left .. 1 right. hall: how much of it goes into the hall. long: s after which it is faded out in `fade` s; 0 = as long as it is.
func lay(stream: AudioStream, at: float, db: float = 0.0, pitch: float = 1.0, side: float = 0.0, hall: float = 0.0, long: float = 0.0, fade: float = 0.0) -> void:
	var play := stream.instantiate_playback()
	play.start(0.0)
	var from := roundi(at * RATE)
	var n := mini(int((long if long > 0.0 else stream.get_length() / pitch) * RATE), dry[0].size() - from)
	if n <= 0:
		return
	var gain := db_to_linear(db)
	var turn := [minf(1.0 - side, 1.0) * gain, minf(1.0 + side, 1.0) * gain]
	var mixed := play.mix_audio(pitch, n)
	var ramp := maxf(fade * RATE, 1.0)
	for i in mixed.size():
		var k := minf(minf((i + 1) / ramp, (mixed.size() - i) / ramp), 1.0) if fade > 0.0 else 1.0
		var l: float = mixed[i].x * turn[0] * k
		var r: float = mixed[i].y * turn[1] * k
		dry[0][from + i] += l
		dry[1][from + i] += r
		if hall > 0.0:
			wet[0][from + i] += l * hall
			wet[1][from + i] += r * hall


func event(id: String, how: Dictionary, at: float, side: float = 0.0, hall: float = 0.0, db: float = 0.0) -> void:
	SndLayers._get_me()._voices.clear()
	SndLayers._get_me()._lay(id, how, null, Engine.get_physics_frames(), null, how)
	var note: Dictionary = SndLayers.history[-1]
	for p: Dictionary in note.parts:
		lay(p.stream, maxf(at + (p.start - note.touch) / 60.0, 0.0), p.db + db, p.pitch, side, hall)


## Returns when it is over, in s.
func tune(id: String, at: float, last: String = "finale") -> float:
	var bank: SndBank = load(SndBank.BANDS + id + ".res")
	for l: Dictionary in bank.about.layers:
		if l["in"] in ["", "all"]:
			lay(bank.sounds[l.name][0], at, l.db)
	var end: float = at + bank.about.length / 60.0
	if bank.sounds.has(last):
		lay(bank.sounds[last][0], end)
		end += bank.sounds[last][0].get_length()
	return end


## The hall is mixed in, nothing goes over the ceiling, and it is written down. -> both tracks
func finish(seconds: float = 0.0, ceiling: float = 0.84) -> Array[PackedFloat32Array]:
	if seconds > 0.0:
		var air := SndHall.of(wet[0], wet[1], RATE, seconds)
		for side in 2:
			for i in dry[side].size():
				dry[side][i] += air[side][i]
	var block := RATE / 200
	var gains: PackedFloat32Array = [1.0]
	for from in range(0, dry[0].size(), block):
		var top := maxf(SndChip.peak(dry[0].slice(from, from + block * 2)), SndChip.peak(dry[1].slice(from, from + block * 2)))
		gains.append(minf(ceiling / maxf(top, 0.01), minf(gains[-1] + 0.02, 1.0)))
	gains.append(gains[-1])
	for side in 2:
		for i in dry[side].size():
			dry[side][i] *= lerpf(gains[i / block], gains[i / block + 1], float(i % block) / block)
	return dry


func save(path: String) -> void:
	var both: PackedFloat32Array = []
	both.resize(dry[0].size() * 2)
	for i in dry[0].size():
		both[i * 2] = dry[0][i]
		both[i * 2 + 1] = dry[1][i]
	var wav := SndChip.stream(both, RATE)
	wav.stereo = true
	wav.save_to_wav(path)
