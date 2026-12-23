extends TestKit
## The air of a place: beds without a seam, single sounds that never come in time, one hall for all effects.


func run() -> void:
	_beds()
	await _rooms()


func _beds() -> void:
	check(FileAccess.get_file_as_bytes(SndAir.FILE).size() < 1000000, "the air of all rooms: %.2f MB" % (FileAccess.get_file_as_bytes(SndAir.FILE).size() / 1000000.0))
	var bank: SndBank = load(SndAir.FILE)
	check(bank.made_from == hash([SndAir.BEDS, SndAir.DOTS]), "air.res is made from these recipes; else: make_sounds.gd -- air")
	for r: String in SndAir.ROOMS:
		check(bank.sounds.has("bed " + SndAir.ROOMS[r].bed) and SndAir.ROOMS[r].dots.keys().all(func(d: String) -> bool: return bank.sounds[d].size() == SndAir.DOTS[d].kin), "%s has its bed and its single sounds" % r)
	var both := SndAir.bed("hearth")
	var s: PackedFloat32Array = both[0]
	var usual := 0.0
	for i in range(2, s.size()):
		usual = maxf(usual, absf(s[i] - 2.0 * s[i - 1] + s[i - 2]))
	check(absf(s[0] - 2.0 * s[-1] + s[-2]) < usual * 0.6, "a bed comes round without a click")
	check(s.size() == SndAir.TURN * SndAir.RATE and both[1] != s, "it is as long as it says, and both sides differ")


func _rooms() -> void:
	SndAir.history.clear()
	SndAir.room("cave")
	await frames(700)
	var drips := SndAir.history.filter(func(h: Dictionary) -> bool: return h.what == "drip")
	check(SndAir.now == "cave" and drips.size() >= 3, "in a cave it drips: %d times in 12 s" % drips.size())
	var gaps := {}
	for i in range(1, drips.size()):
		gaps[drips[i].step - drips[i - 1].step] = true
	check(gaps.size() == drips.size() - 1, "never at the same distance twice: %s" % [gaps.keys()])
	check(range(1, drips.size()).all(func(i: int) -> bool: return drips[i].brother != drips[i - 1].brother), "and not the same drop twice in a row")
	SndAir.room("cathedral")
	SndAir.room("street")
	await frames(130)
	var bus := AudioServer.get_bus_index("Sfx")
	var halls := range(AudioServer.get_bus_effect_count(bus)).filter(func(i: int) -> bool: return AudioServer.get_bus_effect(bus, i) is AudioEffectReverb)
	check(halls.size() == 1, "two rooms after each other: still one hall")
	near(AudioServer.get_bus_effect(bus, halls[0]).wet, SndAir.ROOMS.street.hall[2], 0.01, "and it is that of the second")
	SndAir.room("")
	await frames(120)
	near(AudioServer.get_bus_effect(bus, halls[0]).wet, 0.0, 0.01, "no room, no hall")
	var before := SndAir.history.size()
	await frames(400)
	check(SndAir.history.size() == before, "and no sound out of nowhere")
