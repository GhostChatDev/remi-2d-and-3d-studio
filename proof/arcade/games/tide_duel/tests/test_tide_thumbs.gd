extends TestKit
## Tide Duel on a phone: the scene as it stands alone, a wide window, and nothing but fingers on the glass, from the title to a won match.
## The thumbs see what a player sees (who is near, is a blow coming) and touch only the places where buttons are painted.
## Run it with --fixed-fps 20 too: a slow phone reckons three steps for one picture, and no tap may be lost.

const PHONE := Vector2i(1170, 540)

var g: TduGame
var down: Dictionary = {}              # finger -> where


func touch(finger: int, at: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = root.get_final_transform() * at
	e.pressed = on
	Input.parse_input_event(e)


func finger(which: int, at: Variant) -> void:
	if down.has(which) and (at == null or not (down[which] as Vector2).is_equal_approx(at)):
		touch(which, down[which], false)
		down.erase(which)
	elif at != null and not down.has(which):
		touch(which, at, true)
		down[which] = at


func dab(at: Vector2) -> void:
	touch(0, at, true)
	await frames(4)
	touch(0, at, false)
	await frames(4)


func on_menu(word: String) -> Vector2:
	return g.menu._from() + g.menu._place(g.menu.words.find(word)).get_center() * g.menu._big()


func button(code: int) -> Vector2:
	for b: Dictionary in TchPad._one.spots.buttons:
		if b.code == code:
			return b.at
	check(false, "a button for %d is on the glass" % code)
	return Vector2.ZERO


func run() -> void:
	TduBook.open(TideBook)
	DisplayServer.window_set_size(PHONE)
	root.size = PHONE
	TduSave.path = "user://tide_duel_thumbs.json"
	DirAccess.remove_absolute(TduSave.path)                # nothing left of the last time
	g = (load("res://games/tide_duel/main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await frames(20)
	check(g.stage.view.size == Vector2i(2340, 1080), "a wide phone gets a wide picture: %s" % g.stage.view.size)
	await dab(on_menu(TduGame.DUEL))
	check(TchPad.fingers and g.place == "you", "a tap on ONE DUEL: who are you?")
	await frames(14)
	await dab(g.menu._from() + TduMenu.BACK.get_center() * g.menu._big())
	check(g.place == "title" and not TduGame.TWO in g.menu.words, "a finger finds the way back; two people do not fit on one phone")
	await frames(14)
	await dab(on_menu(TduGame.DUEL))
	await frames(14)
	await dab(on_menu("remi"))
	await frames(14)
	await dab(on_menu("warden"))
	await frames(TduVersus.STEPS + 10)
	check(g.place == "duel" and g._how.left == "remi" and g._how.right == "warden", "the duel begins: %s" % g._how)
	var view := g.menu.size
	for b: Dictionary in TchPad._one.spots.buttons + [TchPad._one.spots.pad]:
		check(Rect2(Vector2.ZERO, view).encloses(Rect2(b.at - Vector2.ONE * b.r, Vector2.ONE * b.r * 2.0)), "a button stands whole on the glass")
	await dab(button(JOY_BUTTON_START))
	await frames(14)
	check(g.place == "pause", "a finger stops it")
	await dab(on_menu("PICTURE"))
	await frames(14)
	for i in 3:
		await dab(on_menu(g.menu.words[0]))
		await frames(14)
	check(g.place == "picture" and TduSave.picture == "low" and g.stage.view.small.size.x < 1200 and PntBody.weak, "GRAPHICS: LOW in the middle of a duel: %s dots" % g.stage.view.small.size)
	await dab(on_menu("BUTTONS: NORMAL"))
	await frames(14)
	check(TchPad.big == 1.2, "bigger buttons")
	await dab(on_menu("BACK"))
	await frames(14)
	check(g.place == "pause", "and back to the pause")
	await dab(on_menu("GO ON"))
	await frames(4)
	var t := 0
	while g.place == "duel" and t < 60 * 200:
		_thumbs(t)
		t += 1
		await frames(1)
	finger(1, null)
	finger(2, null)
	check(g.place == "end" and g.stage.sim.winner == 0, "a match won with two thumbs: %s, %d s" % [g.stage.sim.wins, t / 60.0])
	await frames(40)
	await dab(on_menu("TITLE"))
	check(g.place == "title", "and back to the title")
	g.queue_free()
	await frames(4)
	TchPad.fingers = false


## No master: he walks up, cuts in rows of three, taps GUARD shortly before a blow lands and DODGE before a red one, and sends the skill now and then.
func _thumbs(t: int) -> void:
	var sim := g.stage.sim
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var pad: Dictionary = TchPad._one.spots.pad
	var ahead := signf(foe.x - me.x) if foe.x != me.x else 1.0
	var far: bool = absf(foe.x - me.x) > 1500
	finger(1, pad.at + Vector2(ahead * pad.r * 0.8, 0) if far else null)
	if TduHand.comes(sim, 0):
		var left: int = foe.move().startup - foe.t
		var red: bool = TduBook.MOVES.get(foe.move().id, {}).get("red", false)
		finger(2, button(JOY_BUTTON_B if red else JOY_BUTTON_LEFT_SHOULDER) if left <= 7 and left > 0 else null)
	elif t % 10 < 4 and not far:
		finger(2, button(JOY_BUTTON_X if t / 10 % 11 < 9 else JOY_BUTTON_RIGHT_SHOULDER))
	else:
		finger(2, null)
