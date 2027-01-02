extends TestKit
## Own sounds (game/sounds.gd): every kind at every end of its dials is a clean sound, the running game wears it, and the tested one comes back.
## For the ear: `-- out=<folder>` writes some of them as wav.

const Choices := preload("res://remi/choices.gd")

var limits := Choices.new()
var game: RemiBridge


func run() -> void:
	_same_words()
	_all_clean()
	_each_different()
	_never_nothing()
	await _worn()
	await _back()
	_as_in_the_game()


func _same_words() -> void:
	check(limits.all.noises.keys() == GameSounds.EVENTS.keys() and limits.all.kinds.keys() == GameSounds.KINDS, "the page offers the sounds and kinds that sounds.gd can make")


static func _how(kind: String, high: int = 50, long: int = 50, slide: int = 50, rough: int = 50) -> Dictionary:
	return {"kind": kind, "high": high, "long": long, "slide": slide, "rough": rough}


func _all_clean() -> void:
	var bad := PackedStringArray()
	var slowest := 0.0
	for event: String in GameSounds.EVENTS:
		for kind: String in GameSounds.KINDS:
			for how: Dictionary in ([_how(kind)] if event not in ["step", "hit"] else [_how(kind), _how(kind, 0, 0, 0, 0), _how(kind, 100, 0, 100, 100), _how(kind, 0, 50, 100, 100), _how(kind, 100, 50, 0, 0)]):
				var from := Time.get_ticks_usec()
				var s := GameSounds.render(event, how)
				slowest = maxf(slowest, (Time.get_ticks_usec() - from) / 1000.0)
				var top := SndChip.peak(s)
				if is_nan(top) or top < 0.3 or top > 0.96 or absf(s[0]) > 0.02 or absf(s[-1]) > 0.02 or s.size() < 400:
					bad.append("%s %s %s: peak %.2f, %d samples" % [event, kind, how.values().slice(1), top, s.size()])
	check(bad.is_empty(), "every kind at every place is a clean sound: loud enough, not over the edge, silent at both ends %s" % [bad])
	print("    the slowest took %.0f ms" % slowest)


## A dial that one turns has to be heard: pitch, length, slide and edge each change the sound.
func _each_different() -> void:
	var same := PackedStringArray()
	for kind: String in GameSounds.KINDS:
		var middle := GameSounds.render("jump", _how(kind))
		for i in 4:
			for v: int in [0, 100]:
				var dials := [50, 50, 50, 50]
				dials[i] = v
				var other := GameSounds.render("jump", _how(kind, dials[0], dials[1], dials[2], dials[3]))
				var far := 0.0
				for k in mini(middle.size(), other.size()):
					far += absf(middle[k] - other[k])
				if far / mini(middle.size(), other.size()) < 0.01:
					same.append("%s dial %d at %d" % [kind, i, v])
	check(same.is_empty(), "every dial changes every kind %s" % [same])


## All dials at any place: numbers all through, or the browser gets a sound that is none.
func _never_nothing() -> void:
	var bad := PackedStringArray()
	for kind: String in GameSounds.KINDS:
		for corner in 16:
			var how := _how(kind, 100 * (corner & 1), 50 * (corner & 2), 25 * (corner & 4), 100 * int(corner > 7))
			for event: String in ["swing", "coin"]:
				var s := GameSounds.render(event, how)
				var sum := 0.0
				for x in s:
					sum += x
				if is_nan(sum) or is_inf(sum) or not SndChip.peak(s) > 0.3:
					bad.append("%s %s %s" % [event, kind, how.values().slice(1)])
	check(bad.is_empty(), "every kind with all dials at their ends is a sound that can be played %s" % [bad])


func _choose(noises: Dictionary) -> void:
	var c: Dictionary = game.mine.duplicate(true)
	c.noises = noises
	game.hear(JSON.stringify({"do": "choose", "choices": c}))
	for i in 30:
		await physics_frame


func _worn() -> void:
	game = load("res://game/main.tscn").instantiate()
	get_root().add_child(game)
	await physics_frame
	var tested := SndBox._stream("coin")
	check(GameSounds.hero == _tested_voice() and GameSounds.foe == {"as": "foe"} and SndLayers.line("jump", {}, GameSounds.hero).begins_with("push"), "at first everything sounds as tested")
	await _choose({"jump": _how("zap"), "hit": _how("bell"), "fall": _how("crunch"), "coin": _how("bell"), "light": _how("notes", 50, 100)})
	check(SndLayers.line("jump", {"kind": "wall"}, GameSounds.hero) == "own_jump" and SndLayers.line("hit", {"weight": 4, "material": "cloth"}, GameSounds.hero) == "own_hit +3 x0.76 | tail_4", "the hero jumps and hits with his own sounds, a heavy blow deeper")
	check(SndLayers.line("die", {}, GameSounds.foe) == "own_fall" and SndLayers.line("die", {}, GameSounds.hero) != "own_fall", "and a foe falls with its own")
	check(SndBox._stream("coin") != tested and SndLayers.problems(GameSounds.hero).is_empty() and SndLayers.problems(GameSounds.foe).is_empty(), "coins too, and every line can sound")
	SndLayers.history.clear()
	game.play()
	for i in 20:
		await physics_frame
	Input.action_press("act_jump")
	for i in 6:
		await physics_frame
	Input.action_release("act_jump")
	check(SndLayers.history.any(func(h: Dictionary) -> bool: return h.event == "jump" and h.line == "own_jump"), "it is heard when he jumps")
	game.said.clear()
	game.hear(JSON.stringify({"do": "hear", "sound": "hit"}))
	game.hear(JSON.stringify({"do": "hear", "sound": "step"}))
	game.hear(JSON.stringify({"do": "hear", "sound": "nothing"}))
	var told := game.said.filter(func(w: Dictionary) -> bool: return w.e == "noise")
	var long := _how("bell", 0, 100, 0, 100)
	await _choose({"light": long})
	var from := Time.get_ticks_usec()
	GameSounds.render("light", long)
	var once := Time.get_ticks_usec() - from
	from = Time.get_ticks_usec()
	game.hear(JSON.stringify({"do": "hear", "sound": "light"}))
	var heard := Time.get_ticks_usec() - from
	check(heard < once / 3 and game.said.back().wave.max() > 40, "to hear one that is worn does not work it out again: %.0f ms, the work takes %.0f" % [heard / 1000.0, once / 1000.0])
	check(told.size() == 2 and told[0].own and told[0].wave.size() == 72 and told[0].wave.max() > 30 and not told[1].own and told[1].wave.is_empty(), "the page can hear one by itself and gets its line")


func _back() -> void:
	await _choose({"hit": _how("bell")})
	var expected := _tested_voice()
	for i in 4:
		expected["hit_%d" % (i + 1)] = GameSounds.hero.get("hit_%d" % (i + 1), "gone")
	check(range(1, 5).all(func(i: int) -> bool: return str(GameSounds.hero.get("hit_%d" % i, "")).begins_with("own_hit")) and GameSounds.hero == expected and GameSounds.foe == {"as": "foe"} and SndBox._stream("coin").resource_path.ends_with("coin.wav"), "one sound stays, the others are the tested ones again")
	await _choose({"jump": {"kind": "boom"}, "horn": _how("bell")})
	check(GameSounds.hero == _tested_voice(), "of broken sounds none comes in")


## As tested: nothing of one's own, only what the weapon in his hand brings (the pencil of Remi has its own swing and hit).
func _tested_voice() -> Dictionary:
	return GameArmory.voice({})


## Who presses "Hear it" hears what the game plays: the blow meets the foe of this game, and a blade begins at its beginning.
func _as_in_the_game() -> void:
	var foe: Dictionary = {"weight": 2, "material": GameData.FOE.material}
	for own: bool in [false, true]:
		GameSounds.wear({"swing": _how("knock"), "hit": _how("knock"), "fall": _how("knock")} if own else {})
		SndLayers.history.clear()
		for event: String in ["hit", "fall", "swing"]:
			GameSounds.hear(event)
		var lines := SndLayers.history.map(func(h: Dictionary) -> String: return h.line)
		check(lines[0] == SndLayers.line("hit", foe, GameSounds.hero) and lines[1] == SndLayers.line("die", foe, GameSounds.foe), "%s: a hit and a falling foe sound as in the game %s" % ["own" if own else "tested", lines.slice(0, 2)])
		var late: Array = SndLayers.history[2].parts.map(func(part: Dictionary) -> float: return part.start - SndLayers.history[2].step)
		check(late.min() >= 0.0 and late.max() < 12.0, "%s: and a swing is heard from its beginning %s" % ["own" if own else "tested", late])
	GameSounds.wear({})
