class_name StrHelp
extends StrPage
## How to play, on four short pages with the real buttons of player 1.

const PAGES: Array = [
	["THE GOAL", [["", "TAKE ALL HEALTH OF THE OTHER ONE. TWO ROUNDS WIN."], ["", "WALK WITH LEFT AND RIGHT, CROUCH WITH DOWN, JUMP WITH UP."], ["66", "TAP TWICE TOWARD THE RIVAL: DASH. AWAY: STEP BACK."], ["4", "HOLD AWAY: GUARD. ATTACKS THAT COME FROM ABOVE MUST BE GUARDED STANDING ..."], ["1", "... AND LOW KICKS CROUCHING. THROWS GO THROUGH EVERY GUARD."]]],
	["THE BUTTONS", [["LP", "FAST AND SHORT: STOPS THE OTHER ONE'S ATTACK."], ["RP", "HEAVY: SLOW, MUCH DAMAGE. A MISS IS EXPENSIVE."], ["LK", "LIGHT KICK. FROM A CROUCH IT HITS LOW."], ["RK", "HEAVY KICK. FROM A CROUCH IT SWEEPS THE LEGS."], ["LP+LK", "TOGETHER, UP CLOSE: THROW. THE SAME BREAKS A THROW."]]],
	["THE ART", [["236+LP", "DRAW THE WAY WITH THE STICK, THEN PRESS: A SPECIAL MOVE."], ["[4]6+LP", "GOLD FRAME: HOLD THAT WAY FOR A MOMENT FIRST."], ["2+LK", "A HIT CAN BE BROKEN OFF INTO A SPECIAL MOVE: LIGHT, HEAVY, SPECIAL IS A COMBO."], ["", "HIT SOMEONE IN THE MIDDLE OF HIS OWN ATTACK: COUNTER, MORE DAMAGE."], ["", "PRACTICE SHOWS EVERY STEP OF IT, WITH ALL MOVES IN THE PAUSE."]]],
	["LIGHT AND SUPER", [["AUX2", "WITH ONE FULL PART OF THE METER: THE SUPER. IT EATS HALF THE METER."], ["AUX1", "ONCE A ROUND: LIGHT YOUR LANTERN FOR TEN SECONDS. HITS SET MARKS."], ["AUX1", "AGAIN: SNUFF IT OUT. THE MORE MARKS, THE HARDER THE BLOW."], ["", "BELOW A QUARTER OF HEALTH YOU HIT A LITTLE HARDER."], ["", "THE METER GROWS WITH EVERY HIT, GIVEN OR GUARDED."]]]]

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
