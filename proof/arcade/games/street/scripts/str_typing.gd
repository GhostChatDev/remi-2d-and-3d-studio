class_name StrTyping
extends StrPage
## One line of text from the person: a name or an address. With keys as usual; with a controller up and down turn the
## last letter, right adds one, left takes it away.

const NAME: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-. "
const ADDRESS: String = "0123456789.:abcdefghijklmnopqrstuvwxyz-"

var title: String = ""
var note: String = ""
var text: String = ""
var most: int = 16
var letters: String = NAME
var done: Callable                       # gets the text


static func ask(for_what: String, now: String, allowed: String, longest: int, hint: String, then: Callable) -> StrTyping:
	var t := StrTyping.new()
	t.title = for_what
	t.text = now
	t.letters = allowed
	t.most = longest
	t.note = hint
	t.done = then
	t.covers = false
	return t


func open() -> void:
	game.pad.typing = true


func typed(event: InputEvent) -> void:
	if not event.is_pressed() or age < 2:
		return
	if event is InputEventKey:
		match event.keycode if event.keycode != 0 else event.physical_keycode:
			KEY_ENTER, KEY_KP_ENTER: _close(true)
			KEY_ESCAPE: _close(false)
			KEY_BACKSPACE: _cut()
			KEY_DELETE: text = ""
			_:
				if event.unicode > 0:
					_add(String.chr(event.unicode))
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_A, JOY_BUTTON_START: _close(true)
			JOY_BUTTON_B: _close(false)
			JOY_BUTTON_DPAD_LEFT: _cut()
			JOY_BUTTON_DPAD_RIGHT: _add(letters[0])
			JOY_BUTTON_DPAD_UP: _turn(1)
			JOY_BUTTON_DPAD_DOWN: _turn(-1)


func _add(letter: String) -> void:
	letter = letter.to_upper() if letters == NAME else letter.to_lower()
	if letters.contains(letter) and text.length() < most:
		text += letter
		SndBox.play("select", null, 0.0)


func _cut() -> void:
	text = text.left(-1)
	SndBox.play("select", null, 0.0)


func _turn(way: int) -> void:
	if text == "":
		_add(letters[0])
		return
	text = text.left(-1) + letters[posmod(letters.find(text[-1]) + way, letters.length())]


func _close(ok: bool) -> void:
	game.pad.stop_typing()
	SndBox.play("menu" if ok else "select", null, 0.0)
	var answer := text.strip_edges()
	var then := done
	game.pop()
	if ok and answer != "":
		then.call(answer)


func paint() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(StrUi.INK, 0.74))
	StrUi.panel(self, Rect2(90, 90, 300, 74))
	StrUi.text(self, title, Vector2(240, 98), StrUi.GOLD, 0.5)
	draw_rect(Rect2(110, 114, 260, 18), StrUi.INK)
	var wide := StrUi.text(self, text, Vector2(118, 119), StrUi.PALE)
	if age / 20 % 2 == 0:
		draw_rect(Rect2(119 + wide, 118, 5, 9), StrUi.GOLD)
	StrUi.text(self, note, Vector2(240, 142), StrUi.DIM, 0.5)
	StrUi.foot(self, "ENTER / A: OK    ESCAPE / B: BACK    PAD: ↑↓ LETTER, ←→ SHORTER, LONGER")
