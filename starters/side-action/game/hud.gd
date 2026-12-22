class_name GameHud
extends Node2D
## Words, health and menus. Only reads the game (main.gd).

var game: GameMain


func _draw() -> void:
	var col := GameData.COLOURS
	match game.mode:
		GameMain.Mode.TITLE:
			draw_rect(Rect2(0, 48, 320, 56), Color(col.line, 0.72))
			_big(Vector2(160, 55), ProjectSettings.get_setting("application/config/name"), 3.0, col.ink)
			ActText.write(self, Vector2(160, 79), "PRESS JUMP (Z, SPACE OR A)", col.goal if game.clock / 30 % 2 == 0 else col.ink, true)
			ActText.write(self, Vector2(160, 92), "X CUT   UP+X LIFT   C DASH   ESC PAUSE", col.edge, true)
			return
		GameMain.Mode.WON: _words("YOU ARE THERE", "%d.%d S    JUMP: AGAIN" % [game.clock / 60, game.clock % 60 / 6], col.goal)
		GameMain.Mode.LOST: _words("DOWN", "JUMP: AGAIN", col.scarf)
		GameMain.Mode.PAUSE:
			draw_rect(Rect2(90, 48, 140, 84), Color(col.line, 0.92))
			for i in game.menu.size():
				ActText.write(self, Vector2(160, 58 + i * 12), "> %s <" % game.menu_word(i) if i == game.menu_at else game.menu_word(i), col.goal if i == game.menu_at else col.ink, true)
	var hero := game.room.hero
	for i in ceili(hero.feel.max_hp / 2.0):              # one pip is two points
		draw_rect(Rect2(6 + i * 9, 6, 8, 6), col.line)
		draw_rect(Rect2(7 + i * 9, 7, 3 * clampi(hero.hp - i * 2, 0, 2), 4), col.scarf if hero.hp > 3 or game.clock / 8 % 2 == 0 else Color.WHITE)
	if game.combo_left > 0 and game.combo > 1:
		_big(Vector2(290, 40), str(game.combo), 2.0 + maxf(game.combo_left - 50, 0) * 0.15, col.goal)
		ActText.write(self, Vector2(290, 58), "HITS", col.goal, true)


func _words(big: String, small: String, colour: Color) -> void:
	draw_rect(Rect2(0, 24, 320, 46), Color(GameData.COLOURS.line, 0.8))
	_big(Vector2(160, 31), big, 3.0, colour)
	ActText.write(self, Vector2(160, 57), small, GameData.COLOURS.ink, true)


func _big(at: Vector2, text: String, k: float, colour: Color) -> void:
	k = minf(k, 300.0 / maxf(ActText.width(text), 1.0))
	draw_set_transform(at, 0.0, Vector2(k, k))
	ActText.write(self, Vector2.ZERO, text, colour, true)
	draw_set_transform(Vector2.ZERO)
