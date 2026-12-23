extends TestKit
## The great moments of The Held Moon in the very step they happen: what is seen, heard and thrown by a twelfth blow, two porters that fight,
## stone that falls into the lake in time with the music, the four turns of the key, and her whole figure in the picture. Played once by one
## who knows it.

var game: HmGame
var _out: Array[String] = []           # steps in which something of her was outside the picture
var _swing := Vector2.ZERO             # how far the moon went to both sides since the last twelfth blow
var _since: int = -1
var _taken: Dictionary = {}            # porter -> hits it took in the fight of two
var _warned: int = 0                   # fists lifted in it
var _was: Dictionary = {}
var _stones: int = 0
var _in_air: int = 0                   # steps of this turn of the key that both her feet are off the ground
var _off_wall: int = 0
var _side: int = 1                     # of the blade on which she is


func run() -> void:
	SndBand.follow = false
	SndLayers.keep = 4000
	game = load("res://games/held_moon/main.tscn").instantiate()
	root.add_child(game)
	game.clock.struck.connect(_blow)
	game.things.landed.connect(_stone)
	game.beat_began.connect(_beat)
	HmBot.play(game, "good")
	_count_hits()
	while game.beat != "end" and game.steps < 62 * 60:
		await physics_frame
		_look()
		if game.beat == "key":
			_turn()
	_turn()
	await _night()
	check(_off_wall == 0, "the room stands where the camera is, and what the game hangs on its walls stays there, also when all shakes: %d steps not" % _off_wall)
	check(game.beaten == 3 and _stones == HmThings.TOPS.size(), "all of it was seen: %d blows, %d stones" % [game.beaten, _stones])
	check(_out.is_empty(), "her whole figure, as it is drawn, is in the picture in every step: %d not %s" % [_out.size(), _out.slice(0, 5)])
	game.free()
	SndLayers.keep = 40


func _count_hits() -> void:
	game.hero.moved.connect(func(what: String, how: Dictionary) -> void:
		if what == "hit" and game.beat == "two":
			_taken[how.other] = _taken.get(how.other, 0) + 1)


func _blow(at: Vector2, dir: int) -> void:
	var n := game.beaten                   # the game has heard it first
	var h := game.hero
	var steel := h.blade()
	check(game.view.world.get_children().any(func(c: Node) -> bool: return c is FxCrescent), "blow %d: the great crescent hangs in the world in this step" % n)
	check(SndBand._me._silent > SndBand._me.clock, "blow %d: the music has stopped" % n)
	check(signf(game.swing_v) == dir and absf(game.swing_v) > 0.02, "blow %d: the moon is let go: %.3f" % [n, game.swing_v])
	check((at.x - h.position.x) * dir > 50.0 and (at.x - h.position.x) * dir < 90.0, "blow %d: it lands %d px in front of her" % [n, (at.x - h.position.x) * dir])
	check(Geometry2D.get_closest_point_to_segment(at, steel[0], steel[1]).distance_to(at) < 3.0, "blow %d: ... on the steel" % n)
	_swing = Vector2.ZERO
	_since = 0


func _stone(i: int, at: Vector2) -> void:
	_stones += 1
	var late := posmod(SndBand._me.at + 7, 15) - 7
	check(absi(late) <= 1, "stone %d lands on the half beat: %d steps beside it" % [i + 1, late])
	check(game.view.world.get_children().any(func(c: Node) -> bool: return c is FxSplash and c.t == 0 and absf(c.position.x - at.x) < 1.0), "stone %d: the water goes up" % (i + 1))
	check(game.room._pulse_age == 0 and absf(game.room._pulse.x - at.x) < 1.0, "stone %d: light goes over all that stands near" % (i + 1))
	var s: Dictionary = SndLayers.history[-1] if not SndLayers.history.is_empty() else {}
	check(s.get("event", "") == "splash" and s.get("parts", []).size() >= 3, "stone %d: and it is heard: %s" % [i + 1, s.get("line", "nothing")])


func _beat(name_: String) -> void:
	if name_ == "calm":
		check(_taken.size() == 2 and _taken.values().min() >= 2, "each of the two porters takes blows of its own: %s" % [_taken.values()])
		check(_warned >= 2, "and they lift their fists %d times" % _warned)
		check(game.marks.calm - game.marks.silence > 9 * 60, "the fight of two is no matter of one blow: %.1f s" % ((game.marks.calm - game.marks.silence) / 60.0))


func _look() -> void:
	if _since >= 0 and ActStep.running():
		_since += 1
		_swing = Vector2(minf(_swing.x, game.room.light.swing), maxf(_swing.y, game.room.light.swing))
		if _since == 240:
			check(_swing.x < -0.15 and _swing.y > 0.15, "after the blow the moon swings to both sides: %.2f %.2f" % [_swing.x, _swing.y])
	var left: int = game.room.view.position.x
	if game.steps > 1 and (left != roundi(game.camera.position.x) or roundi(game.dial.position.x) - left != -game.room.layers[0].shift.x):
		_off_wall += 1
	if game.beat == "two":
		for p in game.porters:
			var now := [p.st, p.hurt.on]
			if is_instance_valid(p) and _was.get(p, []) != now:
				_warned += int(p.st == "warn")
				_was[p] = now
				if p.modulate != Color.WHITE:
					check(false, "a porter that fights is still dark")
	if game.beat in ["black", "key", "end"] or not game.hero.visible:
		return
	var seen := Rect2(game.camera.corner, HmGame.PICTURE)
	var points := game.hero.look_points()
	for name_: String in ["head", "hand", "foot_l", "foot_r"]:
		if points.has(name_) and game.beat != "free" and not seen.grow(-14 if name_ == "head" else -2).has_point(points[name_]):
			_out.append("%s %d: %s %s" % [game.beat, game.steps, name_, (points[name_] - seen.position).round()])


func _turn() -> void:
	var act: Dictionary = game.hero.act
	if act.is_empty():                     # its first step is still to come
		return
	_in_air += int(act.phase == "active")
	var steel: Vector2 = game.hero.look_points().tip
	if game.key.since <= HmKey.HIT and absf(steel.x - HmThings.KEY_X) > 3.0:
		check(false, "turn %d: the blade stays in the lock: %d px beside it" % [game.key.turns + 1, steel.x - HmThings.KEY_X])
	if game.key.since != HmKey.HIT or game.key.turns == 0:
		return
	var n := game.key.turns
	check(_in_air >= 8 and act.facing == -_side, "turn %d: she vaults round the blade, %d steps in the air, and comes down on the other side" % [n, _in_air])
	_in_air = 0
	_side = act.facing
	var rings: Array = game.view.world.get_children().filter(func(c: Node) -> bool: return c is FxSplash and c.words.high == 0 and c.t == 0)
	check(rings.size() >= 1 and rings[0].words.reach > 200, "turn %d: a ring of light runs %d px over the lake" % [n, rings[0].words.reach if not rings.is_empty() else 0])
	check(SndLayers.history[-1].event == "click" and SndLayers.history[-1].parts.size() >= 4, "turn %d: iron is heard: %s" % [n, SndLayers.history[-1].line])
	check(game.room._pulse_age <= 1, "turn %d: light goes over the stones" % n)
	check(is_equal_approx(game.dial.turned, n / 4.0), "turn %d: the far hand goes on" % n)
	check((SndBand._me._silent > SndBand._me.clock) == (n == 4), "turn %d: the music %s" % [n, "ends with the last chord" if n == 4 else "goes on"])


## What is left: the moon behind the far dial, its gold on the lake up to her, all windows lit; and the music comes back.
func _night() -> void:
	for i in 260:
		await physics_frame
		if i == 20:
			check(game.room.light.power > 1.0, "with the last turn all is bright, and stays so for a while: %.1f" % game.room.light.power)
	var moon: float = game.room.light.on_layer(0.9).x - game.camera.corner.x * 0.9
	var dial: float = game.dial.position.x + HmDial.AT.x - game.camera.corner.x
	check(absf(moon - dial) < 8.0, "the moon stands behind the far dial: %d px beside it" % (moon - dial))
	check(game.dial._windows == HmDial.WINDOWS.size() * HmDial.EVERY and game.dial._shown == 1.0, "every window is lit, and the gold comes over the whole lake")
	check(SndBand.on() and SndBand._me._silent < 0, "the music has come back")
	check(game.hero.act.is_empty() and game.title.visible, "she stands and looks, beside the name")
