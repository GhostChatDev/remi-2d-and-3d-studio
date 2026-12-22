class_name StrTalk
extends StrPage
## The story: a page told over a street picture, or two rivals who talk before their fight.

const PER_STEP: float = 0.7

var lines: Array = []                    # texts, or [who, text]
var ids: Array[String] = []
var dress: Array[int] = [0, 0]
var place: String = "market"
var then: Callable
var ending: bool = false
var at: int = 0
var shown: float = 0.0
var stage: StrStage
var _bodies: Array[Sprite2D] = []


static func tell(texts: Array, who: String, where: String, next: Callable, last: bool = false) -> StrTalk:
	var t := StrTalk.new()
	t.lines = texts
	t.ids = [who]
	t.place = where
	t.then = next
	t.ending = last
	return t


static func speak(talk: Array, a: String, b: String, costume: int, shadow: bool, where: String, next: Callable) -> StrTalk:
	var t := StrTalk.new()
	t.lines = talk
	t.ids = [a, b]
	t.dress = [costume, 2 if shadow else (1 if a == b and costume == 0 else 0)]
	t.place = where
	t.then = next
	return t


func open() -> void:
	stage = StrStage.build(place)
	stage.calm = game.calm()
	stage.show_behind_parent = true
	add_child(stage)
	for i in ids.size():
		var body := Sprite2D.new()
		body.material = StrArt.material(ids[i], dress[i])
		body.show_behind_parent = true
		add_child(body)
		_bodies.append(body)
	SndBox.music("town" if ending or ids.size() == 1 else "menu")


func _text() -> String:
	return lines[at] if lines[at] is String else lines[at][1]


func step() -> void:
	shown += PER_STEP
	if int(shown) % 4 == 0 and shown < _text().length() and int(shown) != int(shown - PER_STEP):
		SndBox.play("select", null, 0.3)
	if game.pad.pressed & (StrPad.PAUSE | StrPad.BACK) and age > 10:
		then.call()
		return
	if game.pad.pressed & StrPad.OK:
		if shown < _text().length():
			shown = 999.0
		else:
			at += 1
			shown = 0.0
			SndBox.play("menu", null, 0.0)
			if at >= lines.size():
				at = lines.size() - 1
				shown = 999.0
				then.call()
				return
	stage.lit = clampf((age - 40) / 90.0, 0.0, 1.0) if ending else 0.0
	stage.live(age, 1.0 if ending and age > 100 else 0.1)
	stage.look(-20.0 if ids.size() == 1 else sin(age * 0.004) * 20.0, 0.0)
	for i in ids.size():
		var speaks: bool = ids.size() == 1 or _speaker() == i
		var clip := "win" if ending and age > 60 else "talk" if speaks and ids.size() == 2 else "guard_idle" if ids.size() == 2 else "talk"
		StrArt.sheet(ids[i]).show_on(_bodies[i], clip, "loop", fmod(age / (64.0 if clip != "talk" else 90.0), 1.0), i == 1)
		_bodies[i].position = Vector2(240 if ids.size() == 1 else [150, 330][i], 214)


func _speaker() -> int:
	if not lines[at] is Array:
		return 0
	var who: String = lines[at][0]
	return 1 if who == "shadow" or ids.size() == 2 and who == ids[1] and dress[1] != 2 else 0


func paint() -> void:
	draw_rect(Rect2(0, 0, 480, 12), StrUi.INK)
	var two := ids.size() == 2
	if two:
		draw_rect(Rect2(0, 0, 480, 190), Color(StrUi.INK, 0.35))
		for i in 2:
			var speaks := _speaker() == i
			var id := ids[i]
			var fierce := at == lines.size() - 1
			var face := StrArt.face(id, "fierce" if fierce else "calm", dress[i])
			var slide := roundf(pow(maxf(0.0, 1.0 - age / 16.0), 2.0) * 190.0) * (1 if i else -1)
			draw_texture_rect_region(face, Rect2(Vector2((0 if i == 0 else 480 - 170) + slide, 50), Vector2(170 * (-1 if i else 1), 140)), Rect2(0, 0, 170, 140), Color.WHITE if speaks else Color(0.42, 0.38, 0.58))
	var r := Rect2(24, 188 if two else 196, 432, 62 if two else 52)
	StrUi.panel(self, r, Color("#1c1236"))
	var y := r.position.y + 8
	if two:
		var who := _speaker()
		var name: String = story_name(who)
		StrUi.text(self, name, Vector2(r.position.x + 12 if who == 0 else r.end.x - 12, y), StrUi.SIDE[who], float(who))
		y += 14
	SprFont.draw(self, SprFont.wrap(_text(), 404), Vector2(r.position.x + 12, y), StrUi.PALE, {"shadow": StrUi.INK, "shown": int(shown)})
	if shown >= _text().length() and age / 16 % 2 == 0:
		SprFont.draw(self, "↓", r.end - Vector2(12, 11), StrUi.GOLD)
	StrUi.text(self, "ENTER / A: ON    ESCAPE / START: SKIP", Vector2(240, 259), StrUi.DIM, 0.5, true)


func story_name(who: int) -> String:
	return StrLadder.story().shadow_name if dress[who] == 2 else StrRoster.data(ids[who]).name.to_upper()
