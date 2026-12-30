class_name TduMenu
extends Control
## Title, choice of fighters, pause, the end of a duel: large words and faces, for keys, a controller and a finger that taps on what it wants.
##   ask("WHO ARE YOU?", ["remi", ...], true)      faces;  ask("PAUSE", ["GO ON", ...])   words;  chosen.emit(id)

signal chosen(id: String)
signal back()

const RANDOM: String = "random"
const BACK := Rect2(60, 60, 250, 92)     ## for a finger, where faces are chosen: keys have one of their own
const ROOM_LEFT: float = 860.0          ## px of 1920 for a title at the left

var head: String = ""
var sub: String = ""
var words: Array[String] = []
var faces: bool = false
var at: int = 0
var dims: float = 0.55
var blind: int = 0                     # steps in which it does not listen yet
var clock: int = 0
var rolls: int = 0                     # the wheel of the random fighter turns
var tale: Array[String] = []            ## lines of a story over the words, with the face of `who`
var who: String = ""
var left: bool = false                 ## the words stand at the left and the duel is seen beside them
var _to: int = 0
var _told: int = 0                     # when these words came
var _pictures: Dictionary = {}


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	for id in TduBook.ORDER:
		_pictures[id] = load("res://games/tide_duel/art/%s/face.webp" % id)


func ask(title: String, list: Array, as_faces: bool = false, below: String = "") -> void:
	head = title
	sub = below
	words.assign(list)
	faces = as_faces
	at = 0
	blind = 10
	_told = clock
	rolls = 0
	tale.clear()
	visible = true


func close() -> void:
	words.clear()
	visible = false


func step(fresh: int) -> void:
	clock += 1
	blind = maxi(blind - 1, 0)
	queue_redraw()
	if words.is_empty() or blind > 0:
		return
	if rolls > 0:
		rolls -= 1
		if rolls % maxi(9 - rolls / 7, 2) == 0 and rolls > 14:         # fast, then slower and slower
			at = (at + 1) % (words.size() - 1)
			SndBox.play("select", null, 0.1)
		if rolls == 14:
			at = _to
			SndBox.play("coin", null, 0.0)
		if rolls == 0:
			chosen.emit(words[at])
		return
	var way := int(fresh & (ActInput.RIGHT if faces else ActInput.DOWN) != 0) - int(fresh & (ActInput.LEFT if faces else ActInput.UP) != 0)
	if way != 0:
		at = posmod(at + way, words.size())
		SndBox.play("select", null, 0.0)
	if fresh & (ActInput.JUMP | ActInput.ATTACK):
		take()
	elif fresh & ActInput.DASH:
		back.emit()


func take() -> void:
	SndBox.play("coin", null, 0.0)
	if words[at] == RANDOM:
		_to = randi() % (words.size() - 1)
		rolls = 78
		at = 0
	else:
		chosen.emit(words[at])


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or blind > 0 or rolls > 0:
		return
	var p: Vector2 = (event.position - _from()) / _big()
	if _has_back() and BACK.grow(30).has_point(p):
		back.emit()
		return
	for i in words.size():
		if _place(i).has_point(p):
			at = i
			take()
			return


func _has_back() -> bool:
	return faces and TchPad.fingers and rolls == 0


func _big() -> float:
	return minf(size.x / 1920.0, size.y / 1080.0)


func _from() -> Vector2:
	return (size - Vector2(1920, 1080) * _big()) * 0.5


func _place(i: int) -> Rect2:
	var n := words.size()
	if not tale.is_empty():
		return Rect2(610, 760 + i * 104, 700, 90)
	if faces:
		var wide := 262.0
		return Rect2(960 - n * (wide + 30) * 0.5 + 15 + i * (wide + 30), 420, wide, 330)
	return Rect2(_mid() - 350, 500 - _up() + i * (104 if n < 6 else 92), 700, 90 if n < 6 else 80)


func _mid() -> float:
	return 480.0 if left and not faces else 960.0


## A long title beside a fight is written smaller, so that it stands there whole.
func _size_of(words_: String, size: int) -> int:
	var wide := TduHud.FONT.get_string_size(words_, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return mini(size, int(size * ROOM_LEFT / wide)) if left and not faces else size


## A long list begins higher.
func _up() -> float:
	return maxi(words.size() - 4, 0) * 45.0


func _draw() -> void:
	if words.is_empty() or _big() <= 0.0:
		return
	if left and not faces and tale.is_empty():       # dark where the words stand, open where the duel is
		var dark := Color(TduHud.INK, 0.86)
		var open_ := Color(TduHud.INK, 0.0)
		var a := size.x * 0.34
		var b := size.x * 0.62
		draw_rect(Rect2(0, 0, a, size.y), dark)
		draw_polygon(PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, size.y), Vector2(a, size.y)]), PackedColorArray([dark, open_, open_, dark]))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(TduHud.INK, dims))
	draw_set_transform(_from(), 0.0, Vector2.ONE * _big())
	var open := smoothstep(0.0, 1.0, 1.0 - blind / 10.0)
	if tale.is_empty():
		TduHud.text_on(self, Vector2(_mid(), (300 if faces else 330 - _up()) - 60 * (1.0 - open)), head, _size_of(head, 120), TduHud.PAPER, 0, 30)
	if sub != "":
		TduHud.text_on(self, Vector2(_mid(), 372 if faces else 402 - _up()), sub, 38, Color("ffd9a0"), 0, 12)
	if not tale.is_empty():
		var c := Vector2(960, 250)
		draw_circle(c, 150, Color(TduBook.PEOPLE[who].colour).darkened(0.3))
		TduHud.face_on(self, c, 142, _pictures[who])
		draw_arc(c, 148, 0, TAU, 64, Color(TduBook.PEOPLE[who].colour), 8.0, true)
		for i in tale.size():
			var seen := clampf((clock - _told - i * 45) / 30.0, 0.0, 1.0)
			TduHud.text_on(self, Vector2(960, 500 + i * 70), tale[i], 46, Color(TduHud.PAPER, seen), 0, 0)
	if _has_back():
		_button(BACK, "BACK", false, 44)
	for i in words.size():
		var r := _place(i)
		var on := i == at
		r.position.y += (1.0 - open) * 90.0 * (1 + i % 3) - (14.0 + 5.0 * sin(clock * 0.12) if on and faces else 0.0)
		if faces:
			_card(r, words[i], on)
		else:
			_button(r, words[i], on, 54)
	if faces and at < words.size():
		var id := words[at]
		var says: String = "anybody, anywhere" if id == RANDOM else "%s, %s" % [TduBook.PEOPLE[id].name, TduBook.PEOPLE[id].title]
		TduHud.text_on(self, Vector2(960, 850), says, 48, TduHud.PAPER, 0, 14)
		if id != RANDOM:
			var names: Array = TduBook.PEOPLE[id].skills.values().map(func(m: Dictionary) -> String: return m.name)
			TduHud.text_on(self, Vector2(960, 912), "Skills:  " + ",  ".join(names), 34, Color("ffd9a0"), 0, 10)


func _button(r: Rect2, word: String, on: bool, tall: int) -> void:
	var lean := 26.0
	var c := Color("ff9c3c") if on else Color("3a3346")
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(lean, 0), r.position + Vector2(r.size.x + lean, 0), r.end - Vector2(lean, 0), Vector2(r.position.x - lean, r.end.y)]), Color(c, 0.96))
	TduHud.text_on(self, r.get_center() + Vector2(0, tall * 0.35), word, tall, TduHud.INK if on else TduHud.PAPER, 0, 0)


func _card(r: Rect2, id: String, on: bool) -> void:
	var own := Color(TduBook.PEOPLE[id].colour) if id != RANDOM else Color("ffc861")
	var c := r.position + Vector2(r.size.x * 0.5, 132)
	var big := 128.0 if on else 112.0
	draw_circle(c, big + 12, TduHud.INK)
	draw_circle(c, big, own.darkened(0.42))
	if id == RANDOM:
		TduHud.text_on(self, c + Vector2(0, 62), "?", 180, own, 0, 24)
	else:
		TduHud.face_on(self, c, big, _pictures[id])
	draw_arc(c, big + 3, 0, TAU, 64, Color.WHITE if on and clock / 8 % 2 == 0 else own, 9.0 if on else 5.0, true)
	if TduSave.won.has(id):                      # who has beaten all bosses wears three lights
		for i in 3:
			var p := c + Vector2.from_angle(-PI * 0.5 + (i - 1) * 0.42) * (big + 16)
			draw_circle(p, 17, TduHud.INK)
			draw_circle(p, 12, Color("ffd36a"))
			draw_circle(p, 5, Color.WHITE)
	TduHud.text_on(self, Vector2(c.x, r.position.y + 312), "Random" if id == RANDOM else TduBook.PEOPLE[id].name, 36, TduHud.PAPER if on else Color("b9b0c4"), 0, 10)
