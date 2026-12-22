class_name StrTitle
extends StrPage
## The title: the four rivals on the market street under the unlit tower. Left alone, the computer shows a fight.

const WAIT: int = 60 * 18

var stage: StrStage
var _bodies: Array[Sprite2D] = []


func open() -> void:
	stage = StrStage.build("market")
	stage.calm = game.calm()
	add_child(stage)
	for i in 4:
		var body := Sprite2D.new()
		body.position = Vector2([100, 193, 288, 383][i], StrStage.FEET)
		_bodies.append(body)
		stage.add_child(body)
	stage.show_behind_parent = true
	SndBox.music("menu")


func back_on_top() -> void:
	age = 0
	SndBox.music("menu")


func step() -> void:
	stage.live(age, 0.35)
	stage.look(sin(age * 0.004) * 60.0, 0.0)
	for i in 4:
		var id := StrRoster.IDS[i]
		var cheers := (age / 150) % 4 == i
		StrArt.sheet(id).show_on(_bodies[i], "win" if cheers else "guard_idle", "loop", fmod(age / 62.0 + i * 0.23, 1.0), i >= 2)
	if game.pad.pressed & (StrPad.OK | StrPad.PAUSE):
		SndBox.play("menu", null, 0.0)
		game.push(StrMenu.main())
	elif game.pad.pressed & StrPad.BACK:
		game.leave()
	elif age > WAIT:
		var pair := StrRoster.IDS.duplicate()
		var n := game.next_number()
		var a: String = pair.pop_at(n % 4)
		game.push(StrFight.make({"ids": [a, pair[n % 3]], "stage": StrStage.ids()[n % 3], "cpu": [4, 4], "seed": n}, "demo"))


func paint() -> void:
	for row in range(-3, 4):
		for b in _bodies:
			var half := roundf(23.0 * sqrt(1.0 - row * row / 12.0))
			draw_rect(Rect2(b.position.x - half, b.position.y + row, half * 2, 1), Color(0.03, 0.01, 0.08, 0.0))
	draw_rect(Rect2(0, 0, 480, 92), Color(StrUi.INK, 0.45))
	logo(self, Vector2(240, 22), age)
	StrUi.text(self, "FOUR RIVALS. ONE LAST LIGHT.", Vector2(240, 74), StrUi.PALE, 0.5)
	if age / 32 % 3 != 2:
		SprFont.draw(self, "PRESS ENTER OR START", Vector2(240, 250), StrUi.GOLD, {"align": 0.5, "outline": StrUi.INK})


static func logo(on: CanvasItem, at: Vector2, now: int) -> void:
	var s := SprBig.picture("LANTERN ROW", 4, "gold").get_size()
	var lift := pow(maxf(0.0, 1.0 - now / 22.0), 2.0) * -90.0
	for i in 2:
		StrUi.lamp(on, at + Vector2((s.x / 2 + 22) * (1 if i else -1), 24 + lift + sin(now * 0.05 + i) * 2.0).floor(), clampf((now - 30 - i * 14) / 10.0, 0.0, 1.0))
	SprBig.text(on, "LANTERN ROW", at + Vector2(0, lift), 4, "gold", 0.5)
