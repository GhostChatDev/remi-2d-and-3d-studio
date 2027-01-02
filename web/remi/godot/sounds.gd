class_name GameSounds
extends RefCounted
## Sounds made by hand in Remi Game Studio (its tool Sound), worked out from a few numbers when the game begins: no files.
##   {"jump": {"kind": "chirp", "high": 50, "long": 50, "slide": 50, "rough": 50}}       50 is the middle of each dial
## What is not in MINE sounds as tested. hero.gd and foe.gd wear the lines of HERO and FOE, everything else goes to SndBox.
##   GameSounds.wear({"jump": {...}})      GameSounds.wear_one("jump", null)      GameSounds.hear("jump")

const MINE: Dictionary = {}

## event -> where a dial of 50 lies: Hz, half notes that it slides, seconds, loudness (as in SndFx.ALL)
const EVENTS: Dictionary = {
	"jump": [300.0, 12.0, 0.20, 0.15], "land": [115.0, -7.0, 0.20, 0.15], "step": [170.0, -5.0, 0.07, 0.07], "dash": [260.0, -14.0, 0.26, 0.17],
	"swing": [520.0, -10.0, 0.20, 0.12], "hit": [150.0, -12.0, 0.26, 0.28], "hurt": [330.0, -9.0, 0.32, 0.21], "fall": [200.0, -19.0, 0.55, 0.24],
	"coin": [988.0, 7.0, 0.36, 0.15], "light": [523.0, 12.0, 0.95, 0.17], "start": [660.0, 12.0, 0.26, 0.14]}
const KINDS: Array[String] = ["chirp", "round", "zap", "thump", "puff", "bell", "string", "knock", "notes", "crunch"]
const FLAT: Dictionary = {"coin": "coin", "light": "level_up", "start": "select"}               # these are names of SndBox
const WEIGHTS: Dictionary = {"1": "-3 x1.15", "2": "", "3": "+1 x0.88", "4": "+3 x0.76"}        # a heavy blow stays a heavy one
const WOOD: Array = [[1.0, 1.0, 1.0], [2.76, 0.5, 1.7], [5.4, 0.25, 2.6]]

static var hero: Dictionary = {}                    # lines for SndLayers, changed while they are worn
static var foe: Dictionary = {"as": "foe"}
static var _worn: Dictionary = {}
static var _tested: Dictionary = {}                 # name of SndBox -> its own dB


static func _static_init() -> void:
	wear(MINE)


## Only what differs from now is worked out anew.
static func wear(sounds: Dictionary) -> void:
	for event: String in EVENTS:
		wear_one(event, sounds.get(event))


## how == null: the tested sound again. True if something changed.
static func wear_one(event: String, how: Variant) -> bool:
	if _worn.get(event) == how:
		return false
	if how == null:
		_worn.erase(event)
	else:
		_worn[event] = (how as Dictionary).duplicate()
	var stream: AudioStream = null
	var db := 0.0
	if how != null:
		var s := render(event, how)
		stream = SndChip.stream(s, rate_of(event, how))
		db = minf(linear_to_db(EVENTS[event][3] / maxf(SndChip.loudness(s, rate_of(event, how)), 0.001)), 0.0)
	if FLAT.has(event):
		var id: String = FLAT[event]
		SndBox._read_levels()
		if not _tested.has(id):
			_tested[id] = SndBox._levels.get(id, 0.0)
		SndBox._streams.erase(id)                      # the tested one is loaded again when it is needed
		SndBox._levels[id] = _tested[id]
		if stream != null:
			SndBox.add(id, stream, db)
		return true
	var book := foe if event == "fall" else hero
	var line := "die" if event == "fall" else event
	for w: String in (WEIGHTS if event in ["land", "swing", "hit"] else {"": ""}):
		var key := line + ("_" + w if w != "" else "")
		book.erase(key)
		if stream != null:
			book[key] = ("own_%s %s" % [event, WEIGHTS.get(w, "")]).strip_edges() + (" | tail_" + w if event == "hit" else "")
	if stream != null:
		SndLayers.add("own_" + event, stream, db)
	elif event in ["swing", "hit"]:
		GameArmory.voice(hero)                         # that of his weapon again
	return true


## Once, by itself, as the game plays it: the blow meets the foe of this game, and a blade is laid so far ahead that its beginning is heard.
static func hear(event: String) -> void:
	if FLAT.has(event):
		SndBox.play(FLAT[event], null, 0.0)
		return
	var how := {"weight": 2, "material": GameData.FOE.material}
	var early := 0.0
	if event == "swing":
		for l in SndLayers.layers(SndLayers.line(event, how, hero)):
			early = maxf(early, SndLayers.BEFORE + SndParts.ALL.get(l.part, {}).get("peak", 0.0) * 64.0)
	SndLayers._get_me()._lay("die" if event == "fall" else event, how, null, Engine.get_physics_frames() + ceili(early), null, foe if event == "fall" else hero)


static func rate_of(event: String, how: Dictionary) -> int:
	return 44100 if EVENTS[event][2] * _long(how) < 0.4 else 22050          # long ones cost too much time otherwise, and lose little


static func _long(how: Dictionary) -> float:
	return pow(2.6, (float(how.long) - 50.0) / 50.0)


## The samples of one sound.
static func render(event: String, how: Dictionary) -> PackedFloat32Array:
	var at: Array = EVENTS[event]
	var hz: float = clampf(at[0] * pow(2.0, (float(how.high) - 50.0) / 25.0), 30.0, 6000.0)
	var to: float = clampf(hz * pow(2.0, (at[1] + (float(how.slide) - 50.0) * 0.48) / 12.0), 25.0, 9000.0)
	var n: float = at[2] * _long(how)
	var rough := maxf(float(how.rough) - 50.0, 0.0) / 50.0
	var soft := maxf(50.0 - float(how.rough), 0.0) / 50.0
	var rate := rate_of(event, how)
	var voices := _voices(how.kind, hz, to, n)
	if rough > 0.0:
		for v: Dictionary in voices:
			v.drive = float(v.get("drive", 0.0)) + rough * 3.0
		voices.append({"wave": "noise", "f0": minf(hz * 14.0, 15000.0), "f1": minf(to * 6.0, 9000.0), "len": n, "decay": 4.0 / n, "vol": rough * 0.7, "hp": 200.0})
	var out := SndChip.silence(n, rate)
	for v in voices:
		SndTone.voice(out, rate, v)
	if soft > 0.0:                                  # the edges are taken off
		var k := 1.0 - exp(-TAU * lerpf(9000.0, maxf(hz * 1.2, 350.0), sqrt(soft)) / rate)
		var low := 0.0
		for i in out.size():
			low += (out[i] - low) * k
			out[i] = low
	return SndChip.finish(out, rate, at[3], rough * 2.0)


## Four notes that belong together, the wider the more it slides, and down if it falls.
static func _steps(half_notes: float) -> Array:
	var wide := absf(half_notes)
	var up: Array = [0, 7, 12, 19] if wide > 18.0 else [0, 4, 7, 12] if wide > 7.0 else [0, 2, 4, 7]
	return up if half_notes >= 0.0 else [up[3], up[2], up[1], up[0]]


## hz .. to: where the pitch begins and ends. n: seconds.
static func _voices(kind: String, hz: float, to: float, n: float) -> Array[Dictionary]:
	var bend := 4.0 / n
	match kind:
		"round": return [{"wave": "sine", "f0": hz, "f1": to, "bend": bend, "len": n, "attack": 0.008, "decay": 3.0 / n}, {"wave": "tri", "f0": hz * 2.0, "f1": to * 2.0, "bend": bend, "len": n * 0.7, "attack": 0.008, "decay": 5.0 / n, "vol": 0.3}]
		"zap": return [{"wave": "saw", "f0": hz * 3.0, "f1": to, "bend": bend * 2.5, "len": n, "decay": 3.5 / n, "lp": 9000.0, "lp1": 1200.0}, {"wave": "pulse", "f0": hz * 3.02, "f1": to * 0.5, "bend": bend * 2.5, "duty": 0.2, "len": n * 0.6, "decay": 6.0 / n, "vol": 0.5}]
		"thump": return [{"wave": "sine", "f0": hz * 1.2, "f1": to * 0.5, "bend": bend * 2.0, "len": n, "decay": 3.5 / n, "vol": 1.5}, {"wave": "noise", "f0": 9000.0, "f1": 2500.0, "bend": 40.0, "len": minf(n, 0.04), "attack": 0.0006, "decay": 80.0, "vol": 0.8, "hp": 500.0}]
		"puff": return [{"wave": "noise", "f0": 16000.0, "f1": 9000.0, "len": n, "attack": n * 0.18, "decay": 4.0 / n, "lp": hz * 9.0, "lp1": to * 6.0, "bend": bend, "hp": hz * 0.7}]
		"bell": return [{"wave": "bell", "f0": hz, "len": n, "decay": 4.0 / n}, {"wave": "bell", "f0": to, "at": n * 0.22, "len": n * 0.78, "decay": 4.5 / n, "vol": 0.9}]
		"string": return [{"wave": "wire", "f0": hz, "len": n, "decay": 3.0 / n, "bright": 0.6}, {"wave": "wire", "f0": minf(to, 7500.0), "at": n * 0.22, "len": n * 0.78, "decay": 3.0 / n, "bright": 0.6, "vol": 0.9}]
		"knock": return [{"wave": "modes", "modes": WOOD, "f0": hz * 1.5, "len": n, "decay": 14.0 / n}, {"wave": "modes", "modes": WOOD, "f0": to * 1.5, "at": n * 0.3, "len": n * 0.7, "decay": 14.0 / n, "vol": 0.7},
			{"wave": "noise", "f0": 12000.0, "f1": 4000.0, "bend": 40.0, "len": minf(n, 0.02), "attack": 0.0006, "decay": 120.0, "vol": 0.5, "hp": 800.0}]
		"notes": return [{"wave": "pulse", "f0": hz, "duty": 0.25, "arp": _steps(12.0 * log(to / hz) / log(2.0)), "arp_hz": 4.2 / n, "len": n, "decay": 1.6 / n, "sustain": 0.2}, {"wave": "tri", "f0": hz * 0.5, "len": n, "decay": 3.0 / n, "vol": 0.5}]
		"crunch": return [{"wave": "noise", "f0": minf(hz * 20.0, 14000.0), "f1": minf(to * 6.0, 9000.0), "bend": bend * 2.0, "len": n, "attack": 0.001, "decay": 4.5 / n, "vol": 1.1}, {"wave": "pulse", "f0": hz * 0.6, "f1": to * 0.4, "bend": bend * 2.0, "duty": 0.35, "len": n * 0.6, "decay": 6.0 / n, "vol": 0.7, "drive": 1.5}]
	return [{"wave": "pulse", "f0": hz, "f1": to, "bend": bend, "duty": 0.5, "duty1": 0.2, "len": n, "decay": 3.0 / n}]                 # chirp
