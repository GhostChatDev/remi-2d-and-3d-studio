class_name StrHelp
extends StrPage
## How to play, on four short pages with the real buttons of player 1.

const PAGES: Array = [
	["THE GOAL", [["", "Take all health of the other one. Two rounds win."], ["", "Walk with left and right, crouch with down, jump with up."], ["66", "Tap twice toward the rival: dash. Away: step back."], ["4", "Hold away: guard. Attacks that come from above must be guarded standing ..."], ["1", "... and low kicks crouching. Throws go through every guard."]]],
	["THE BUTTONS", [["LP", "Fast and short: stops the other one's attack."], ["RP", "Heavy: slow, much damage. A miss is expensive."], ["LK", "Light kick. From a crouch it hits low."], ["RK", "Heavy kick. From a crouch it sweeps the legs."], ["LP+LK", "Together, up close: throw. The same breaks a throw."]]],
	["THE ART", [["236+LP", "Draw the way with the stick, then press: a special move."], ["[4]6+LP", "Gold frame: hold that way for a moment first."], ["2+LK", "A hit can be broken off into a special move: light, heavy, special is a combo."], ["", "Hit someone in the middle of his own attack: counter, more damage."], ["", "Practice shows every step of it, with all moves in the pause."]]],
	["LIGHT AND SUPER", [["AUX2", "With one full part of the meter: the super. It eats half the meter."], ["AUX1", "Once a round: light your lantern for ten seconds. Hits set marks."], ["AUX1", "Again: snuff it out. The more marks, the harder the blow."], ["", "Below a quarter of health you hit a little harder."], ["", "The meter grows with every hit, given or guarded."]]]]

var at: int = 0


func step() -> void:
	var p := game.pad.pressed
	if p & (StrPad.BACK | StrPad.PAUSE):
		game.pop()
	elif p & (StrPad.RIGHT | StrPad.OK) and at < PAGES.size() - 1:
		at += 1
		SndBox.play("select", null, 0.0)
	elif p & StrPad.LEFT and at > 0:
		at -= 1
		SndBox.play("select", null, 0.0)
	elif p & StrPad.OK:
		game.pop()


func paint() -> void:
	StrUi.night_sky(self, game.steps)
	SprBig.text(self, PAGES[at][0], Vector2(240, 14), 3, "gold", 0.5)
	StrUi.panel(self, Rect2(36, 56, 408, 152))
	var y := 70
	for row: Array in PAGES[at][1]:
		if row[0] != "":
			StrUi.command(self, row[0], Vector2(50, y - 1))
		else:
			draw_rect(Rect2(66, y + 1, 5, 5), StrUi.FIRE)
		StrUi.text(self, SprFont.wrap(row[1], 320), Vector2(114, y), StrUi.PALE)
		y += 28
	var x := 46.0
	for action: String in ["lp", "hp", "lk", "hk", "lantern", "super"]:
		var name: String = {"lp": "LP", "hp": "RP", "lk": "LK", "hk": "RK", "lantern": "AUX1", "super": "AUX2"}[action]
		x += StrUi.button(self, name, Vector2(x, 222)) + 3
		x += StrUi.text(self, "%s / %s" % [StrPad.key_name(game.pad.binding(0, action)[0]), StrPad.pad_name(game.pad.binding(0, action)[1])], Vector2(x, 223), StrUi.PALE) + 12
	for i in PAGES.size():
		draw_rect(Rect2(216 + i * 13, 240, 8, 4), StrUi.GOLD if i == at else StrUi.EDGE)
	StrUi.foot(self, "←→ TURN THE PAGE    BACKSPACE / B: BACK")
