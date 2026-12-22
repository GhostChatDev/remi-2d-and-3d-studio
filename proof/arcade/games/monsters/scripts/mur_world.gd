class_name MurWorld
extends RefCounted
## Walking around: whole steps of 16 px with a buffered next step, running, ledges, tall grass, doors,
## people who turn their heads and people who come over to test you. All decisions happen on whole tiles.

const TILE: int = 16
const WALK: float = 1.0          # px per step of the game
const RUN: float = 2.0
const TURN_STEPS: int = 5        # a short tap only turns
const BUFFER_STEPS: int = 9      # a direction pressed this early before a tile ends still counts
const HOP_HEIGHT: float = 9.0
const SAFE_TILES: int = 4        # no wild creature this soon after the last one
const BUBBLE_STEPS: int = 36
const VIEW := Vector2(240, 160)

var game: MurGame
var map: MonMap
var at := Vector2i.ZERO
var face: String = "down"
var off := Vector2.ZERO          # px already walked from `at`
var going: Dictionary = {}       # the step being walked: {"to", "hop"}
var people: Array[Dictionary] = []
var safe: int = 0
var steps: int = 0
var steps_in_a_row: int = 0      # walked without letting go; then a turn takes no time
var banner: int = 0
var spotted: Dictionary = {}     # the person who saw you
var _bubble: int = 0
var _order: Array[int] = []      # directions held, the newest last
var _wish: int = 0               # buffered direction
var _wish_age: int = 99
var _turn: int = 0
var _run: bool = false
var _frame: int = 0
var _moves: Array = []           # scripted steps: [[person or null, "u"], ...]


func _init(owner: MurGame) -> void:
	game = owner


func enter(id: String, place: Vector2i, look: String) -> void:
	if map == null or map.id != id:
		banner = 110
	map = game.book.maps[id]
	at = place
	face = look
	off = Vector2.ZERO
	going = {}
	spotted = {}
	_moves = []
	people = []
	for p: Dictionary in map.d.get("people", []):
		people.append({"id": p.id, "at": MonMap.place(p.at), "home": p.face, "face": p.face, "off": Vector2.ZERO, "walk": 0.0, "d": p, "hidden": false})


func is_here(p: Dictionary) -> bool:
	return not p.hidden and not (p.d.has("unless") and game.flags.has(p.d.unless)) and not (p.d.has("if") and not game.flags.has(p.d["if"]))


func person_at(place: Vector2i) -> Dictionary:
	for p in people:
		if p.at == place and is_here(p):
			return p
	return {}


func person(id: String) -> Dictionary:
	for p in people:
		if p.id == id:
			return p
	return {}


func blocked() -> Dictionary:
	var out := {}
	for p in people:
		if is_here(p):
			out[p.at] = true
	return out


func find_flag(f: Dictionary) -> String:
	return "found_%s_%d_%d" % [map.id, int(f.at[0]), int(f.at[1])]


func find_at(place: Vector2i) -> Dictionary:
	for f: Dictionary in map.d.get("finds", []):
		if MonMap.place(f.at) == place and not game.flags.has(find_flag(f)):
			return f
	return {}


func busy() -> bool:
	return not going.is_empty() or not _moves.is_empty() or not spotted.is_empty()


## Scripted steps for a person or the player: "uulr".
func walk(who: String, letters: String) -> void:
	for l in letters:
		_moves.append([who, l])


func step(pressed: int, held: int) -> void:
	_frame += 1
	banner = maxi(0, banner - 1)
	_remember(pressed, held)
	var was_going := not going.is_empty()
	if was_going:
		_go_on()
		if not going.is_empty() or game.busy():
			return
	if not _moves.is_empty():
		_scripted()
		return
	if not spotted.is_empty():
		_come_over()
		return
	if game.story.running():
		return
	_idle_people()
	if pressed & MurPad.A and _talk():
		return
	if pressed & MurPad.START:
		game.menu.open_start()
		return
	_run = held & MurPad.B != 0
	var wish := _order[-1] if not _order.is_empty() else (_wish if _wish_age <= BUFFER_STEPS else 0)
	if wish == 0:
		_turn = 0
		return
	var dir: String = MurPad.DIRS[wish]
	if dir != face:
		face = dir
		_turn = 0 if steps_in_a_row > 0 else TURN_STEPS
	if _turn > 0:
		_turn -= 1
		return
	_wish_age = 99
	_start(dir)
	if not was_going and not going.is_empty():
		_go_on()     # from a stand the first pixel comes at once; from tile to tile the pace stays even


func _remember(pressed: int, held: int) -> void:
	_wish_age += 1
	for bit: int in MurPad.DIRS:
		if pressed & bit:
			_wish = bit
			_wish_age = 0
			_order.append(bit)
	_order = _order.filter(func(b: int) -> bool: return held & b != 0)
	if held & 15 == 0 and going.is_empty():
		steps_in_a_row = 0


func _start(dir: String) -> void:
	var s := map.step(at, dir)
	if s.is_empty() or not person_at(s.to).is_empty():
		steps_in_a_row = 0
		return
	if not find_at(s.to).is_empty():
		return    # one picks it up with A
	going = s
	off = Vector2.ZERO
	if s.hop:
		MurUi.sound("step")


func _go_on() -> void:
	var way := Vector2(going.to - at) * TILE
	off += Vector2(MonMap.DIRS[face]) * (RUN if _run or going.hop else WALK)
	if off.length() < way.length():
		return
	at = going.to
	going = {}
	off = Vector2.ZERO
	steps += 1
	steps_in_a_row += 1
	if _moves.is_empty():
		_arrive()


func _arrive() -> void:
	var w := map.warp_at(at)
	if not w.is_empty():
		MurUi.sound("door")
		game.warp(w.to, MonMap.place(w.go), w.face)
		return
	for t: Dictionary in map.d.get("triggers", []):
		if MonMap.place(t.at) == at and not game.flags.has(t.get("unless", "")):
			game.run_script(t.script)
			return
	for p in people:
		if p.d.has("sight") and is_here(p) and not game.flags.has("beat_" + str(p.d.trainer)) and map.sees(p.at, p.face, int(p.d.sight), at):
			spotted = p
			_bubble = BUBBLE_STEPS
			MurUi.sound("catch")
			return
	game.count_step()
	if map.what(at).get("grass", false):
		safe -= 1
		if safe <= 0 and game.team.able() and game.veil == 0 and game.rng.randi_range(1, 100) <= int(map.d.get("wild", {}).get("rate", 0)):
			safe = SAFE_TILES
			game.wild_battle(map.wild(game.rng))


func _come_over() -> void:
	if _bubble > 0:
		_bubble -= 1
		return
	var next: Vector2i = spotted.at + MonMap.DIRS[spotted.face]
	if next != at:
		if _walk_person(spotted, spotted.face):
			spotted.at = next
		return
	face = opposite(spotted.face)
	var p := spotted
	spotted = {}
	game.trainer_talk(p)


static func opposite(dir: String) -> String:
	return {"up": "down", "down": "up", "left": "right", "right": "left"}[dir]


## One step of the game of a person's walk; true when the tile is done.
func _walk_person(p: Dictionary, dir: String) -> bool:
	p.face = dir
	p.off += Vector2(MonMap.DIRS[dir]) * WALK
	if p.off.length() < TILE:
		return false
	p.off = Vector2.ZERO
	return true


func _scripted() -> void:
	var who: String = _moves[0][0]
	var dir: String = MonMap.LETTERS[_moves[0][1]]
	if who == "player":
		_moves.pop_front()
		face = dir
		_run = false
		var s := map.step(at, dir)
		if not s.is_empty():
			going = s
		return
	var p := person(who)
	if _walk_person(p, dir):
		p.at += MonMap.DIRS[dir]
		_moves.pop_front()


func _idle_people() -> void:
	if _frame % 90 != 0:
		return
	for p in people:
		if p.d.get("turns", false) and p.face != "":
			p.face = MonMap.DIRS.keys()[game.look_rng.randi_range(0, 3)]


## A in front of somebody or something. A counter hands the word over to who stands behind it.
func _talk() -> bool:
	var there: Vector2i = at + MonMap.DIRS[face]
	var f := find_at(there)
	if not f.is_empty():
		game.flags[find_flag(f)] = true
		game.team.give(f.item, int(f.n))
		MurUi.sound("catch")
		game.box.say(game.book.ui("found", [game.book.name_of("item", f.item), int(f.n)]))
		return true
	for s: Dictionary in map.d.get("signs", []):
		if MonMap.place(s.at) == there:
			MurUi.sound("menu")
			game.run_script(s.script)
			return true
	if map.what(there).get("counter", false):
		there += MonMap.DIRS[face]
	var p := person_at(there)
	if p.is_empty():
		return false
	MurUi.sound("menu")
	p.face = opposite(face)
	if p.d.has("trainer"):
		game.trainer_talk(p)
	else:
		game.run_script(p.d.script)
	return true


# ---------------------------------------------------------------- the picture

func camera() -> Vector2:
	var middle := Vector2(at) * TILE + off + Vector2(8, 8)
	var all := Vector2(map.size) * TILE
	var out := Vector2.ZERO
	for axis in 2:
		out[axis] = (all[axis] - VIEW[axis]) * 0.5 if all[axis] <= VIEW[axis] else clampf(middle[axis] - VIEW[axis] * 0.5, 0.0, all[axis] - VIEW[axis])
	return out.floor()


func paint(c: CanvasItem) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, VIEW), MurUi.DARK)
	var cam := camera()
	var beat := (_frame / 24) % 2
	var from := Vector2i((cam / TILE).floor())
	var ground: String = {"field": ".", "cave": "c", "inside": "_", "tower": "a"}[MurTiles.set_of(map)]
	var rows: Dictionary = {}      # y -> what stands there, drawn from the top down
	for y in range(from.y, from.y + 12):
		for x in range(from.x, from.x + 16):
			var p := Vector2i(x, y)
			if not map.inside(p):
				continue
			var place := Vector2(p) * TILE - cam
			var letter := map.letter(p)
			if MurTiles.TALL.has(letter):
				c.draw_texture(MurTiles.plain(map, ground, p), place)
				rows.get_or_add(y, []).append([place, MurTiles.texture(map, p, beat)])
			else:
				c.draw_texture(MurTiles.texture(map, p, beat), place)
			if not find_at(p).is_empty():
				_bundle(c, place)
	for p in people:
		if is_here(p):
			rows.get_or_add(p.at.y, []).append([Vector2(p.at) * TILE + p.off - cam, MurPeople.texture(p.d.look, p.face, _foot(p.off.length())), p.at])
	var hop := 0.0
	if not going.is_empty() and going.hop:
		hop = sin(off.length() / (TILE * 2.0) * PI) * HOP_HEIGHT
	var me := Vector2(at) * TILE + off - cam
	rows.get_or_add(at.y + (1 if face == "down" and off.length() > 8 else 0), []).append([me, MurPeople.texture("hero", face, _foot(off.length() * (0.5 if going.get("hop", false) else 1.0))), at, hop])
	var ys := rows.keys()
	ys.sort()
	for y: int in ys:
		for thing: Array in rows[y]:
			var t: Texture2D = thing[1]
			if thing.size() < 3:
				c.draw_texture(t, thing[0] + Vector2(0, TILE - t.get_height()))
				continue
			var lift: float = thing[3] if thing.size() > 3 else 0.0
			c.draw_rect(Rect2(thing[0] + Vector2(3, 13), Vector2(10, 3)), Color(MurUi.DARK, 0.35))
			c.draw_texture(t, (thing[0] + Vector2(0, -6 - lift)).round())
			if map.what(thing[2]).get("grass", false) and thing[0].distance_to(Vector2(thing[2]) * TILE - cam) < 6.0:
				c.draw_texture_rect_region(MurTiles.texture(map, thing[2], beat), Rect2((Vector2(thing[2]) * TILE - cam) + Vector2(0, 9), Vector2(16, 7)), Rect2(0, 9, 16, 7))
	if not spotted.is_empty() and _bubble > 0:
		var b: Vector2 = Vector2(spotted.at) * TILE - cam + Vector2(2, -20 - minf(BUBBLE_STEPS - _bubble, 4))
		c.draw_rect(Rect2(b, Vector2(12, 13)), MurUi.DARK)
		c.draw_rect(Rect2(b + Vector2(1, 1), Vector2(10, 11)), MurUi.PAPER)
		c.draw_rect(Rect2(b + Vector2(5, 3), Vector2(2, 4)), Color("#d8402c"))
		c.draw_rect(Rect2(b + Vector2(5, 9), Vector2(2, 2)), Color("#d8402c"))
	if banner > 0:
		var name := game.book.name_of("place", map.id)
		var y := float(mini(0, banner - 20)) + float(mini(0, 90 - banner))
		MurUi.panel(c, Rect2(4, 3 + maxf(y, -22.0), MurFont.width(name) + 18, 19))
		MurUi.text(c, 13, 8 + maxf(y, -22.0), name)


static func _foot(walked: float) -> int:
	return 0 if walked < 3.0 or walked > 13.0 else (1 if fmod(walked, 16.0) < 8.0 else 2)


## A little bundle on the ground: something to find.
static func _bundle(c: CanvasItem, at_px: Vector2) -> void:
	c.draw_rect(Rect2(at_px + Vector2(3, 7), Vector2(10, 8)), MurUi.DARK)
	c.draw_rect(Rect2(at_px + Vector2(4, 8), Vector2(8, 6)), Color("#c07a48"))
	c.draw_rect(Rect2(at_px + Vector2(5, 8), Vector2(3, 3)), Color("#e0a470"))
	c.draw_rect(Rect2(at_px + Vector2(6, 4), Vector2(4, 4)), MurUi.DARK)
	c.draw_rect(Rect2(at_px + Vector2(7, 5), Vector2(2, 3)), Color("#e8c45c"))
