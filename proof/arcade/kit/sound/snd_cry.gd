class_name SndCry
extends RefCounted
## The voice of a beast from its name: every name has its own, always the same one, because the name throws the dice.
##   SndCry.play("mossback", place)                      it calls; also "hurt", "die", "rage":  SndCry.play("mossback", place, "hurt")
##   var stream := SndCry.of("mossback", "die", {"size": 0.5})              the sound itself; fields win over the dice: size, f0, rough, kind
## size: 1 = a man, 0.4 a dragon, 2 a rat. kind: KINDS. A big one is slow and deep, a small one quick and high, so a player hears what comes.

const KINDS: Dictionary = {                  # how big such a beast is, its pitch at size 1, vowels it goes through, how the pitch bends (half notes), how often it repeats itself, and its throat
	"roar": {"size": [0.35, 0.8], "f0": 95.0, "mouth": ["o", "a"], "bend": -4.0, "again": [1, 1], "len": 0.95, "rough": 0.9, "push": 0.9, "breath": 2.6, "drive": 1.8},
	"growl": {"size": [0.4, 1.0], "f0": 85.0, "mouth": ["u", "r"], "bend": -2.0, "again": [1, 2], "len": 0.7, "rough": 1.0, "push": 0.75, "breath": 1.2, "drive": 1.2},
	"howl": {"size": [0.8, 1.5], "f0": 270.0, "mouth": ["u", "o"], "bend": 7.0, "again": [1, 1], "len": 1.25, "rough": 0.08, "push": 0.35, "breath": 0.6, "drive": 0.4},
	"bark": {"size": [0.7, 1.4], "f0": 210.0, "mouth": ["a", "o"], "bend": -5.0, "again": [2, 3], "len": 0.17, "rough": 0.6, "push": 1.0, "breath": 1.3, "drive": 1.4},
	"screech": {"size": [1.0, 2.0], "f0": 430.0, "mouth": ["i", "e"], "bend": -7.0, "again": [1, 2], "len": 0.55, "rough": 0.55, "push": 1.0, "breath": 3.0, "drive": 2.2},
	"chatter": {"size": [1.3, 2.3], "f0": 330.0, "mouth": ["e", "i"], "bend": 3.0, "again": [4, 7], "len": 0.07, "rough": 0.25, "push": 0.9, "breath": 0.9, "drive": 0.8},
	"gurgle": {"size": [0.5, 1.2], "f0": 120.0, "mouth": ["u", "o"], "bend": 2.0, "again": [3, 5], "len": 0.16, "rough": 0.7, "push": 0.4, "breath": 0.8, "drive": 0.6},
}
const WORDS: Dictionary = {                  # a word in the name says more than the dice: kind, size
	"rat": ["chatter", 2.1], "imp": ["chatter", 1.8], "bat": ["screech", 2.0], "bird": ["screech", 1.7], "crow": ["screech", 1.5], "wolf": ["howl", 0.95], "hound": ["bark", 0.9], "dog": ["bark", 1.1],
	"drake": ["roar", 0.45], "dragon": ["roar", 0.36], "giant": ["roar", 0.5], "golem": ["growl", 0.42], "bear": ["growl", 0.55], "boar": ["growl", 0.75], "toad": ["gurgle", 0.7], "frog": ["gurgle", 1.1],
	"worm": ["gurgle", 0.55], "spider": ["chatter", 1.4], "ghost": ["howl", 1.15], "stag": ["roar", 0.75], "slime": ["gurgle", 0.9],
}
const MOODS: Dictionary = {                  # what becomes of its call: how high, how long, how loud
	"call": {"up": 0.0, "long": 1.0, "loud": 0.22}, "hurt": {"up": 4.0, "long": 0.42, "loud": 0.22},
	"die": {"up": 1.0, "long": 1.7, "loud": 0.25}, "rage": {"up": 2.0, "long": 1.3, "loud": 0.32},
}
const RATE: int = 24000

static var _made: Dictionary = {}


static func play(name_: String, at: Variant = null, mood: String = "call", more: Dictionary = {}) -> void:
	var id := "cry %s %s %s" % [name_, mood, more]
	if not SndBox._streams.has(id):
		SndBox.add(id, of(name_, mood, more))
	SndBox.play(id, at, 0.05)


static func of(name_: String, mood: String = "call", more: Dictionary = {}) -> AudioStreamWAV:
	var key := "%s %s %s" % [name_, mood, more]
	if not _made.has(key):
		_made[key] = SndChip.stream(render(name_, mood, more), RATE)
	return _made[key]


## What the dice say for a name.
static func nature(name_: String, more: Dictionary = {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name_)
	var kind: String = more.get("kind", KINDS.keys()[rng.randi() % KINDS.size()])
	var size := lerpf(KINDS[kind].size[0], KINDS[kind].size[1], rng.randf())
	for word: String in WORDS:
		if word in name_.to_lower().replace("-", " ").replace("_", " ").split(" ") and not more.has("kind"):
			kind = WORDS[word][0]
			size = WORDS[word][1] * rng.randf_range(0.92, 1.09)
	var out := {"kind": kind, "size": size, "f0": KINDS[kind].f0 * pow(size, 1.25) * rng.randf_range(0.82, 1.2), "twist": rng.randf_range(-1.0, 1.0), "again": rng.randf(), "throat": rng.randf_range(0.7, 1.2)}
	if more.has("size") and not more.has("f0"):
		out.f0 *= pow(more.size / size, 1.25)
	return out.merged(more, true)


static func render(name_: String, mood: String = "call", more: Dictionary = {}) -> PackedFloat32Array:
	var n := nature(name_, more)
	var k: Dictionary = KINDS[n.kind]
	var m: Dictionary = MOODS[mood]
	var slow := pow(1.0 / n.size, 0.45)                         # great lungs, long breath
	var times: int = lerpi_(k.again[0], k.again[1], n.again) if mood != "hurt" else 1
	var one: float = k.len * slow * (m.long if times == 1 else minf(m.long, 1.2)) * (1.0 + 0.2 * n.twist)
	var gap := one * 1.25
	var out := SndChip.silence(one + gap * (times - 1) + 0.12, RATE)
	for i in times:
		var way := i / maxf(times - 1.0, 1.0)
		var up: float = m.up + n.twist * 1.5 * way - (5.0 * way if mood == "die" else 0.0)
		var hz: float = n.f0 * pow(2.0, up / 12.0)
		var fall: float = k.bend * (1.0 + 0.3 * n.twist) - (6.0 if mood == "die" else 0.0)
		for throat in 2:                                        # two folds that do not agree: no man sounds like this
			SndMouth.sing(out, RATE, {"at": i * gap, "len": one, "f0": hz * (1.0 if throat == 0 else 1.0 + 0.027 * n.throat), "f1": hz * pow(2.0, fall / 12.0), "bend": 2.2 / one, "arch": absf(k.bend) * 0.35,
				"vowel": k.mouth[0], "vowel1": k.mouth[1], "size": n.size * (1.0 if throat == 0 else 1.06), "push": k.push, "breath": k.breath * (1.6 if mood == "die" else 1.0), "rough": minf(k.rough * n.throat, 1.0),
				"attack": minf(0.04 * slow, one * 0.3), "release": one * 0.45, "vol": 1.0 - 0.4 * way, "seed": hash(name_) + i * 7 + throat})
	if k.drive > 0.0:
		var top := maxf(SndChip.peak(out), 0.001)
		for i in out.size():
			out[i] = tanh(out[i] / top * (1.0 + k.drive))
	SndDesk.filter(out, "low cut", 130.0, 0.7, 0.0, RATE)                 # what only shakes the floor is taken away, or a phone hears nothing
	SndDesk.filter(out, "bell", 1100.0, 0.6, 5.0, RATE)
	return SndChip.finish(out, RATE, m.loud)


static func lerpi_(a: int, b: int, k: float) -> int:
	return mini(a + int(k * (b - a + 1)), b)
