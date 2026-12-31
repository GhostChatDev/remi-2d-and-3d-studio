class_name GameHud
extends Control
## All words and signs over the picture: crosshair, health, money, time, who fell, the small map, the shop, the title. Only reads the game.

var game: GameMain
var _hits: float = 0.0
var _head: bool = false
var _kill: bool = false
var _hurts: Array[Dictionary] = []         # {from, t}
var _spots: Dictionary = {}                # name -> Rect2: what a finger may touch
var _k: float = 1.0
var _font: Font
var _wide: float = 6.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


func marked(head: bool, kill: bool) -> void:
	_hits = 1.0
	_head = head
	_kill = kill


func hurt_from(from: Vector3, _much: int) -> void:
	_hurts.append({"from": from, "t": 1.0})


func what_is_at(at: Vector2) -> String:
	for name_: String in _spots:
		if (_spots[name_] as Rect2).has_point(at):
			return name_
	return ""


## How large everything is: a phone held upright is high, but its words must fit between its sides.
static func scale_of(view: Vector2) -> float:
	return maxf(minf(view.y, view.x * 1.5) / 720.0, 0.6)


func _write(at: Vector2, text: String, size_: float, colour: Color, where: float = 0.5, most: float = INF) -> float:
	var px := maxi(int(size_ * _k), 6)
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide > most:
		px = maxi(int(px * most / wide), 6)
		wide = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := at - Vector2(wide * where, 0)
	draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(int(px * 0.14), 2), Color(GameData.COLOURS.ink, 0.75 * colour.a))
	draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)
	return wide


func _plate(r: Rect2, colour: Color = Color(0.07, 0.08, 0.10, 0.62)) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = colour
	b.set_corner_radius_all(int(7 * _k))
	draw_style_box(b, r)


func _draw() -> void:
	if game == null or GameMain.you == null:
		return
	_spots = {}
	_k = scale_of(size)
	var delta := get_process_delta_time()
	_hits = maxf(_hits - delta * 4.0, 0.0)
	for h in _hurts:
		h.t -= delta * 1.1
	_hurts = _hurts.filter(func(h: Dictionary) -> bool: return h.t > 0.0)
	match game.mode:
		"title": _title()
		"end": _end()
		_: _play()


func _title() -> void:
	var c := GameData.COLOURS
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.05, 0.07, 0.42))
	_write(Vector2(size.x * 0.5, size.y * 0.24), ProjectSettings.get_setting("application/config/name"), 74, c.paper, 0.5, size.x * 0.92)
	var w := minf(300 * _k, size.x * 0.44)
	for i in 2:
		var side: String = ["raider", "warden"][i]
		var about: Dictionary = GameData.SIDES[side]
		var r := Rect2(size.x * 0.5 + (i - 1) * (w + 12 * _k) + 6 * _k, size.y * 0.36, w, 128 * _k)
		var on := game.first_side == side
		_plate(r, Color(about.colour, 0.34) if on else Color(0.07, 0.08, 0.10, 0.6))
		if on:
			draw_rect(r, about.colour, false, 3.0 * _k)
		_write(r.position + Vector2(w * 0.5, 54 * _k), about.name, 34, about.colour, 0.5, w * 0.9)
		_write(r.position + Vector2(w * 0.5, 92 * _k), about.says, 18, c.paper, 0.5, w * 0.9)
		_spots[side] = r
	var phone := TchPad.on_a_phone()
	if fmod(game._t, 1.2) < 0.85:
		_write(Vector2(size.x * 0.5, size.y * 0.72), GameData.WORDS.begin_touch if phone else GameData.WORDS.begin, 34, c.light)
	if not phone:
		var keys: PackedStringArray = GameData.WORDS.keys.split("     ", false)
		var in_row := 5 if size.x > size.y else 2
		for i in range(0, keys.size(), in_row):
			_write(Vector2(size.x * 0.5, size.y * 0.80 + (i / in_row) * 28 * _k), "     ".join(keys.slice(i, i + in_row)), 18, c.paper, 0.5, size.x * 0.95)
	var easy := "%sEASY %s" % ["" if phone else "Down: ", "ON" if GameComfort.easy else "OFF"]
	var seen := "%sCOLOURS %s" % ["" if phone else "Up: ", GameComfort.COLOURS[game.colours]]
	_spots["easy"] = Rect2(0, 0, size.x * 0.5, size.y * 0.13)
	_spots["colours"] = Rect2(size.x * 0.5, 0, size.x * 0.5, size.y * 0.13)
	_write(Vector2(size.x * 0.25, size.y * 0.08), easy, 24, c.paper, 0.5, size.x * 0.45)
	_write(Vector2(size.x * 0.75, size.y * 0.08), seen, 24, c.paper, 0.5, size.x * 0.45)


func _end() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.05, 0.07, 0.6))
	_write(Vector2(size.x * 0.5, size.y * 0.20), game.said, 56, GameData.COLOURS.light if game.last_winner == GameMain.you.side else GameData.COLOURS.paper, 0.5, size.x * 0.92)
	_table(size.y * 0.28)
	if game._t > 0.6:
		_write(Vector2(size.x * 0.5, size.y * 0.90), GameData.WORDS.again_touch if TchPad.on_a_phone() else GameData.WORDS.again, 30, GameData.COLOURS.paper)


func _table(y: float) -> void:
	var w := minf(640 * _k, size.x * 0.94)
	var x := (size.x - w) * 0.5
	var rows := GameMain.all.duplicate()
	rows.sort_custom(func(a: GameSoldier, b: GameSoldier) -> bool: return a.kills > b.kills if a.side == b.side else a.side == GameMain.you.side)
	_plate(Rect2(x, y, w, (rows.size() + 1) * 34 * _k + 10 * _k))
	for i in rows.size() + 1:
		var at := y + (i * 34 + 27) * _k
		if i == 0:
			for h: Array in [["fell", 0.70], ["down", 0.84]]:
				_write(Vector2(x + w * h[1], at), h[0], 16, GameData.COLOURS.low)
			continue
		var s: GameSoldier = rows[i - 1]
		var colour: Color = GameData.SIDES[s.side].colour
		_write(Vector2(x + 16 * _k, at), s.called, 22, colour if s != GameMain.you else GameData.COLOURS.paper, 0.0)
		_write(Vector2(x + w * 0.70, at), str(s.kills), 22, GameData.COLOURS.paper)
		_write(Vector2(x + w * 0.84, at), str(s.deaths), 22, GameData.COLOURS.paper)


func _play() -> void:
	var c := GameData.COLOURS
	var me := GameMain.you
	var s := GameMain.eyes if GameMain.eyes != null else me
	var middle := size * 0.5
	var g := s.facts()
	var scope: bool = s.zoom and g.zoom > 2.0
	if scope:
		_scope(middle)
	elif s.alive():
		var goal: float = 5.0 + s.spread() * size.y / GameData.CAMERA.wide
		_wide = lerpf(_wide, minf(goal, size.y * 0.16), 0.35)
		if not s.zoom:
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				var a := middle + d * _wide
				draw_line(a, a + d * 9 * _k, Color(c.ink, 0.7), 4.0 * _k)
				draw_line(a + d, a + d * 8.5 * _k, c.good, 2.0 * _k)
		draw_circle(middle, 2.0 * _k, c.hurt if s.zoom else c.good)
	if _hits > 0.0:
		var tone: Color = c.hurt if _kill else c.light if _head else c.paper
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(middle + d * (8 + 5 * _hits) * _k, middle + d * (17 + 6 * _hits) * _k, Color(tone, _hits), 3.0 * _k)
	for h in _hurts:                                                    # a red arc on the side it came from
		var way: Vector3 = Basis(Vector3.UP, -s.yaw) * (h.from - s.global_position)
		var a := atan2(way.z, way.x)
		draw_arc(middle, 105 * _k, a - 0.34, a + 0.34, 14, Color(c.hurt, h.t * 0.85), 11 * _k)
	_top()
	_map(s)
	_low(s)
	_news()
	if s != me:
		_write(Vector2(middle.x, size.y * 0.30), GameData.WORDS.down % s.called, 22, c.paper, 0.5, size.x * 0.9)
	var to_do := ""
	if me.alive():
		if me.busy > 0.0:
			var part: float = me.busy / GameData.MATCH["plant" if me.charge else "defuse"]
			var r := Rect2(middle.x - 130 * _k, size.y * 0.62, 260 * _k, 14 * _k)
			_plate(r.grow(4 * _k))
			draw_rect(Rect2(r.position, Vector2(r.size.x * part, r.size.y)), c.light)
		elif me.charge and GameTown.site(me.global_position) != "" and game.mode == "round":
			to_do = GameData.WORDS.plant
		elif me.side == "warden" and GameMain.charge.state == "set" and me.global_position.distance_to(GameMain.charge.place) < 1.7:
			to_do = GameData.WORDS.defuse
		elif me.charge:
			_write(Vector2(middle.x, 92 * _k + _under() * 0.3), GameData.WORDS.you_have, 20, GameData.SIDES.raider.colour)
	if to_do != "":
		_write(Vector2(middle.x, size.y * 0.66), to_do, 26, c.light)
	if game.said != "" and (game.mode == "over" or game._t < 2.6):
		var rise := clampf(game._t * 5.0, 0.0, 1.0)
		_plate(Rect2(0, size.y * 0.19, size.x, 104 * _k * rise), Color(0.05, 0.06, 0.08, 0.62))
		if rise > 0.7:
			_write(Vector2(middle.x, size.y * 0.19 + 52 * _k), game.said, 44, c.light if game.last_winner == me.side or game.mode != "over" else c.paper, 0.5, size.x * 0.94)
			_write(Vector2(middle.x, size.y * 0.19 + 88 * _k), game.said_small, 22, c.paper, 0.5, size.x * 0.94)
	if game.player.shop:
		_shop(me)


func _top() -> void:
	var c := GameData.COLOURS
	var me := GameMain.you
	var other := "warden" if me.side == "raider" else "raider"
	var x := size.x * 0.5
	var y := 10 * _k
	_plate(Rect2(x - 118 * _k, y, 236 * _k, 46 * _k))
	var left := maxi(ceili(game.left), 0)
	var set_: bool = GameMain.charge.state == "set" and game.mode == "round"
	_write(Vector2(x, y + 34 * _k), "SET" if set_ else "%d:%02d" % [left / 60, left % 60], 30, c.hurt if set_ or left < 10 and game.mode == "round" else c.paper)
	_write(Vector2(x - 86 * _k, y + 34 * _k), str(game.wins[me.side]), 30, GameData.SIDES[me.side].colour)
	_write(Vector2(x + 86 * _k, y + 34 * _k), str(game.wins[other]), 30, GameData.SIDES[other].colour)
	for k in 2:                                                         # who still stands: one small mark for each
		var side: String = [me.side, other][k]
		var n := 0
		for s: GameSoldier in GameMain.all:
			if s.side == side:
				var at := Vector2(x + (k * 2 - 1) * (62 - n * 11) * _k, y + 53 * _k)
				draw_circle(at, 4 * _k, GameData.SIDES[side].colour if s.alive() else Color(0.1, 0.1, 0.12, 0.6))
				n += 1


## An upright picture is narrow: time and score have a row of their own over the small map.
func _under() -> float:
	return 62.0 * _k if size.y > size.x else 0.0


func _low(s: GameSoldier) -> void:
	var c := GameData.COLOURS
	var touch := TchPad.on()
	var y := size.y - 24 * _k if not touch else 214 * _k + _under()                # over the thumbs nobody can read
	var x := 18 * _k
	_plate(Rect2(x - 6 * _k, y - 34 * _k, 214 * _k, 46 * _k))
	_write(Vector2(x + 8 * _k, y), "+", 30, c.good if s.health > 30 else c.hurt, 0.0)
	_write(Vector2(x + 34 * _k, y), str(s.health), 32, c.paper if s.health > 30 else c.hurt, 0.0)
	var a := Vector2(x + 116 * _k, y - 10 * _k)
	draw_colored_polygon([a + Vector2(-9, -11) * _k, a + Vector2(9, -11) * _k, a + Vector2(9, 1) * _k, a + Vector2(0, 12) * _k, a + Vector2(-9, 1) * _k], Color(c.low, 1.0 if s.armour > 0 else 0.3))
	_write(Vector2(x + 134 * _k, y), str(s.armour), 28, c.paper if s.armour > 0 else Color(c.paper, 0.4), 0.0)
	_write(Vector2(x, y - 46 * _k if not touch else y + 40 * _k), "$ %d" % GameMain.you.money, 24, c.good, 0.0)
	var right := size.x - 18 * _k
	var has: Array = s.ammo.get(s.gun(), [0, 0])
	var gy := y if not touch else y - 46 * _k
	if s.slot != 2:
		_write(Vector2(right, gy), "/ %d" % has[1], 22, c.low, 1.0)
		_write(Vector2(right - 62 * _k, gy), str(has[0]), 36, c.hurt if has[0] <= s.facts().mag * 0.2 else c.paper, 1.0)
	_write(Vector2(right, gy - 40 * _k), s.gun().to_upper() + ("  ..." if s.loading > 0.0 else ""), 20, c.light, 1.0)


func _news() -> void:
	var y := 74 * _k
	if TchPad.on():
		y = 250 * _k + _under()
	for n in game.news:
		var x := size.x - 18 * _k
		var fade := clampf(n.t, 0.0, 1.0)
		x -= _write(Vector2(x, y), n.who.called, 19, Color(GameData.SIDES[n.who.side].colour, fade), 1.0) + 8 * _k
		x -= _write(Vector2(x, y), "%s%s" % [n.with, " (head)" if n.head else ""], 16, Color(GameData.COLOURS.low, fade), 1.0) + 8 * _k
		if n.by != null:
			_write(Vector2(x, y), n.by.called, 19, Color(GameData.SIDES[n.by.side].colour, fade), 1.0)
		y += 27 * _k


## The town from above, turned with the eyes; only what one's own side sees.
func _map(s: GameSoldier) -> void:
	var r := 78.0 * _k
	var at := Vector2(r + 14 * _k, r + 14 * _k + _under())
	draw_circle(at, r + 3 * _k, Color(0.05, 0.06, 0.08, 0.7))
	var metre := r / 22.0
	var turn := func(p: Vector3) -> Vector2:
		var w: Vector3 = Basis(Vector3.UP, -s.yaw) * (p - s.global_position)
		return Vector2(w.x, w.z) * metre
	var c := GameTown.cell_of(s.global_position)
	for z in range(c.y - 10, c.y + 11):
		for x in range(c.x - 10, c.x + 11):
			var sign := GameTown.at(x, z)
			if sign == "#":
				continue
			var p: Vector2 = turn.call(GameTown.middle(Vector2i(x, z)))
			if p.length() > r - 4 * _k:
				continue
			var tone := Color("#8a7c62") if sign not in "cC" else Color("#5a4a34")
			if sign in "ab":
				tone = Color("#a5553c")
			draw_circle(at + p, GameData.TILE * metre * 0.60, Color(tone, 0.95))
	for site: String in ["a", "b"]:
		var all: Array = GameMain.town.cells[site]
		var p: Vector2 = turn.call(GameTown.middle(all[all.size() / 2]))
		_write(at + p.limit_length(r - 10 * _k) + Vector2(0, 7 * _k), site.to_upper(), 20, GameData.COLOURS.paper)
	for o: GameSoldier in GameMain.all:
		var p: Vector2 = turn.call(o.global_position)
		var mine := o.side == GameMain.you.side
		if not o.alive() or not mine and not _seen(o):
			continue
		draw_circle(at + p.limit_length(r - 5 * _k), 5.0 * _k, GameData.COLOURS.ink)
		draw_circle(at + p.limit_length(r - 5 * _k), 3.8 * _k, GameData.COLOURS.paper if o == s else GameData.COLOURS.good if mine else GameData.COLOURS.hurt)
	if GameMain.charge.state in ["set", "lies"] and (GameMain.charge.state == "set" or GameMain.you.side == "raider"):
		draw_circle(at + (turn.call(GameMain.charge.place) as Vector2).limit_length(r - 5 * _k), 5 * _k, GameData.SIDES.raider.colour)


func _seen(o: GameSoldier) -> bool:
	for m: GameSoldier in game.minds:
		if m.side == GameMain.you.side and m.alive() and game.minds[m].foe == o:
			return true
	return GameMain.you.alive() and (o.global_position - GameMain.you.global_position).angle_to(GameMain.you.ahead()) < 0.7 and GameMain.you.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(GameMain.you.eye(), o.eye(), 1)).is_empty()


func _scope(middle: Vector2) -> void:
	var r := minf(size.x, size.y) * 0.46
	var ring := PackedVector2Array()
	var far := size.length()
	for i in 49:
		ring.append(middle + Vector2.from_angle(TAU * i / 48.0) * r)
	for i in 48:
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		draw_colored_polygon([ring[i], ring[i + 1], middle + Vector2.from_angle(b) * far, middle + Vector2.from_angle(a) * far], Color(0.01, 0.01, 0.015))
	draw_arc(middle, r, 0, TAU, 64, Color(0, 0, 0, 0.9), 8 * _k)
	draw_line(middle - Vector2(r, 0), middle + Vector2(r, 0), Color(0, 0, 0, 0.85), 1.6 * _k)
	draw_line(middle - Vector2(0, r), middle + Vector2(0, r), Color(0, 0, 0, 0.85), 1.6 * _k)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		draw_line(middle + d * r * 0.45, middle + d * r, Color(0, 0, 0, 0.9), 5 * _k)


func _shop(me: GameSoldier) -> void:
	var c := GameData.COLOURS
	var w := minf(520 * _k, size.x * 0.94)
	var row := 52 * _k
	var r := Rect2((size.x - w) * 0.5, size.y * 0.26, w, row * (GameData.SHOP.size() + 1.5))
	_plate(r, Color(0.05, 0.06, 0.08, 0.86))
	_write(r.position + Vector2(16 * _k, row * 0.66), "%d s" % ceili(game.left), 22, c.light, 0.0)
	_write(r.position + Vector2(w - 16 * _k, row * 0.66), "$ %d" % me.money, 26, c.good, 1.0)
	for i in GameData.SHOP.size():
		var what: String = GameData.SHOP[i]
		var price: int = GameData.ARMOUR_PRICE if what == "armour" else GameData.GUNS[what].price
		var has: bool = what in me.guns or what == "armour" and me.armour >= 100
		var line := Rect2(r.position + Vector2(10 * _k, row * (i + 0.95)), Vector2(w - 20 * _k, row * 0.88))
		_plate(line, Color(c.good, 0.20) if has else Color(1, 1, 1, 0.08))
		_spots[str(i)] = line
		var tone: Color = c.good if has else c.paper if me.money >= price else Color(c.paper, 0.35)
		_write(line.position + Vector2(16 * _k, row * 0.58), str(i + 1), 22, c.light, 0.0)
		_write(line.position + Vector2(52 * _k, row * 0.58), what.to_upper(), 24, tone, 0.0)
		if what != "armour":
			var g: Dictionary = GameData.GUNS[what]
			var x := line.position.x + w * 0.42
			for part: Array in [[clampf(g.harm * g.pellets / 115.0, 0.05, 1.0), c.hurt], [clampf(0.07 / g.gap, 0.05, 1.0), c.light]]:      # how hard, how fast
				draw_rect(Rect2(x, line.position.y + row * 0.38, 76 * _k, 9 * _k), Color(0, 0, 0, 0.5))
				draw_rect(Rect2(x, line.position.y + row * 0.38, 76 * _k * part[0], 9 * _k), part[1])
				x += 86 * _k
		_write(line.position + Vector2(line.size.x - 12 * _k, row * 0.58), "yours" if has else "$ %d" % price, 20, tone, 1.0)
	_write(r.position + Vector2(w * 0.5, r.size.y - 14 * _k), GameData.WORDS.shop_touch if TchPad.on() else GameData.WORDS.shop, 17, c.low, 0.5, w * 0.94)
	_spots["close"] = Rect2(0, 0, size.x, r.position.y)
