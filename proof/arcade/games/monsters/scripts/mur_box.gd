class_name MurBox
extends RefCounted
## The text window at the bottom: letters come one by one, A goes on, and a question shows a small list of answers.

const AREA := Rect2(2, 112, 236, 46)
const LINES: int = 2
const SPEEDS: Array[float] = [0.35, 0.8, 2.0, 999.0]     # letters per step: slow, middle, fast, at once
const HOLD_FACTOR: float = 3.0

var open: bool = false
var speed: int = 1
var answers: Array = []
var at: int = 0
var answer: int = -1          # the last answer, -1 while asking
var _pages: Array = []        # [[line, line], ...]
var _shown: float = 0.0
var _frame: int = 0


func say(text: String) -> void:
	_pages = []
	var lines := MurFont.wrap(text, int(AREA.size.x) - 20)
	for n in range(0, lines.size(), LINES):
		_pages.append(Array(lines.slice(n, n + LINES)))
	_shown = 0.0
	answers = []
	open = true


## Shows the text and then the answers. B takes the last answer, which is always the careful one.
func ask(text: String, list: Array) -> void:
	say(text)
	answers = list
	at = 0
	answer = -1


func _letters() -> int:
	var n := 0
	for line: String in _pages[0]:
		n += line.length()
	return n


func typed() -> bool:
	return _pages.is_empty() or _shown >= _letters()


func step(pressed: int, held: int) -> void:
	_frame += 1
	if not typed():
		var before := int(_shown)
		_shown += SPEEDS[speed] * (HOLD_FACTOR if held & (MurPad.A | MurPad.B) else 1.0)
		if int(_shown) / 3 != before / 3:
			MurUi.sound("step")
		return
	if not answers.is_empty() and _pages.size() == 1:
		at = MurUi.move(at, answers.size(), pressed)
		if pressed & MurPad.A or pressed & MurPad.B:
			answer = at if pressed & MurPad.A else answers.size() - 1
			answers = []
			open = false
			MurUi.sound("menu")
	elif pressed & (MurPad.A | MurPad.B):
		_pages.pop_front()
		_shown = 0.0
		open = not _pages.is_empty()
		MurUi.sound("menu")


func paint(c: CanvasItem) -> void:
	if not open:
		return
	MurUi.panel(c, AREA)
	var left := int(_shown)
	for n in _pages[0].size():
		var line: String = _pages[0][n]
		MurUi.text(c, AREA.position.x + 10, AREA.position.y + 9 + n * 15, line, MurUi.INK, clampi(left, 0, line.length()))
		left -= line.length()
	if not typed():
		return
	if not answers.is_empty() and _pages.size() == 1:
		var wide := 0
		for a: String in answers:
			wide = maxi(wide, MurFont.width(a))
		var r := Rect2(236 - wide - 26, 110 - answers.size() * 13 - 12, wide + 26, answers.size() * 13 + 11)
		MurUi.panel(c, r)
		for n in answers.size():
			MurUi.text(c, r.position.x + 16, r.position.y + 7 + n * 13, answers[n])
		MurUi.hand(c, r.position.x + 7, r.position.y + 7 + at * 13, _frame)
	elif (_frame / 20) % 2 == 0:
		for n in 3:
			c.draw_rect(Rect2(224 + n, 148 + n, 7 - n * 2, 1), Color("#c8402c"))
