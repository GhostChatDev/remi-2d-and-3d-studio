class_name GameHud
extends Node2D
## Words, health and menus. Only reads the game (main.gd).

var game: GameMain


func _draw() -> void:
	var col := GameData.COLOURS
	var picture := get_viewport_rect().size
	var middle := picture * 0.5
	match game.mode:
		GameMain.Mode.TITLE:
			draw_rect(Rect2(0, middle.y - 42, picture.x, 56), Color(col.line, 0.72))
			_big(middle - Vector2(0, 35), ProjectSettings.get_setting("application/config/name"), 3.0, col.ink)
			ActText.write(self, middle - Vector2(0, 11), "PRESS JUMP (Z, SPACE OR A)", col.goal if game.clock / 30 % 2 == 0 else col.ink, true)
			ActText.write(self, middle + Vector2(0, 2), "X CUT   UP+X LIFT   C DASH   ESC PAUSE", col.edge, true)
			return
		GameMain.Mode.WON: _words("YOU ARE THERE", "%d.%d S    JUMP: AGAIN" % [game.clock / 60, game.clock % 60 / 6], col.goal)
		GameMain.Mode.LOST: _words("DOWN", "JUMP: AGAIN", col.scarf)
		GameMain.Mode.PAUSE:
			draw_rect(menu_box(), Color(col.line, 0.92))
			for i in game.menu.size():
				ActText.write(self, Vector2(middle.x, menu_box().position.y + 10 + i * 12), "> %s <" % game.menu_word(i) if i == game.menu_at else game.menu_word(i), col.goal if i == game.menu_at else col.ink, true)
	var hero := game.room.hero
	for i in ceili(hero.feel.max_hp / 2.0):              # one pip is two points
		draw_rect(Rect2(6 + i * 9, 6, 8, 6), col.line)
		draw_rect(Rect2(7 + i * 9, 7, 3 * clampi(hero.hp - i * 2, 0, 2), 4), col.scarf if hero.hp > 3 or game.clock / 8 % 2 == 0 else Color.WHITE)
	if game.combo_left > 0 and game.combo > 1:
		_big(Vector2(picture.x - 30, 40), str(game.combo), 2.0 + maxf(game.combo_left - 50, 0) * 0.15, col.goal)
		ActText.write(self, Vector2(picture.x - 30, 58), "HITS", col.goal, true)


func menu_box() -> Rect2:
	var size := Vector2(140, 24 + 12 * game.menu.size())
	return Rect2(((get_viewport_rect().size - size) * 0.5).floor(), size)


func _words(big: String, small: String, colour: Color) -> void:
	var picture := get_viewport_rect().size
	draw_rect(Rect2(0, 24, picture.x, 46), Color(GameData.COLOURS.line, 0.8))
	_big(Vector2(picture.x * 0.5, 31), big, 3.0, colour)
	ActText.write(self, Vector2(picture.x * 0.5, 57), small, GameData.COLOURS.ink, true)


func _big(at: Vector2, text: String, k: float, colour: Color) -> void:
	k = minf(k, (get_viewport_rect().size.x - 20.0) / maxf(ActText.width(text), 1.0))
	draw_set_transform(at, 0.0, Vector2(k, k))
	ActText.write(self, Vector2.ZERO, text, colour, true)
	draw_set_transform(Vector2.ZERO)
