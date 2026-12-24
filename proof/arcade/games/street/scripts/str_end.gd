class_name StrEnd
extends StrPage
## The last page of an arcade run: the time, the best time, all four under the lit lamp.

var ladder: StrLadder
var better: bool = false


static func make(of: StrLadder, is_best: bool) -> StrEnd:
	var e := StrEnd.new()
	e.ladder = of
	e.better = is_best
	return e


func open() -> void:
	SndBox.play("level_up", null, 0.0)


func step() -> void:
	if age > 60 and game.pad.pressed & (StrPad.OK | StrPad.PAUSE | StrPad.BACK):
		game.show_only(StrTitle.new())


func paint() -> void:
	StrUi.night_sky(self, age, Color("#241640"))
	for i in 12:
		StrUi.lamp(self, Vector2(22 + i * 40, 60 + sin(age * 0.03 + i) * 3.0 + absf(i - 5.5) * -3.0).floor(), clampf((age - i * 5) / 12.0, 0.0, 1.0), [Color("#ff9a3c"), Color("#e85a5a"), Color("#ffcf4a")][i % 3])
	SprBig.text(self, "THE LIGHT IS YOURS", Vector2(240, 10), 3, "gold", 0.5)
	for i in 4:
		var id := StrRoster.IDS[i]
		var me := id == ladder.id
		var x: float = [92, 190, 290, 388][i]
		for row in range(-4, 5):
			var half := roundf(26.0 * sqrt(1.0 - row * row / 20.0))
			draw_rect(Rect2(x - half, 200 + row, half * 2, 1), Color(0.02, 0.0, 0.06, 0.5))
		StrArt.sheet(id).draw(self, "win" if me or age > 90 + i * 20 else "guard_idle", "loop", fmod(age / 60.0 + i * 0.2, 1.0), Vector2(x, 200), i >= 2)
	StrUi.panel(self, Rect2(110, 212, 260, 34))
	StrUi.text(self, "TIME  %s" % StrSave.clock(ladder.steps), Vector2(122, 218), StrUi.PALE)
	StrUi.text(self, "BEST  %s" % StrSave.clock(int(game.save.data.best.get(ladder.id, ladder.steps))), Vector2(122, 232), StrUi.GOLD)
	StrUi.text(self, "NEW BEST TIME!" if better and age / 12 % 3 != 0 else "", Vector2(358, 218), StrUi.FIRE, 1.0)
	StrUi.text(self, "LEVEL %d   DEFEATS %d" % [int(game.save.data.level), ladder.defeats], Vector2(358, 232), StrUi.DIM, 1.0)
	StrUi.foot(self, "THANK YOU FOR PLAYING    ENTER / A: TITLE")
