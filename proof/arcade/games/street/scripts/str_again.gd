class_name StrAgain
extends StrPage
## After a defeat on the ladder: ten seconds to stand up again.

const SECONDS: int = 10

var ladder: StrLadder
var left: int = SECONDS * 60


static func make(of: StrLadder) -> StrAgain:
	var a := StrAgain.new()
	a.ladder = of
	return a


func open() -> void:
	SndBox.stop_music(0.6)


func step() -> void:
	var was := left
	left -= 1
	var p := game.pad.pressed
	if p & StrPad.OK and age > 12:
		SndBox.play("coin", null, 0.0)
		ladder.again()
		return
	if p & (StrPad.DOWN | StrPad.BACK) and age > 12:
		left -= left % 60 + 1                # hurry on to the end
	if ceili(left / 60.0) != ceili(was / 60.0):
		SndBox.play("select", null, 0.0)
	if left <= 0 or p & StrPad.PAUSE:
		game.show_only(StrTitle.new())


func paint() -> void:
	StrUi.night_sky(self, age / 2, Color("#140c26"))
	SprBig.text(self, "ONCE MORE?", Vector2(240, 34), 4, "fire", 0.5)
	SprBig.text(self, str(maxi(0, ceili(left / 60.0) - 1)), Vector2(240, 84), 4, "steel", 0.5)
	for row in range(-4, 5):
		var half := roundf(56.0 * sqrt(1.0 - row * row / 20.0))
		draw_rect(Rect2(240 - half, 196 + row, half * 2, 1), Color(0.02, 0.0, 0.06, 0.6))
	StrArt.sheet(ladder.id).draw(self, "lie", "loop", 0.0, Vector2(240, 196))
	StrUi.lamp(self, Vector2(300, 172), clampf(left / float(SECONDS * 60), 0.0, 1.0) * (0.8 + 0.2 * sin(age * 0.3)))
	StrUi.text(self, "FIGHT %d OF 4, AGAINST %s" % [ladder.rung + 1, "YOUR SHADOW" if ladder.rung == 3 else StrRoster.data(StrLadder.rungs(ladder.id)[ladder.rung].rival).name.to_upper()], Vector2(240, 218), StrUi.DIM, 0.5)
	StrUi.foot(self, "ENTER / A: FIGHT AGAIN    DOWN: FASTER    ESCAPE: TITLE")
