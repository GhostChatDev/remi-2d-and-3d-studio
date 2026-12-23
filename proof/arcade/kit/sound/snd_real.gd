class_name SndReal
extends RefCounted
## A real instrument: recorded notes that lie on the shelf (`studio.gd -- add band`), played at any pitch, any length, any strength.
##   var violins := SndReal.open("res://art/shelf/band/violins")            null when it is not there
##   violins.play(out, at, midi, seconds, 0.3, 0.8, {"attack": 0.05, "release": 0.3})      adds a note that grows from 0.3 to 0.8
## A tune names it in a voice line (see SndSong) and nobody needs this file. Only the tools play it: a game hears finished tunes.
## Each time another take: a second recording of the same note, or the recording of a neighbour, moved. A held note goes round in the
## loop that tools/sound/cut.py found; between soft and loud it melts from the soft recording into the loud one, as a bow does.

const CONTROL: int = 64          # samples between two updates of strength and pitch
const EARLY: float = 0.10        # s before the beat a slow bow begins, so that the note is there on the beat
const REACH: float = 3.0         # half notes a recording may be further off for the sake of another take

static var _open: Dictionary = {}

var kind: String = ""            # held, struck or drums
var rate: int = 32000
var notes: Array = []            # {midi, layer, take, at, len, lead, loop, db} and hit for drums
var sound: PackedFloat32Array = []
var layers: int = 1


## The folder as said, or the shelf of the studio when we stand in the studio itself. "" when it is in neither.
static func find(path: String) -> String:
	for way: String in [path, SndBank.on_shelf(path)]:
		if FileAccess.file_exists(way + ".json"):
			return way
	return ""


## Is it there, or made by code?
static func here(path: String) -> bool:
	return path.begins_with("mouth:") or find(path) != ""


static func open(path: String) -> SndReal:
	if path == "":
		return null
	if path.begins_with("mouth:"):
		return SndMouth.choir(path.trim_prefix("mouth:"))
	if not _open.has(path):
		var way := find(path)
		_open[path] = null
		if way != "":
			var made := SndReal.new()
			made._read(way)
			_open[path] = made
	return _open[path]


func _read(way: String) -> void:
	var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(way + ".json"))
	kind = list.kind
	rate = int(list.rate)
	notes = list.notes
	var stream := AudioStreamOggVorbis.load_from_file(way + ".vorbis")
	var playback := stream.instantiate_playback()
	playback.start(0.0)
	var got := playback.mix_audio(AudioServer.get_mix_rate() / rate, int(list.samples) + 64)       # sample for sample: nothing is moved
	sound.resize(got.size())
	for i in range(2, got.size()):
		sound[i - 2] = got[i].x                          # the engine reads two samples ahead
	for n: Dictionary in notes:
		for field: String in ["layer", "take", "at", "len", "lead", "loop"]:
			n[field] = int(n.get(field, 0))
		n.gain = db_to_linear(n.db)
		layers = maxi(layers, n.layer + 1)
		if n.loop > 0:                                   # packing changed both ends of the loop a little: melt them together again
			for i in 200:
				var k := (i + 1) / 200.0
				var end: int = n.at + n.len - 200 + i
				sound[end] = lerpf(sound[end], sound[n.at + n.loop - 200 + i], k)


## The recordings that may play a note, the best one first: other takes of the nearest, then neighbours. A recording of another strength
## is as far away as one five half notes off.
func takes(midi: float, layer: int, hit: String = "") -> Array:
	var fit := notes.filter(func(n: Dictionary) -> bool: return n.get("hit", "") == hit)
	var far := func(n: Dictionary) -> float: return absf(n.midi - midi) + 5.0 * absi(n.layer - layer) + 0.01 * n.take
	fit.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return far.call(a) < far.call(b))
	if fit.is_empty():
		return []
	var most: float = floorf(far.call(fit[0])) + 0.99 if hit != "" else far.call(fit[0]) + (REACH if kind != "held" else 2.6)
	return fit.filter(func(n: Dictionary) -> bool: return far.call(n) <= most and n.layer == fit[0].layer)


## Adds one note to `out`, `rate` samples a second. v0 and v1: strength 0..1 at its beginning and its end. how: attack, release, decay
## (times a second it dies by itself), gain, vib, vib_hz, vib_wait, scoop (half notes it slides up from), swell (dB in the middle of a long note),
## slur (1 = it goes on from the note before), turn (which take), wrap (what runs over the end goes on at the start).
func play(out: PackedFloat32Array, at: float, midi: float, seconds: float, v0: float, v1: float, how: Dictionary = {}) -> void:
	var held := kind == "held"
	var strong := clampf((v0 + v1) * 0.5, 0.0, 1.0)
	var place := strong * (layers - 1)
	var low := int(place) if held else clampi(roundi(strong * layers - 0.5), 0, layers - 1)
	var one := _take(midi, low, how)
	if one.is_empty():
		return
	var two := _take(midi, low + 1, how) if held and low + 1 < layers else {}
	if not two.is_empty() and two.layer == one.layer:
		two = {}
	var release: float = how.get("release", 0.05)
	var count := int((seconds + release) * rate)
	_lay(out, at, midi, count, one, v0, v1, how, 0 if two.is_empty() else -1, low)
	if not two.is_empty():
		_lay(out, at, midi, count, two, v0, v1, how, 1, low)


func _take(midi: float, layer: int, how: Dictionary) -> Dictionary:
	var fit := takes(midi, layer, how.get("hit", ""))
	return fit[int(how.get("turn", 0)) % fit.size()] if not fit.is_empty() else {}


## One recording of the note. side: -1 the softer one of two, 1 the louder one, 0 alone.
func _lay(out: PackedFloat32Array, when: float, midi: float, count: int, n: Dictionary, v0: float, v1: float, how: Dictionary, side: int, low: int) -> void:
	var step := pow(2.0, (midi - n.midi) / 12.0) if how.get("hit", "") == "" else pow(2.0, how.get("pitch", 0.0) / 12.0)
	var loop: int = n.loop
	var end: int = n.at + n.len
	var pos := float(n.at) + 1.0
	var attack: float = how.get("attack", 0.002)
	var from := when
	if loop > 0:
		var skip := maxf(n.lead / float(rate) - EARLY, 0.0)
		if how.get("slur", 0.0) > 0.0:
			skip = maxf(n.lead / float(rate), 0.12)               # the bow moves already
			attack = maxf(attack, 0.05)
			from -= 0.03
		else:
			from -= minf(n.lead / float(rate), EARLY) * 0.7
		pos += minf(skip, (loop - 400) / float(rate)) * rate
	else:
		count = mini(count, int((end - pos - 4) / step))
	var size := out.size()
	var first := roundi(from * rate)
	var wrap: bool = how.get("wrap", false)
	var release := int(how.get("release", 0.05) * rate)
	var decay: float = how.get("decay", 0.0)
	var vib: float = how.get("vib", 0.0)
	var vib_hz: float = how.get("vib_hz", 5.4)
	var vib_wait: float = how.get("vib_wait", 0.25)
	var scoop: float = how.get("scoop", 0.0)
	var swell: float = how.get("swell", 0.0)
	var much: float = n.gain * how.get("gain", 1.0)
	var gain := 0.0
	var move := step
	var sung := maxf((count - release) / float(rate), 0.01)
	for block in range(0, count, CONTROL):
		var t := (block + CONTROL) / float(rate)
		var v := lerpf(v0, v1, minf(t / sung, 1.0))
		var goal: float = much * v * minf(t / attack, 1.0)
		if side != 0:
			var k := clampf(v * (layers - 1) - low, 0.0, 1.0) * PI * 0.5
			goal *= sin(k) if side > 0 else cos(k)
		if swell != 0.0:
			goal *= db_to_linear(swell * (sin(PI * minf(t / sung, 1.0)) - 0.4))
		if decay > 0.0:
			goal *= exp(-decay * t)
		var left := count - block - CONTROL
		if left < release:
			var k := maxf(left, 0) / float(release)
			goal *= k * k
		if vib > 0.0 and t > vib_wait:
			move = step * pow(2.0, sin(TAU * vib_hz * (t - vib_wait)) * vib * minf((t - vib_wait) * 3.0, 1.0) / 12.0)
		if scoop != 0.0:
			move = step * pow(2.0, -scoop * exp(-t * 28.0) / 12.0)
		var more := (goal - gain) / CONTROL
		var put := first + block
		if put < 0 or put + CONTROL >= size:
			for i in mini(CONTROL, count - block):
				var k := int(pos)
				if loop == 0 and k + 2 >= end:
					return
				gain += more
				if wrap or (put + i >= 0 and put + i < size):
					out[posmod(put + i, size)] += lerpf(sound[k], sound[k + 1], pos - k) * gain
				pos += move
				if loop > 0 and pos >= end:
					pos -= n.len - loop
			continue
		for i in mini(CONTROL, count - block):
			var k := int(pos)
			var f := pos - k
			var a := sound[k - 1]
			var b := sound[k]
			var c := sound[k + 1]
			var d := sound[k + 2]
			gain += more
			out[put + i] += (b + 0.5 * f * (c - a + f * (2.0 * a - 5.0 * b + 4.0 * c - d + f * (3.0 * (b - c) + d - a)))) * gain
			pos += move
			if loop > 0 and pos >= end:
				pos -= n.len - loop
