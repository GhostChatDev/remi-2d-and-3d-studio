class_name CasEnding
extends RefCounted
## Three ends: dawn (the Host has his name again), chair (Orrin keeps the house), night (a run of the Turning House won).

const WORDS: Dictionary = {"dawn": "DAWN", "chair": "THE CHAIR", "night": "ONE NIGHT WON"}

var which: String
var facts: Array
var game: CasGame
var clock: int = 0
var back: Texture2D
var tiles: Texture2D
var told: bool = false
var _light: float = 0.0               # 0 the last of the night, 1 the sun is up


func begin(g: CasGame, how: String, what: Array) -> void:
	game = g
	which = how
	facts = what
	back = load("res://games/castle/art/hall_back.png")
	tiles = load("res://games/castle/art/hall_tiles.png")
	CasMusic.play("rest")
	g.talk({"dawn": CasWords.DAWN, "chair": CasWords.CHAIR, "night": CasWords.NIGHT_WON}[how], func() -> void: told = true)


func step() -> void:
	clock += 1
	if told and clock > 40 and (Input.is_action_just_pressed("act_jump") or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("cas_pause")):
		SndBox.play("select")
		game.through(game.to_title)


func draw(on: CanvasItem) -> void:
	var t := game.clock
	if which == "dawn":
		_dawn(on, move_toward(_light, 1.0 if told else 0.7 - 0.7 * game.lines.size() / CasWords.DAWN.size(), 0.004))
	else:
		on.draw_texture_rect_region(back, Rect2(0, 0, 320, 180), Rect2(0, 0, 320, 180), Color.WHITE if which == "night" else Color(0.6, 0.5, 0.75))
	var inside := which == "chair"
	if inside:
		on.draw_texture_rect_region(back, Rect2(0, 0, 320, 180), Rect2(0, 180, 320, 180), Color(0.55, 0.45, 0.7))
	for x in 20:
		for y in 4:
			on.draw_texture_rect_region(tiles, Rect2(x * 16, 116 + y * 16, 16, 16), SprTiles.region(SprTiles.ground(14 if y == 0 else 15)), Color(1.1, 0.95, 0.85) if which == "dawn" else Color(0.75, 0.7, 0.9))
	var hero := SprSheet.open("res://games/castle/art/hero")
	var beat := fmod(t / 48.0, 1.0)
	match which:
		"dawn":
			var guests := ["maid", "cook", "footman", "librarian", "archer", "butler"]
			for i in guests.size():
				var x := fposmod(330.0 + i * 34 - t * 0.35, 560.0) - 60.0
				SprSheet.open("res://games/castle/art/" + guests[i]).draw(on, "walk", "loop", fmod(t / 50.0 + i * 0.17, 1.0), Vector2(roundf(x), 116), true, Color(1.1, 1.0, 0.92))
			hero.draw(on, "win" if told else "idle", "loop", beat, Vector2(150, 116), false)
			SprSheet.open("res://games/castle/art/maid").draw(on, "idle", "loop", beat, Vector2(176, 116), true, Color(1.25, 1.0, 0.85))
		"chair":
			_throne(on, Vector2(160, 116))
			hero.draw(on, "idle", "loop", beat, Vector2(160, 112), false, Color(0.75, 0.6, 0.85))
			for i in 6:
				var x := 40.0 + i * 48
				on.draw_rect(Rect2(x - 2, 106, 4, 10), Color("#d8c8b0"))
				CasProps.flame(on, Vector2(x, 106), t / 6 + i, Color("#b83a6a"))
		"night":
			hero.draw(on, "win", "loop", beat, Vector2(160, 116), false)
			for i in 26:
				var p := Vector2(fposmod(i * 47.3 + t * 0.2, 320.0), fposmod(i * 31.7 - t * (0.3 + i % 3 * 0.1), 116.0))
				on.draw_rect(Rect2(p.round(), Vector2(1, 2)), Color("#ffb050") if i % 3 else Color("#fff0a0"))
	if game.lines.is_empty():
		var a := clampf(clock / 30.0, 0.0, 1.0)
		on.draw_rect(Rect2(0, 0, 320, 180), Color(0.03, 0.01, 0.06, (0.12 if which == "dawn" else 0.45) * a))
		SprBig.text(on, WORDS[which], Vector2(160, 18), 3, {"dawn": "gold", "chair": "rose", "night": "ice"}[which])
		for i in facts.size():
			SprFont.draw(on, facts[i], Vector2(160, 130 + i * 12), Color(Color("#f4e8c8"), a), {"align": 0.5, "outline": Color(Color("#140c1c"), a)})
		if which == "chair":
			SprFont.draw(on, "There is another end.", Vector2(160, 52), Color(Color("#e0b0c8"), a), {"align": 0.5, "outline": Color("#140c1c")})
		if clock > 40 and t / 20 % 2:
			SprFont.draw(on, "Z", Vector2(308, 168), Color("#ffe27a"), {"outline": Color("#140c1c")})


## The sky grows light in bands with a dithered edge, the sun comes up behind the black towers.
func _dawn(on: CanvasItem, k: float) -> void:
	_light = k
	var night: Array[Color] = [Color("#14122e"), Color("#242048"), Color("#40305e"), Color("#6a3c66")]
	var day: Array[Color] = [Color("#4a5c9c"), Color("#9a7ab0"), Color("#f09a7c"), Color("#ffd890")]
	for i in 29:
		var part := i / 28.0 * 3.0
		var n := mini(int(part), 2)
		var c := night[n].lerp(night[n + 1], part - n).lerp(day[n].lerp(day[n + 1], part - n), k)
		on.draw_rect(Rect2(0, i * 4, 320, 4), c)
		for x in 40:
			on.draw_rect(Rect2(x * 8 + i % 2 * 4, i * 4 - 1, 4, 1), c)
	var sun := Vector2(236, 128 - 58 * k)
	for ring in 4:
		on.draw_circle(sun.round(), 46.0 - ring * 9, Color(1.0, 0.85, 0.55, 0.10 + 0.05 * ring))
	on.draw_circle(sun.round(), 15, Color("#fff4c8"))
	for i in 9:                                          # thin clouds, lit from below
		var x := fposmod(i * 83.0 + game.clock * (0.03 + i % 3 * 0.02), 420.0) - 60.0
		var y := 14.0 + i * 37 % 62
		on.draw_rect(Rect2(roundf(x), y, 40 + i % 4 * 12, 2), Color("#e8a0a0", 0.25 + 0.4 * k))
		on.draw_rect(Rect2(roundf(x) + 8, y + 2, 24 + i % 3 * 10, 1), Color("#ffe0b0", 0.2 + 0.5 * k))
	var stone := Color("#1a1230").lerp(Color("#4a2c50"), k)
	for t: Array in [[6, 26, 52], [44, 16, 30], [84, 22, 70], [262, 24, 46], [296, 18, 74]]:
		var top: float = 116.0 - t[2]
		on.draw_rect(Rect2(t[0], top, t[1], t[2]), stone)
		on.draw_colored_polygon([Vector2(t[0] - 4, top), Vector2(t[0] + t[1] * 0.5, top - t[1] * 1.1), Vector2(t[0] + t[1] + 4, top)], stone.darkened(0.15))
		on.draw_rect(Rect2(t[0] + t[1] - 2, top, 2, t[2]), stone.lightened(0.25 * k))
	on.draw_rect(Rect2(0, 104, 320, 12), stone.darkened(0.1))


func _throne(on: CanvasItem, at: Vector2) -> void:
	on.draw_rect(Rect2(at.x - 17, at.y - 66, 34, 66), Color("#140c1c"))
	on.draw_rect(Rect2(at.x - 16, at.y - 65, 32, 64), Color("#6a1a38"))
	on.draw_rect(Rect2(at.x - 12, at.y - 60, 24, 40), Color("#8a2a48"))
	for x: float in [-17.0, 14.0]:
		on.draw_rect(Rect2(at.x + x, at.y - 70, 3, 70), Color("#d8a848"))
		on.draw_rect(Rect2(at.x + x - 1, at.y - 73, 5, 4), Color("#ffe8a0"))
