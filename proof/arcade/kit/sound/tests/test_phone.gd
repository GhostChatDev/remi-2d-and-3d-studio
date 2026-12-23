extends TestKit
## Shots and explosions, and the rule that the small loudspeaker of a phone must carry every loud sound.


func run() -> void:
	_phone()
	_blasts()


## A phone gives nothing under 200 Hz: what is loud needs a third of its strength above that, or a cannon is a click there.
func _phone() -> void:
	var weak: Array[String] = []
	var seen := 0
	SndLayers._get_me()._rng.seed = 7
	for id: String in SndLayers.TABLE:
		if SndLayers.TABLE[id] == "":
			continue
		var how := {"material": "stone", "ground": "stone", "blade": "edge"}
		var words := id.split("_")
		for w in words:
			if w.is_valid_int():
				how.weight = int(w)
		SndLayers._get_me()._voices.clear()
		SndLayers._get_me()._lay(id, how, null, Engine.get_physics_frames(), null, how)
		var f := SndEar.facts(SndEar.mix(SndLayers.history[-1], 1.4))
		if f.loud >= 0.2:
			seen += 1
			if f.phone < 0.35:
				weak.append("%s %.2f" % [id, f.phone])
	check(seen > 12 and weak.is_empty(), "%d loud sounds in layers keep 35 %% of their strength between 200 and 4,000 Hz %s" % [seen, weak])
	weak.clear()
	for id: String in SndFx.ALL:
		var wav: AudioStreamWAV = load(SndFx.path(id))
		var f := SndEar.facts(_samples(wav), wav.mix_rate)
		if f.loud >= 0.2 and f.phone < 0.35:
			weak.append("%s %.2f" % [id, f.phone])
	check(weak.is_empty(), "and so do the ready effects %s" % [weak])


func _samples(wav: AudioStreamWAV) -> PackedFloat32Array:
	var play := wav.instantiate_playback()
	play.start(0.0)
	var out: PackedFloat32Array = []
	for v in play.mix_audio(AudioServer.get_mix_rate() / wav.mix_rate, int(wav.get_length() * wav.mix_rate)):
		out.append(v.x)
	return out


func _blasts() -> void:
	SndLayers.history.clear()
	SndBox.counts.clear()
	SndBox.play("blast_fuel", Vector2(300, 200))
	check(not SndLayers.history.is_empty() and SndLayers.history[-1].line == SndLayers.TABLE.blast_fuel, "SndBox.play(\"blast_fuel\") is the fire of the table")
	check(SndBox.count("blast_fuel") == 1, "and it is counted once")
	var had := {}
	for kind: String in ["ground", "air", "fuel", "metal", "water", "small"]:
		had[SndLayers.line("blast", {"kind": kind})] = true
	check(had.size() == 6, "six kinds of explosions, six lines")
	had.clear()
	for kind: String in ["rifle", "scatter", "cannon", "bow", "beam", "charged"]:
		had[SndLayers.line("shot", {"kind": kind})] = true
	check(had.size() == 6 and not SndLayers.line("shot", {}) in had, "six kinds of shots, and a plain one")
