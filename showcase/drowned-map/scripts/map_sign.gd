class_name MapSign
extends Node2D
## A small painted board that stands in the place and shows one move: the key, the button or the thumb that the player really uses, and one word.
##   MapSign.put(world, at, "leap, then strike", ["act_jump", "act_attack"], screens)        sign.goes() folds it away

const BOARD: String = "res://game/ui/board.webp"
const KEY: String = "res://game/ui/key.webp"
const HIGH: float = 440.0                # px from the ground to its upper edge
const LEAD := Color("#2b2a30")
const WOOD := [Color("#4a3325"), Color("#7a5638"), Color("#a67c4e")]

var words: String
var actions: Array
var screens: TalScreens
var tone: Color = Color.WHITE
var _t: int = 0
var _goes: int = 0
var _font: Font
var _board: Texture2D = load(BOARD)         # kept: what is only loaded while it draws is gone before it is seen
var _cap: Texture2D = load(KEY)
var _names: Array = []


static func put(world: Node, at: Vector2, words_: String, actions_: Array, screens_: TalScreens) -> MapSign:
	var s := MapSign.new()
	s.position = at
	s.words = words_
	s.actions = actions_
	s.screens = screens_
	s.z_index = -6
	s._font = load("res://game/ui/remi_hand.ttf")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	world.add_child(s)
	return s


## What stands on the key; "..." is a breath between two of them.
func _says(a: String) -> String:
	return a if a == "..." else screens.button_name(a)


func goes() -> void:
	_goes = 1


func _physics_process(_delta: float) -> void:
	_t += 1
	if _goes > 0:
		_goes += 1
		if _goes > 24:
			queue_free()
	var named := actions.map(func(a: String) -> String: return _says(a))
	if named != _names or _t < 40 or _goes > 0 or _t % 6 == 0:
		_names = named
		queue_redraw()


## How far it has come out of the ground, with a little too much and back.
func _up() -> float:
	if _goes > 0:
		return 1.0 - smoothstep(0.0, 1.0, _goes / 24.0)
	var u := clampf(_t / 26.0, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 3.0) * cos(u * 7.0)


func _draw() -> void:
	var up := _up()
	if up <= 0.02:
		return
	var sway := 0.0 if ActJuice.calm else sin(_t * 0.03) * 0.012
	draw_set_transform(Vector2.ZERO, sway, Vector2(1.0, up))
	var wide := maxf(300.0, _wide() + 70.0)
	for side: float in [-1.0, 1.0]:                           # two posts, painted in three strokes each
		var x := side * wide * 0.33
		draw_line(Vector2(x, 8), Vector2(x + side * 3.0, -HIGH + 40.0), WOOD[0] * tone, 17.0, true)
		draw_line(Vector2(x - 2, 6), Vector2(x - 2 + side * 3.0, -HIGH + 40.0), WOOD[1] * tone, 11.0, true)
		draw_line(Vector2(x - 5, 2), Vector2(x - 5 + side * 3.0, -HIGH + 44.0), WOOD[2] * tone, 3.0, true)
	draw_texture_rect(_board, Rect2(-wide * 0.5, -HIGH, wide, 168.0), false, tone)
	_keys(Vector2(0, -HIGH + 62.0))
	var size := 38
	var w := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if w > wide - 44.0:
		size = int(size * (wide - 44.0) / w)
		w = wide - 44.0
	draw_string(_font, Vector2(-w * 0.5, -HIGH + 142.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, LEAD)


func _key_wide(word: String) -> float:
	return maxf(74.0, _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 34.0)


func _wide() -> float:
	var w := 0.0
	for a: String in actions:
		w += _key_wide(_says(a)) + 14.0
	return maxf(w, _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x)


## The keys one after the other; the one whose turn it is lies lower, so the rhythm is seen.
func _keys(at: Vector2) -> void:
	var all := actions.map(func(a: String) -> String: return _says(a))
	var wide := -14.0
	for word: String in all:
		wide += _key_wide(word) + 14.0
	var x := at.x - wide * 0.5
	var beat := (_t / 22) % (all.size() + 2)
	for i in all.size():
		var word: String = all[i]
		var w := _key_wide(word)
		var down := 5.0 if beat == i else 0.0
		draw_texture_rect(_cap, Rect2(x, at.y - 40.0 + down, w, 80.0), false, tone if down == 0.0 else tone * Color(1.0, 0.90, 0.70))
		var tw := _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		draw_string(_font, Vector2(x + (w - tw) * 0.5, at.y + 13.0 + down), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, LEAD)
		x += w + 14.0
