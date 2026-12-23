class_name SndAir
extends Node
## The air of a place: a bed of quiet sounds that never stops, single sounds now and then, never at the same time twice, and the hall in which
## all effects are heard. One line when a room begins:
##   SndAir.room("cathedral")          stone_hall, cave, forest, street, rain, wood_room; the air before fades out, the new one fades in
##   SndAir.room("cave", 0.5)          half as strong       SndAir.room("")   no air, no hall
##   SndAir.ROOMS                      what a room is made of; SndAir.room("mine", 1.0, {...}) takes your own, with the same fields
## The hall is an effect on the bus "Sfx", the bed plays on a bus of its own, "Air", so a menu can give it a slider (SndBox.set_volume).
## Baked into air.res by tools/make_sounds.gd ("air"). The tools and their recipes: BEDS and DOTS below.

const FILE: String = "res://kit/sound/air.res"
const FADE: float = 1.6          # s from one air to the next
const RATE: int = 22050
const TURN: float = 12.0         # s a bed is long before it comes back
const ROOMS: Dictionary = {      # bed and its dB; hall: how big, how dull, how much (0..1), s until the first echo; dots: what, s between two of them (from, to), dB
	"stone_hall": {"bed": "draft", "db": -7.0, "hall": [0.62, 0.42, 0.2, 0.018], "dots": {"drip": [7.0, 19.0, -8.0], "creak": [16.0, 40.0, -12.0], "pebble": [12.0, 34.0, -9.0]}},
	"cathedral": {"bed": "nave", "db": -6.0, "hall": [0.93, 0.3, 0.32, 0.045], "dots": {"wings": [13.0, 36.0, -8.0], "toll": [28.0, 60.0, -9.0], "creak": [18.0, 45.0, -10.0], "pebble": [20.0, 50.0, -10.0]}},
	"cave": {"bed": "deep", "db": -5.0, "hall": [0.8, 0.12, 0.3, 0.03], "dots": {"drip": [0.7, 3.6, 0.0], "pebble": [7.0, 20.0, -4.0], "wings": [20.0, 55.0, -9.0]}},
	"forest": {"bed": "leaves", "db": -3.0, "hall": [0.35, 0.95, 0.06, 0.06], "dots": {"bird": [1.6, 6.5, -5.0], "warble": [4.0, 13.0, -9.0], "peck": [14.0, 38.0, -10.0], "gust": [9.0, 22.0, -4.0]}},
	"street": {"bed": "town", "db": -4.0, "hall": [0.3, 0.7, 0.12, 0.03], "dots": {"car": [5.0, 14.0, -3.0], "horn": [17.0, 48.0, -13.0], "dog": [14.0, 40.0, -14.0], "steps": [11.0, 30.0, -11.0]}},
	"rain": {"bed": "rain", "db": 1.0, "hall": [0.4, 0.85, 0.08, 0.02], "dots": {"drip": [0.6, 2.2, -5.0], "thunder": [13.0, 36.0, 3.0], "gust": [8.0, 20.0, -3.0]}},
	"wood_room": {"bed": "hearth", "db": -5.0, "hall": [0.18, 0.75, 0.13, 0.004], "dots": {"creak": [5.0, 17.0, -7.0], "ember": [0.8, 3.4, -6.0], "gust": [12.0, 30.0, -14.0]}},
}
const BEDS: Dictionary = {       # noise: Hz from, Hz to, loudness, how much it swells, how often in a turn; rain: small things that fall in it
	"draft": {"noise": [[70.0, 260.0, 0.9, 0.5, 2], [380.0, 760.0, 0.3, 0.8, 3], [980.0, 1150.0, 0.07, 1.0, 5]]},
	"nave": {"noise": [[45.0, 170.0, 1.0, 0.35, 2], [240.0, 480.0, 0.4, 0.7, 3], [900.0, 1700.0, 0.11, 0.6, 2]]},
	"deep": {"noise": [[35.0, 130.0, 1.0, 0.4, 2], [180.0, 460.0, 0.55, 0.6, 3], [1300.0, 5000.0, 0.07, 0.4, 4]]},
	"leaves": {"noise": [[900.0, 5200.0, 0.55, 0.6, 3], [2600.0, 9000.0, 0.3, 0.8, 5], [90.0, 300.0, 0.5, 0.5, 2]]},
	"town": {"noise": [[40.0, 210.0, 1.0, 0.35, 3], [300.0, 1100.0, 0.42, 0.4, 4], [1800.0, 4000.0, 0.07, 0.5, 2]]},
	"rain": {"noise": [[1200.0, 9500.0, 0.8, 0.12, 3], [300.0, 1200.0, 0.4, 0.15, 2]], "falls": [[70.0, 1500.0, 5200.0, 0.008, 420.0, 0.5], [16.0, 500.0, 1400.0, 0.03, 130.0, 0.6]]},
	"hearth": {"noise": [[60.0, 240.0, 0.6, 0.4, 4], [400.0, 1500.0, 0.25, 0.7, 7]], "falls": [[9.0, 1500.0, 6000.0, 0.007, 420.0, 4.0], [1.3, 700.0, 1600.0, 0.02, 180.0, 4.0]]},
}
const GLASSY: Array = [[1.0, 1.0, 1.0], [2.76, 0.4, 1.8], [5.4, 0.15, 2.6]]
const DOTS: Dictionary = {       # as in SndParts; "mouth": voices of SndMouth
	"drip": {"len": 0.5, "kin": 5, "voices": [{"wave": "sine", "f0": 620.0, "f1": 1500.0, "bend": 32.0, "len": 0.1, "attack": 0.002, "decay": 40.0}, {"wave": "sine", "f0": 900.0, "f1": 2100.0, "bend": 30.0, "at": 0.11, "len": 0.08, "attack": 0.002, "decay": 52.0, "vol": 0.4}]},
	"pebble": {"len": 0.8, "kin": 4, "voices": [{"wave": "modes", "modes": GLASSY, "f0": 1100.0, "high": 2300.0, "grains": 5, "at": 0.0, "to": 0.7, "len": 0.05, "attack": 0.001, "decay": 90.0}]},
	"creak": {"len": 0.7, "kin": 4, "voices": [{"wave": "saw", "f0": 95.0, "f1": 175.0, "bend": 3.0, "len": 0.62, "attack": 0.12, "release": 0.25, "vol": 0.6, "lp": 1500.0, "hp": 420.0, "vib": 1.4, "vib_hz": 7.0}, {"wave": "noise", "f0": 1500.0, "f1": 2600.0, "bend": 3.0, "len": 0.6, "attack": 0.15, "release": 0.25, "vol": 0.3, "hp": 500.0}]},
	"wings": {"len": 1.1, "kin": 3, "voices": [{"wave": "noise", "f0": 9000.0, "grains": 9, "even": 0.8, "at": 0.0, "to": 1.0, "len": 0.07, "attack": 0.02, "decay": 30.0, "lp": 2400.0, "hp": 300.0}]},
	"toll": {"len": 4.0, "kin": 2, "voices": [{"wave": "bell", "f0": 196.0, "len": 3.9, "attack": 0.01, "decay": 1.1, "release": 1.5}]},
	"bird": {"len": 0.8, "kin": 6, "voices": [{"wave": "sine", "f0": 2500.0, "high": 4300.0, "rise": 1.35, "grains": 4, "at": 0.0, "to": 0.6, "len": 0.09, "attack": 0.012, "decay": 14.0, "release": 0.03}]},
	"warble": {"len": 1.4, "kin": 4, "voices": [{"wave": "sine", "f0": 2900.0, "f1": 3300.0, "bend": 1.5, "len": 1.2, "attack": 0.15, "release": 0.4, "vib": 1.6, "vib_hz": 19.0}]},
	"peck": {"len": 0.9, "kin": 3, "voices": [{"wave": "modes", "modes": GLASSY, "f0": 760.0, "grains": 13, "even": 1.0, "at": 0.0, "to": 0.75, "len": 0.035, "attack": 0.001, "decay": 110.0}]},
	"gust": {"len": 4.5, "kin": 3, "voices": [{"wave": "noise", "f0": 20000.0, "len": 4.4, "attack": 1.6, "release": 2.2, "lp": 500.0, "lp1": 1500.0, "bend": 0.7, "hp": 130.0}]},
	"car": {"len": 5.0, "kin": 3, "voices": [{"wave": "noise", "f0": 20000.0, "len": 4.9, "attack": 2.0, "release": 2.4, "lp": 420.0, "lp1": 1000.0, "bend": 0.8, "hp": 60.0}, {"wave": "saw", "f0": 82.0, "f1": 66.0, "bend": 0.9, "len": 4.9, "attack": 2.0, "release": 2.4, "vol": 0.25, "lp": 380.0}]},
	"horn": {"len": 0.7, "kin": 2, "voices": [{"wave": "saw", "f0": 349.0, "len": 0.5, "attack": 0.03, "release": 0.1, "lp": 1200.0}, {"wave": "saw", "f0": 440.0, "len": 0.5, "attack": 0.03, "release": 0.1, "lp": 1200.0}]},
	"dog": {"len": 1.0, "kin": 3, "mouth": [{"len": 0.14, "f0": 420.0, "f1": 250.0, "vowel": "a", "vowel1": "o", "size": 1.1, "push": 1.0, "rough": 0.5, "breath": 0.4}, {"at": 0.42, "len": 0.15, "f0": 400.0, "f1": 230.0, "vowel": "a", "vowel1": "o", "size": 1.1, "push": 1.0, "rough": 0.5, "breath": 0.4}]},
	"steps": {"len": 2.6, "kin": 2, "voices": [{"wave": "noise", "f0": 5000.0, "grains": 5, "even": 0.95, "at": 0.0, "to": 2.5, "len": 0.06, "attack": 0.002, "decay": 60.0, "lp": 1500.0, "hp": 250.0}]},
	"thunder": {"len": 6.5, "kin": 3, "voices": [{"wave": "noise", "f0": 20000.0, "len": 6.4, "attack": 0.25, "decay": 0.7, "release": 2.5, "lp": 420.0, "lp1": 110.0, "bend": 0.8, "hp": 35.0}, {"wave": "noise", "f0": 9000.0, "grains": 9, "at": 0.1, "to": 3.4, "len": 0.8, "attack": 0.06, "decay": 5.0, "vol": 0.8, "lp": 520.0, "hp": 60.0}]},
	"ember": {"len": 0.16, "kin": 5, "voices": [{"wave": "noise", "f0": 20000.0, "grains": 3, "at": 0.0, "to": 0.12, "len": 0.012, "attack": 0.0005, "decay": 260.0, "hp": 900.0}]},
}

static var now: String = ""      # the room that is heard
static var history: Array[Dictionary] = []     # the last 40 single sounds: {what, step, db, pitch, side}
static var _me: SndAir
static var _bank: SndBank

var _room: Dictionary = {}
var _strong: float = 1.0
var _beds: Array[AudioStreamPlayer] = []
var _dots: AudioStreamPlayer
var _next: Dictionary = {}       # what -> step in which it sounds again
var _last: Dictionary = {}
var _hall: Tween
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()      # for the ear only


static func room(name_: String, strong: float = 1.0, own: Dictionary = {}) -> void:
	var r: Dictionary = own if not own.is_empty() else ROOMS.get(name_, {})
	if r.is_empty() and name_ != "":
		push_error("SndAir: there is no room '%s'. There is %s, or give your own fields" % [name_, ", ".join(ROOMS.keys())])
		return
	if name_ == now and own.is_empty():
		return
	now = name_
	if not is_instance_valid(_me):
		_me = SndAir.new()
		_me.name = "SndAir"
		_me.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_me)
	_me._enter.call_deferred(r, strong)


## The hall as numbers of the engine's own effect, 0..1, for a room and a strength; [] = none.
static func hall(name_: String) -> Array:
	return ROOMS.get(name_, {}).get("hall", [])


static func _get_bank() -> SndBank:
	if _bank == null and ResourceLoader.exists(FILE):
		_bank = load(FILE)
	return _bank


func _enter(r: Dictionary, strong: float) -> void:
	_room = r
	_strong = strong
	_next.clear()
	for what: String in r.get("dots", {}):
		_next[what] = Engine.get_physics_frames() + int(_rng.randf_range(0.3, 1.0) * r.dots[what][1] * 60.0)
	SndBox._make_buses()
	_to_hall(r.get("hall", [0.3, 0.8, 0.0, 0.02]), strong)
	if SndBox.silent():
		return
	for old in _beds:
		var t := create_tween()
		t.tween_property(old, "volume_db", SndBox.SILENT_DB, FADE)
		t.tween_callback(old.queue_free)
	_beds.clear()
	_make_bus()
	if not r.is_empty() and _get_bank() != null:
		var bed := AudioStreamPlayer.new()
		bed.stream = _get_bank().sounds["bed " + r.bed][0]
		bed.bus = "Air"
		bed.volume_db = SndBox.SILENT_DB
		add_child(bed)
		bed.play(_rng.randf() * TURN)
		create_tween().tween_property(bed, "volume_db", _get_bank().levels["bed " + r.bed][0] + r.db + linear_to_db(strong), FADE)
		_beds.append(bed)


## One reverb on the bus of the effects; it changes slowly, so nobody hears a jump.
func _to_hall(h: Array, strong: float) -> void:
	var bus := AudioServer.get_bus_index("Sfx")
	var effect: AudioEffectReverb = null
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i).has_meta("snd_air"):
			effect = AudioServer.get_bus_effect(bus, i)
	if effect == null:
		effect = AudioEffectReverb.new()
		effect.set_meta("snd_air", true)
		effect.wet = 0.0
		effect.dry = 1.0
		effect.hipass = 0.12                    # the lows stay dry, or every blow becomes a rumble
		AudioServer.add_bus_effect(bus, effect)
	if _hall != null:
		_hall.kill()
	_hall = create_tween().set_parallel()
	_hall.tween_property(effect, "room_size", h[0], FADE * 0.5)
	_hall.tween_property(effect, "damping", h[1], FADE * 0.5)
	_hall.tween_property(effect, "wet", h[2] * strong, FADE)
	effect.predelay_msec = maxf(h[3] * 1000.0, 20.0)
	effect.predelay_feedback = 0.0


func _make_bus() -> void:
	if AudioServer.get_bus_index("Air") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Air")
	if _dots == null:                               # single sounds come from one side and from further back
		AudioServer.add_bus()
		var bus := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, "AirDots")
		AudioServer.set_bus_send(bus, "Air")
		AudioServer.add_bus_effect(bus, AudioEffectPanner.new())
		var far := AudioEffectReverb.new()
		far.room_size = 0.55
		far.damping = 0.6
		far.wet = 0.3
		far.dry = 0.75
		AudioServer.add_bus_effect(bus, far)
		_dots = AudioStreamPlayer.new()
		_dots.stream = AudioStreamPolyphonic.new()
		_dots.stream.polyphony = 6
		_dots.bus = "AirDots"
		add_child(_dots)
		_dots.play()


func _physics_process(_delta: float) -> void:
	var step := Engine.get_physics_frames()
	for what: String in _next:
		if step >= _next[what]:
			var d: Array = _room.dots[what]
			_next[what] = step + int(_rng.randf_range(d[0], d[1]) * 60.0)
			_dot(what, d[2])


func _dot(what: String, db: float) -> void:
	var kin: int = DOTS[what].kin
	var brother: int = (_last.get(what, 0) + _rng.randi_range(1, maxi(kin - 1, 1))) % kin
	_last[what] = brother
	var one := {"what": what, "brother": brother, "step": Engine.get_physics_frames(), "db": db + _rng.randf_range(-5.0, 1.0) + linear_to_db(_strong), "pitch": _rng.randf_range(0.9, 1.1), "side": _rng.randf_range(-0.85, 0.85)}
	history.append(one)
	if history.size() > 40:
		history.pop_front()
	if _dots != null and _get_bank() != null:
		(AudioServer.get_bus_effect(AudioServer.get_bus_index("AirDots"), 0) as AudioEffectPanner).pan = one.side
		_dots.get_stream_playback().play_stream(_bank.sounds[what][brother], 0.0, one.db + _bank.levels[what][brother], one.pitch)


## --- for the tool that bakes: a bed as two sides that come back after TURN seconds without a seam
static func bed(name_: String) -> Array:
	var out: Array = []
	var fade := int(RATE * 1.5)
	var size := int(RATE * TURN)
	for side in 2:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(name_) + side
		var sum := SndChip.silence(TURN + 1.5, RATE)
		for n: Array in BEDS[name_].noise:
			var s := sum.duplicate()
			var phase: float = rng.randf() * TAU * 0.15 + n[4]
			for i in s.size():
				s[i] = rng.randf() - 0.5
			for twice in 2:
				SndDesk.filter(s, "low cut", n[0], 0.6, 0.0, RATE)
				SndDesk.filter(s, "high cut", minf(n[1], RATE * 0.45), 0.6, 0.0, RATE)
			var loud := 0.0
			for x in s:
				loud += x * x
			loud = n[2] / sqrt(loud / s.size())
			for i in s.size():
				var t := TAU * i / size
				sum[i] += s[i] * loud * (1.0 + n[3] * 0.6 * (sin(t * n[4] + phase) + 0.6 * sin(t * (n[4] + 1) + phase * 2.0)))
		for f: Array in BEDS[name_].get("falls", []):
			for i in int(f[0] * (TURN + 1.4)):
				SndTone.voice(sum, RATE, {"wave": "noise" if f[4] > 200.0 else "sine", "at": rng.randf() * (TURN + 1.4), "f0": f[1] * pow(f[2] / f[1], rng.randf()) * (3.0 if f[4] > 200.0 else 1.0), "len": f[3], "attack": 0.0008, "decay": f[4], "vol": f[5] * rng.randf_range(0.2, 1.0) * 3.0, "seed": rng.randi_range(1, 30000)})
		for i in fade:                                  # the end melts into the beginning
			var k := float(i) / fade
			sum[i] = sum[i] * sin(k * PI * 0.5) + sum[size + i] * cos(k * PI * 0.5)
		sum.resize(size)
		out.append(sum)
	return out


static func dot(what: String, brother: int) -> PackedFloat32Array:
	var d: Dictionary = DOTS[what]
	var out := SndChip.silence(d.len, RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(what) + brother * 7919
	for v: Dictionary in d.get("voices", []):
		for grain in SndParts._strewn(v, rng) if v.has("grains") else [v.duplicate()]:
			var up := pow(2.0, rng.randf_range(-2.5, 2.5) / 12.0)
			grain.seed = rng.randi_range(1, 32767)
			grain.f0 *= up
			if grain.get("f1", 0.0) > 0.0:
				grain.f1 *= up
			SndTone.voice(out, RATE, grain)
	for v: Dictionary in d.get("mouth", []):
		SndMouth.sing(out, RATE, v.merged({"seed": brother + 5, "f0": v.f0 * (1.0 + brother * 0.12), "f1": v.f1 * (1.0 + brother * 0.12)}, true))
	return SndChip.finish(out, RATE, 0.2)
