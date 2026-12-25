class_name MapWhisper
extends Control
## What Remi or Mote say while the game goes on: a small slip of paper with a face, low in the picture. One after the other, never over a talk.
##   whisper.says("mote", "calm", "Leap, leap again ...")       whisper.thinks("ditch_wide")   a talk that does not stop him
##   whisper.line("He wasn't beaten.")                          a line without a face

const LETTER: float = 3.0                # steps to read one letter
const LEAST: int = 120
const READ: int = 50                     # after so many steps a slip does not come back when a talk went over it
const MOST_WAIT: int = 5                 # more do not queue up

var screens: TalScreens
var tale: TalGame
var now: Dictionary = {}                 # {"who", "mood", "say"}: read by tests and by the lips
var waits: bool = false                  # something larger is written there at the moment
var told: int = 0                        # how many so far
var last: Dictionary = {}
var _queue: Array[Dictionary] = []
var _left: int = 0
var _box: PanelContainer = null
var _t: int = 0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func says(who: String, mood: String, words: String) -> void:
	if now.get("say", "") == words or _queue.any(func(q: Dictionary) -> bool: return q.say == words) or _queue.size() >= MOST_WAIT:
		return
	_queue.append({"who": who, "mood": mood, "say": words})


func line(words: String) -> void:
	says("", "calm", words)


## All lines of a talk; its orders are done at once.
func thinks(talk: String) -> void:
	var t := TalTalk.new(tale, talk)
	var one := t.next()
	while one.has("say"):
		says(one.who, one.mood, one.say)
		one = t.next()


func hush() -> void:
	_queue.clear()
	_away()


func is_silent() -> bool:
	return _box == null and _queue.is_empty()


## What was said is over, he did it: the slip fades and nothing more of it comes.
func passes() -> void:
	_queue.clear()
	_left = mini(_left, 12)


func _physics_process(_delta: float) -> void:
	if screens.top != null or tale.now.room == "":
		if _box != null:
			_box.visible = false
			if _t > READ:                             # he had time for it, and now something else is told
				_away()
		return
	_t += 1
	screens.remark.modulate.a = 0.0 if _box != null else 1.0      # one voice at a time
	if _box != null:
		_box.visible = true
		_place()                                      # higher while a button is offered below it
		_left -= 1
		_box.modulate.a = clampf(minf(_t / 10.0, _left / 12.0), 0.0, 1.0)
		if _left <= 0:
			_away()
	if _box == null and not _queue.is_empty() and not waits:
		_show(_queue.pop_front())


func _away() -> void:
	now = {}
	if _box != null:
		_box.queue_free()
		_box = null


func _show(l: Dictionary) -> void:
	now = l
	last = l
	told += 1
	_t = 0
	_left = maxi(roundi((l.say as String).length() * LETTER), LEAST)
	var look := screens.look
	_box = PanelContainer.new()
	_box.theme = look.theme
	_box.add_theme_stylebox_override("panel", look.box("card", look.colour("panel"), look.colour("card_edge"), 1.0, 0.75))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", look.px(0.6))
	if tale.book.people.has(l.who):
		var face := TalFace.of(tale.book.people[l.who], look.px(3.0))
		face.mood = l.mood
		face.talks = true
		row.add_child(face)
	var words := look.fitting(l.say, minf(look.size * 24.0, minf(look.view.x * 0.5, _free().y - look.size * 5.4)), 1.08)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_box.add_child(row)
	TalLook.untouched(_box)
	add_child(_box)
	_box.modulate.a = 0.0
	_place.call_deferred()
	if l.who != "" and TalSettings.is_on("blips"):
		MapSounds.voice(l.who, l.mood)


func _place() -> void:
	if _box == null:
		return
	var look := screens.look
	_box.reset_size()
	var offer: Control = screens.hud._offer
	var foot := offer.position.y if screens.hud.visible and offer.visible else look.view.y
	_box.position = Vector2(_free().x + (_free().y - _box.size.x) * 0.5, foot - _box.size.y - look.size * 0.35)


## Between the thumbs: where it begins, and how wide it is there. Without thumb buttons the whole picture.
func _free() -> Vector2:
	var wide := screens.look.view.x
	if not TchPad.on():
		return Vector2(0, wide)
	var from := 0.0
	var to := wide
	for b: Dictionary in TchPad._one.spots.buttons + [TchPad._one.spots.pad]:
		if b.is_empty() or (b.at as Vector2).y < screens.look.view.y * 0.70:
			continue
		if b.at.x < wide * 0.5:
			from = maxf(from, b.at.x + b.r * 1.05)
		else:
			to = minf(to, b.at.x - b.r * 1.05)
	return Vector2(from, to - from) if to - from > wide * 0.30 else Vector2(0, wide)


func high() -> float:
	return _box.size.y + screens.look.size * 0.2 if _box != null and _box.visible else 0.0
