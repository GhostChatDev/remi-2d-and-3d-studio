class_name RunHud
extends Node2D
## All that stands still on the picture: numbers in the corners, the health of a boss, arrows and warnings, cards, menus,
## the title with its parade, the how-to-play page, the count and the end.

const INK: Color = Color("#15121c")
const CREAM: Color = Color("#fff8ec")
const GOLD: Color = Color("#ffe06a")
const GREY: Color = Color("#9fb0b8")
const RED: Color = Color("#ff6a4a")
const HATS_MAX: int = 5
const MID: Vector2 = Vector2(160, 90)
const HOW: Array = [["stand~f", "p", "MOVE", "ARROWS OR A D", "STICK"], ["stand~u45", "p", "AIM UP, DOWN, SLANTED", "UP / DOWN", "STICK"], ["crouch~f", "p", "DUCK", "DOWN", "STICK DOWN"], ["air~f", "p", "JUMP", "Z OR SPACE", "A"],
	["run~f", "g", "FIRE, KNIFE WHEN CLOSE", "X OR J", "X"], ["throw_item", "x", "THROW A CYMBAL BOMB", "C OR L", "B"], ["stand~d45", "g", "STAND STILL AND AIM", "SHIFT", "R SHOULDER"]]

var game: RunGame
var _back: SprScene


func _init() -> void:
	_back = SprScene.build("harbour")
	_back.show_behind_parent = true
	add_child(_back)


func text(what: String, at: Vector2, colour: Color = CREAM, align: float = 0.0, small: bool = false) -> void:
	SprFont.draw(self, what, at.round(), colour, {"align": align, "outline": INK, "small": small})


func _draw() -> void:
	var m := game.mode
	_back.visible = m in [RunGame.Mode.TITLE, RunGame.Mode.HOW, RunGame.Mode.COUNT, RunGame.Mode.WON, RunGame.Mode.LOST]
	_back.scroll(game.clock * (0.7 if not ActJuice.calm else 0.2))
	_back.modulate = Color(0.55, 0.55, 0.7) if m in [RunGame.Mode.HOW, RunGame.Mode.LOST] else Color.WHITE
	match m:
		RunGame.Mode.TITLE: _title()
		RunGame.Mode.HOW: _how()
		RunGame.Mode.PLAY: _play()
		RunGame.Mode.PAUSE:
			_play()
			_pause()
		RunGame.Mode.CONTINUE:
			_play()
			_shade(0.6)
			SprBig.text(self, "GO ON?", Vector2(160, 40), 3, "fire")
			SprBig.text(self, str(ceili((RunGame.COUNT_DOWN - game.t) / 60.0)), Vector2(160, 72), 4)
			text("PRESS JUMP. THE POINTS START AGAIN, THE BAND STAYS FREE.", Vector2(160, 124), CREAM, 0.5, true)
		RunGame.Mode.COUNT: _count()
		RunGame.Mode.WON: _won()
		RunGame.Mode.LOST: _lost()
	_circle()


func _shade(much: float) -> void:
	draw_rect(Rect2(0, 0, 320, 180), Color(0.06, 0.04, 0.1, much))


## The closing circle between two parts, round the first hero.
func _circle() -> void:
	if game.wipe <= 0.0:
		return
	var at := MID
	if game.stage != null and not game.stage.heroes.is_empty() and is_instance_valid(game.stage.heroes[0]):
		at = (game.stage.heroes[0].middle() - Vector2(game.stage.camera.corner)).clamp(Vector2(20, 30), Vector2(300, 150))
	var r := (1.0 - game.wipe) * (1.0 - game.wipe) * 330.0
	draw_arc(at, r + 200.0, 0.0, TAU, 64, INK, 400.0)
	if r > 2.0:
		draw_arc(at, r, 0.0, TAU, 64, GOLD, 2.0)


# --- while playing

func _play() -> void:
	var s := game.stage
	if s == null:
		return
	for h in s.heroes:
		_player(h, h.who == 0)
	if s.boss != null and is_instance_valid(s.boss) and s.boss.st != "dead":
		_boss_bar(s.boss)
	if game.go_t > 0 and game.go_t % 20 > 6:
		RunArt.draw(self, "arrow", 0, Vector2(292 + (game.go_t / 4 % 3), 78))
		SprBig.text(self, "GO!", Vector2(292, 50), 2, "fire")
	if s.bridge_warning() and s.bridge % 12 < 8:
		SprBig.text(self, "DUCK!", Vector2(160, 44), 2, "fire")
		RunArt.draw(self, "arrow", 0, Vector2(300, 100), true)
	if game.card > 12:
		var k := clampf((RunGame.CARD - game.card) / 14.0, 0.0, 1.0)
		var out := clampf((26 - game.card) / 14.0, 0.0, 1.0)
		var x := lerpf(-170, 160, 1.0 - pow(1.0 - k, 3.0)) + out * out * 340.0
		draw_rect(Rect2(0, 64, 320, 34), Color(0.08, 0.06, 0.1, 0.62 * k * (1.0 - out)))
		text("PART %d" % (game.part_i + 1), Vector2(x, 68), GOLD, 0.5)
		text(s.part.title, Vector2(320 - x, 82), CREAM, 0.5)


func _player(h: RunHero, first: bool) -> void:
	var x := 5.0 if first else 214.0
	var own: int = game.score.points[h.who]
	text("%d" % own, Vector2(x, 4), CREAM)
	var life := life_look(game.score.lives[h.who])
	for i in int(life[0]):
		RunArt.draw(self, "life", h.who, Vector2(x - 1 + i * 11, 13))
	if life[1] != "":
		text(life[1], Vector2(x + 13, 17), CREAM)
	var gun: Dictionary = RunGuns.ALL[h.gun_id]
	var y := 166.0
	draw_rect(Rect2(x - 2, y - 3, 100, 15), Color(0.08, 0.06, 0.1, 0.62))
	if h.gun_id == "pea":
		RunArt.draw(self, "pea", 0, Vector2(x + 7, y + 5))
		text("--", Vector2(x + 18, y), GREY)
	else:
		RunArt.draw(self, "sign_" + h.gun_id, 0, Vector2(x + 8, y + 14))
		text(str(h.ammo), Vector2(x + 20, y), CREAM if h.ammo > int(gun.ammo) / 5 or game.clock % 16 < 8 else RED)
	RunArt.draw(self, "grenade", 0, Vector2(x + 58, y + 5))
	text(str(h.bombs), Vector2(x + 66, y), CREAM if h.bombs > 0 else RED)
	if h.st == "dead" and game.score.lives[h.who] <= 0 and game.back_in[h.who] == 0:
		text("OUT", Vector2(x, 16), RED)
	if h.ride != null and is_instance_valid(h.ride):
		for i in RunWalker.HP:
			draw_rect(Rect2(x + i * 9, y - 9, 8, 5), INK)
			draw_rect(Rect2(x + 1 + i * 9, y - 8, 6, 3), RED if i < h.ride.hp else Color("#3a3444"))


## Up to HATS_MAX lives are hats; more are one hat and a number, so none is ever hidden. [hats, words]
static func life_look(lives: int) -> Array:
	return [maxi(lives, 0), ""] if lives <= HATS_MAX else [1, "X %d" % lives]


func _boss_bar(b: RunBoss) -> void:
	var r := Rect2(108, 171, 100, 6)
	text(b.title, Vector2(158, 160), CREAM, 0.5)
	draw_rect(r.grow(1), INK)
	draw_rect(r, Color("#3a2030"))
	draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * b.health()), 6)), RED if b.parts[b.core].flash < 2 else Color.WHITE)
	draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * b.health()), 2)), Color("#ffb08a"))


func _pause() -> void:
	_shade(0.62)
	SprBig.text(self, "PAUSE", Vector2(160, 18), 3)
	var values := {"MUSIC": SndBox.volume("Music"), "SOUNDS": SndBox.volume("Sfx")}
	for i in RunGame.PAUSE_MENU.size():
		var id: String = RunGame.PAUSE_MENU[i]
		var y := 58 + i * 15
		var on := i == game.menu_i
		text(id, Vector2(100, y), GOLD if on else CREAM)
		if on:
			RunArt.draw(self, "note", game.clock / 6 % 4, Vector2(90, y + 9))
		if values.has(id):
			for k in 10:
				draw_rect(Rect2(184 + k * 6, y + 1, 5, 7), INK)
				draw_rect(Rect2(185 + k * 6, y + 2, 3, 5), GOLD if k < roundi(values[id] * 10.0) else Color("#3a3444"))
		elif id == "LESS MOTION":
			text("ON" if ActJuice.calm else "OFF", Vector2(184, y), GOLD if ActJuice.calm else GREY)
	text("LEFT AND RIGHT CHANGE THE VOLUME", Vector2(160, 158), GREY, 0.5, true)


# --- title and pages

func _parade(y: float, people: Array, gap: float, speed: float = 0.9) -> void:
	var wide := maxf(people.size() * gap + 60.0, 380.0)
	for i in people.size():
		var x := fposmod(game.clock * speed + i * gap, wide) - 30.0
		var p: Array = people[i]
		RunArt.person(self, p[0], p[1], "loop", fmod(game.clock * speed / 40.0 + i * 0.37, 1.0), Vector2(x, y), false)


func _ground() -> void:
	var sheet := SprTiles.texture("harbour")
	var off := posmod(int(game.clock * 0.0), 16)
	for x in 21:
		for y in 2:
			var mask := 14 if y == 0 else 15
			draw_texture_rect_region(sheet, Rect2(x * 16 - off, 160 + y * 16, 16, 16), SprTiles.region(SprTiles.ground(mask)))


func _title() -> void:
	_ground()
	_parade(160, [["drum", "walk~play"], ["tuba", "walk~play"], ["trumpet", "walk~play"], ["hero2_x", "walk"], ["hero1_x", "walk"]], 44.0)
	var x := fposmod(game.clock * 0.9 + 5 * 44.0 + 70.0, 380.0) - 30.0
	RunArt.person(self, "soldier", "run~panic", "loop", fmod(game.clock / 22.0, 1.0), Vector2(x, 160), false)
	RunArt.person(self, "officer", "run~panic", "loop", fmod(game.clock / 20.0 + 0.4, 1.0), Vector2(x - 24, 160), false)
	var hop := absf(sin(game.clock * 0.07)) * 3.0
	SprBig.text(self, "BRASS", Vector2(112, 8 - hop), 4)
	SprBig.text(self, "AND", Vector2(191, 20), 2, "steel")
	SprBig.text(self, "BOOTS", Vector2(196, 34 - (3.0 - hop)), 4, "fire")
	for i in 5:
		var k := fmod(game.clock / 130.0 + i * 0.2, 1.0)
		RunArt.draw(self, "note" if i % 2 else "note_big", game.clock / 8 % 4, Vector2(40 + i * 62 + sin(k * 9.0 + i) * 8, 120 - k * 110))
	draw_rect(Rect2(112, 71, 96, 46), Color(0.08, 0.06, 0.1, 0.6))
	for i in RunGame.TITLE_MENU.size():
		var on := i == game.menu_i
		text(RunGame.TITLE_MENU[i], Vector2(160, 74 + i * 11), GOLD if on and game.clock % 30 < 24 else (CREAM if not on else Color("#ffb04a")), 0.5)
	var best := RunScore.best()
	if not best.is_empty():
		text("BEST %d" % int(best.points), Vector2(316, 169), GOLD, 1.0)


func _how() -> void:
	text("HOW TO PLAY", Vector2(160, 5), GOLD, 0.5)
	text("KEYBOARD", Vector2(182, 16), GREY, 0.0, true)
	text("CONTROLLER", Vector2(266, 16), GREY, 0.0, true)
	for i in HOW.size():
		var row: Array = HOW[i]
		var y := 22 + i * 13
		draw_rect(Rect2(8, y, 304, 12), Color(0.08, 0.06, 0.1, 0.55 if i % 2 else 0.35))
		text(row[2], Vector2(16, y + 2), CREAM)
		text(row[3], Vector2(182, y + 4), GOLD, 0.0, true)
		text(row[4], Vector2(266, y + 4), GOLD, 0.0, true)
	_ground()
	text("ONE HIT AND YOU FALL.  SHOOT THE ROPES OF THE BAND.  JUMP ON THE DRUM TO RIDE.", Vector2(160, 167), CREAM, 0.5, true)
	for i in HOW.size():
		var row: Array = HOW[i]
		RunArt.person(self, "hero1_" + row[1], row[0], "active" if row[1] == "x" else "loop", fmod(game.clock / 50.0 + i * 0.1, 1.0), Vector2(28 + i * 44, 160), false)


# --- the end

func _count() -> void:
	_ground()
	var band: Array = []
	for kind: String in game.score.freed:
		for i in int(game.score.freed[kind]):
			band.append([kind, "walk~play"])
	band.append(["hero1_x", "walk"])
	if game.two:
		band.append(["hero2_x", "walk"])
	_parade(160, band, 30.0, 1.0)
	draw_rect(Rect2(40, 29, 240, 50), Color(0.05, 0.03, 0.1, 0.62))
	SprBig.text(self, "THE BAND IS BACK!", Vector2(160, 8), 2)
	var lines := game.score.count(game.two)
	for i in lines.size():
		if i > game.count_i:
			break
		var n: int = lines[i][1] if i < game.count_i else game.count_n
		var y := 34 + i * 15
		text(lines[i][0], Vector2(50, y), CREAM)
		text("%d X %d" % [n, lines[i][2]], Vector2(210, y), GREY, 1.0)
		text(str(n * int(lines[i][2])), Vector2(274, y), GOLD, 1.0)
	SprBig.text(self, str(game.score.total()), Vector2(160, 80), 3, "ice")
	if game.count_over():
		text("RANK: " + RunScore.rank(game.score.total()), Vector2(160, 110), GOLD, 0.5)
		if game.new_best and game.clock % 24 < 17:
			text("A NEW BEST!", Vector2(160, 121), RED, 0.5)


func _won() -> void:
	_ground()
	var list: Array = [["hero1_x", "win"], ["tuba", "stand~play"], ["trumpet", "stand~play"], ["drum", "stand~play"], ["soldier", "laugh"], ["cook", "flag"], ["officer", "salute"]]
	if game.two:
		list.insert(1, ["hero2_x", "win"])
	for i in list.size():
		var hop := absf(sin(game.clock * 0.1 + i)) * 4.0
		RunArt.person(self, list[i][0], list[i][1], "loop", fmod(game.clock / 34.0 + i * 0.2, 1.0), Vector2(160 + (i - (list.size() - 1) * 0.5) * 36, 160 - hop), i > 4)
	SprBig.text(self, "THE END", Vector2(160, 14), 4)
	for i in 3:
		text(["THE GREAT HUSH FELL OVER A TUBA.", "THE SOLDIERS TOOK OFF THEIR EAR MUFFS", "AND ASKED FOR ONE MORE SONG."][i], Vector2(160, 56 + i * 12), CREAM, 0.5)
	for i in 6:
		RunArt.draw(self, "note", (game.clock / 8 + i) % 4, Vector2(30 + i * 52, 116 + sin(game.clock * 0.05 + i) * 7))
	if game.t > 60 and game.clock % 40 < 28:
		text("PRESS JUMP", Vector2(160, 98), GOLD, 0.5)


func _lost() -> void:
	_ground()
	SprBig.text(self, "ALL IS QUIET", Vector2(160, 30), 3, "ice")
	text("THE HUSH HAS WON. FOR NOW.", Vector2(160, 66), CREAM, 0.5)
	text("%d POINTS" % game.score.total(), Vector2(160, 80), GOLD, 0.5)
	for i in 3:
		RunArt.person(self, "soldier", "laugh", "loop", fmod(game.clock / 26.0 + i * 0.3, 1.0), Vector2(196 + i * 26, 160), true)
	RunArt.person(self, ["tuba", "trumpet", "drum"][game.clock / 200 % 3], "tied", "loop", fmod(game.clock / 90.0, 1.0), Vector2(110, 160), false)
	if game.t > 60 and game.clock % 40 < 28:
		text("PRESS JUMP", Vector2(160, 104), CREAM, 0.5)
