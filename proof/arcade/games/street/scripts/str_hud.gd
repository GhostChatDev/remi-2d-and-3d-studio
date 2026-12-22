class_name StrHud
extends Node2D
## Everything written over a fight: health with the late part, rounds, clock, meter, combos, the announcer and the
## portrait that slides in when a super begins.

const BAR: Vector2 = Vector2(164, 9)
const HEALTH: Array = [Color("#ffd84a"), Color("#ff5a3c"), Color("#fff6e8"), Color("#4a1830"), Color("#f6efdc")]

var game: StrMatch
var clock: bool = true
var _late: Array[float] = [1.0, 1.0]
var _wait: Array[int] = [0, 0]
var _combo: Array[Dictionary] = [{}, {}]        # hits, damage, t
var _words: Array[Dictionary] = [{}, {}]
var _call: Dictionary = {}                      # the announcer
var _cut: Dictionary = {}
var _first: bool = false
var _round: int = 1
var _shown: Array[float] = [1.0, 1.0]


func say(text: String, style: String, life: int, size: int) -> void:
	_call = {"text": text, "style": style, "life": life, "size": size, "t": 0}


func word(who: int, text: String, color: Color) -> void:
	_words[who] = {"text": text, "color": color, "t": 0}


func cut_in(who: int) -> void:
	var b := game.sim.fighters[who]
	_cut = {"who": who, "t": 0, "name": b.move().name if b.move() != null else ""}


func hit(e: Dictionary) -> void:
	var who: int = e.who
	_combo[who] = {"hits": e.combo, "damage": game.sim.fighters[who].combo_damage, "t": 0}
	_wait[1 - who] = 26
	if e.id == "counter":
		word(who, "COUNTER", Color("#ff9ad0"))
	elif e.get("punish", false):
		word(who, "PUNISH", Color("#ffcf4a"))
	elif not _first and game.practice == null:
		word(who, "FIRST HIT", Color("#c4f0ff"))
	_first = true


func step() -> void:
	if game.sim.round != _round:
		_round = game.sim.round
		_first = false
		_late = [1.0, 1.0]
		_combo = [{}, {}]
	for who in 2:
		var b := game.sim.fighters[who]
		var part := b.hp / float(b.data.hp)
		_shown[who] = part
		_wait[who] = _wait[who] - 1 if not b.is_stunned() or b.state == FightBody.State.BLOCK or b.hp <= 0 else maxi(_wait[who], 8)
		if _late[who] < part:
			_late[who] = part
		elif _wait[who] <= 0:
			_late[who] = move_toward(_late[who], part, 0.012)
	for d: Dictionary in _combo + _words + [_call, _cut]:
		if not d.is_empty():
			d.t += 1
	if not _call.is_empty() and _call.t > _call.life:
		_call = {}
	if not _cut.is_empty() and _cut.t > 50:
		_cut = {}


func _draw() -> void:
	var white := game.white()
	if white > 0.0:
		draw_rect(Rect2(0, 0, 480, 270), Color(1, 0.96, 0.88, white * 0.8))
	if not _cut.is_empty():
		_cut_in()
	for who in 2:
		_health(who)
		_meter(who)
		_counter(who)
	if clock:
		_clock()
	if not _call.is_empty():
		_announce()
	var fade := 0.0
	if game.sim.phase_id == FightSim.KO:
		fade = clampf((game.sim.phase_t - game.sim.rules.ko_steps + 14) / 12.0, 0.0, 1.0)
		if game.sim.wins[0] >= game.sim.rules.rounds_to_win or game.sim.wins[1] >= game.sim.rules.rounds_to_win:
			fade = 0.0
	elif game.sim.phase_id == FightSim.INTRO:
		fade = clampf(1.0 - game.sim.phase_t / 12.0, 0.0, 1.0)
	if fade > 0.0:                                 # a curtain of slats
		for i in 14:
			var high := ceilf(20.0 * clampf(fade * 1.6 - i * 0.045, 0.0, 1.0))
			draw_rect(Rect2(0, i * 20, 480, high), StrUi.INK)


func _health(who: int) -> void:
	var b := game.sim.fighters[who]
	var right := who == 1
	var x := 480 - 44 - BAR.x if right else 44.0
	var r := Rect2(Vector2(x, 13), BAR)
	draw_rect(r.grow(3), StrUi.INK)
	SprBig.bar(self, r, _shown[who], _late[who], not right, HEALTH)
	if _shown[who] <= game.sim.rules.low_health / 100.0 and b.hp > 0 and game.steps / 8 % 2 == 0:
		draw_rect(r.grow(1), Color("#ff5a3c"), false, 1.0)
	var box := Rect2(480 - 40 if right else 4, 5, 36, 33)
	draw_rect(box.grow(2), StrUi.INK)
	draw_rect(box.grow(1), StrUi.SIDE[who])
	draw_rect(box, Color("#3a2458"))
	var mood := "fierce" if b.is_stunned() or b.state == FightBody.State.ATTACK else "calm"
	var face := StrArt.face(game.ids[who], mood, game.costumes[who])
	var cut := Rect2(StrArt.eyes(game.ids[who], mood) - box.size / 2 + Vector2(0, 2), box.size)
	draw_texture_rect_region(face, Rect2(box.position, box.size * Vector2(-1.0 if right else 1.0, 1.0)), cut)
	StrUi.text(self, game.name_of(who).to_upper(), Vector2(r.end.x if right else r.position.x, 27), StrUi.PALE, 1.0 if right else 0.0)
	for i in game.sim.rules.rounds_to_win:
		var at := Vector2(r.position.x + 6 + i * 13 if right else r.end.x - 7 - i * 13, 31)
		draw_circle(at, 5, StrUi.INK)
		draw_circle(at, 4, Color("#5a4070"))
		draw_circle(at, 3, StrUi.FIRE if game.sim.wins[who] > i else Color("#2a1840"))
		if game.sim.wins[who] > i:
			draw_rect(Rect2(at + Vector2(-1, -2), Vector2(2, 2)), Color("#fff2b8"))


func _clock() -> void:
	draw_rect(Rect2(221, 5, 38, 25), StrUi.INK)
	draw_rect(Rect2(222, 6, 36, 23), StrUi.EDGE)
	draw_rect(Rect2(223, 7, 34, 21), StrUi.NIGHT)
	if game.sim.rules.round_steps == 0:
		SprFont.draw(self, "∞" if SprFont.has("∞") else "--", Vector2(240, 13), StrUi.GOLD, {"align": 0.5})
		return
	var left: int = ceili(game.sim.timer / 60.0)
	SprBig.text(self, "%02d" % left, Vector2(241, 5), 2, "fire" if left <= 10 and game.steps / 10 % 2 == 0 else "gold", 0.5)


func _meter(who: int) -> void:
	var b := game.sim.fighters[who]
	var right := who == 1
	var full := game.sim.rules.meter_max
	var x: int = 480 - 16 - 120 if right else 16
	var y := 255
	draw_rect(Rect2(x - 2, y - 2, 124, 11), StrUi.INK)
	draw_rect(Rect2(x - 1, y - 1, 122, 9), StrUi.EDGE)
	for half in 2:
		var part := clampf((b.meter - half * full / 2) / (full / 2.0), 0.0, 1.0)
		var from: int = x + half * 61 if not right else x + 61 - half * 61
		draw_rect(Rect2(from, y, 59, 7), Color("#1c1236"))
		var wide := roundf(59 * part)
		var ready := part >= 1.0
		var color := Color("#3a7af0").lerp(Color("#7ae0ff"), 0.5 + 0.5 * sin(game.steps * 0.2)) if ready else Color("#4a5ad0")
		var left: float = from if not right else from + 59 - wide
		draw_rect(Rect2(left, y, wide, 7), color)
		draw_rect(Rect2(left, y, wide, 2), color.lightened(0.45))
		draw_rect(Rect2(left, y + 6, wide, 1), color.darkened(0.35))
	@warning_ignore("integer_division")
	var stock: int = b.meter / (full / 2)
	SprFont.draw(self, "%d" % stock if stock > 0 else "-", Vector2(x - 8 if not right else x + 128, y), StrUi.GOLD if stock > 0 else StrUi.DIM, {"align": 0.5, "outline": StrUi.INK})
	if stock > 0:
		SprFont.draw(self, "SUPER", Vector2(x + 1 if not right else x + 119, y - 9), StrUi.GOLD if game.steps / 20 % 2 == 0 else StrUi.PALE, {"align": 1.0 if right else 0.0, "small": true, "outline": StrUi.INK})
	var lamp := Vector2(147 if not right else 333, 257)
	var lit := 1.0 if b.glow > 0 else 0.0
	StrUi.lamp(self, lamp, lit if lit > 0.0 else (0.45 if b.glow_used == 0 else 0.0))
	if b.glow > 0:
		draw_rect(Rect2(lamp.x - 10, 267, 21, 2), StrUi.INK)
		draw_rect(Rect2(lamp.x - 10, 267, 21.0 * b.glow / game.sim.rules.glow_steps, 2), StrUi.GOLD)
	for i in b.marks:
		draw_circle(lamp + Vector2((13 + i * 8) * (-1 if right else 1), 0), 3, StrUi.INK)
		draw_circle(lamp + Vector2((13 + i * 8) * (-1 if right else 1), 0), 2, StrUi.GOLD)


func _counter(who: int) -> void:
	var c := _combo[who]
	var right := who == 1
	var x := 468.0 if right else 12.0
	var align := 1.0 if right else 0.0
	if not c.is_empty() and c.hits >= 2 and c.t < 74:
		var slide: float = maxf(0.0, 5.0 - c.t) * 7.0 * (1 if right else -1)
		var style: String = "gold" if c.hits < 5 else "fire" if c.hits < 8 else "rose"
		var s := SprBig.text(self, str(c.hits), Vector2(x + slide, 62), 4 if c.t < 4 else 3, style, align)
		var around := {"align": align, "outline": StrUi.INK}
		SprFont.draw(self, "HITS", Vector2(x + slide - (s.x + 4) if right else x + slide + s.x + 4, 78), StrUi.PALE, around)
		SprFont.draw(self, "%d DAMAGE" % c.damage, Vector2(x + slide, 95), StrUi.GOLD, around)
	var w := _words[who]
	if not w.is_empty() and w.t < 62:
		var slide: float = maxf(0.0, 6.0 - w.t) * 9.0 * (1 if right else -1)
		var color: Color = w.color if w.t > 8 or w.t % 4 < 2 else Color.WHITE
		SprFont.draw(self, w.text, Vector2(x + slide, 48), color, {"align": align, "outline": StrUi.INK})


## Big words: they come in from both sides, stand, and leave through the middle line.
func _announce() -> void:
	var t: int = _call.t
	var left: int = _call.life - t
	var picture := SprBig.picture(_call.text, _call.size, _call.style)
	var size := picture.get_size()
	var at := Vector2(240 - size.x / 2, 104 - size.y / 2).floor()
	if t < 7:
		var off := pow((7 - t) / 7.0, 2.0) * 260.0
		for half in 2:
			var cut := Rect2(0, half * size.y / 2, size.x, size.y / 2)
			draw_texture_rect_region(picture, Rect2(at + Vector2(roundf(off * (1 if half else -1)), half * size.y / 2), cut.size), cut)
	elif left < 6:
		var high := ceilf(size.y * left / 6.0)
		draw_texture_rect_region(picture, Rect2(at.x, at.y + floorf((size.y - high) / 2), size.x, high), Rect2(0, floorf((size.y - high) / 2), size.x, high))
	else:
		if t < 12:
			draw_rect(Rect2(0, at.y + size.y / 2 - (12 - t), 480, (12 - t) * 2), Color(1, 1, 1, 0.35))
		draw_texture(picture, at + (Vector2(0, roundf(sin(t * 1.9) * 2)) if _call.size == 4 and t < 18 and not game.calm else Vector2.ZERO))


## The portrait of a super: a slanted band with racing lines, the face, the name of the move.
func _cut_in() -> void:
	var t: int = _cut.t
	var who: int = _cut.who
	var from_left := game.sim.fighters[who].looks_right
	var come := 1.0 - pow(1.0 - clampf(t / 9.0, 0.0, 1.0), 3.0)
	var go := pow(clampf((t - 38) / 12.0, 0.0, 1.0), 2.0)
	var high := 74.0 * come * (1.0 - go)
	if high < 2.0:
		return
	var middle := 116.0
	var color: Color = StrMatch.SUPER_LOOK[game.ids[who]] if game.costumes[who] != 2 else Color("#9a5af0")
	var lean := 18.0
	var band := func(grow: float) -> PackedVector2Array:
		return [Vector2(-10, middle - high / 2 - grow + lean), Vector2(490, middle - high / 2 - grow - lean), Vector2(490, middle + high / 2 + grow - lean), Vector2(-10, middle + high / 2 + grow + lean)]
	draw_colored_polygon(band.call(4.0), StrUi.INK)
	draw_colored_polygon(band.call(2.0), color)
	draw_colored_polygon(band.call(0.0), color.darkened(0.62).lerp(Color("#240a3c"), 0.4))
	var way := 1.0 if from_left else -1.0
	for i in 16:
		var y := middle - high * 0.44 + (i * 37 % 16) / 16.0 * high * 0.88
		var long := 40.0 + i * 13 % 70
		var x := fposmod((i * 97.0 + game.steps * (9.0 + i % 5 * 2.0)) * way, 620.0) - 70.0
		var tilt := lerpf(lean, -lean, x / 480.0)
		draw_rect(Rect2(floorf(x), floorf(y + tilt), long, 1 + i % 2), Color(color.lightened(0.4), 0.5))
	var face := StrArt.face(game.ids[who], "fierce", game.costumes[who])
	var x := (132.0 if from_left else 348.0) - way * ((1.0 - come) * 190.0 - go * 60.0 + maxf(0.0, 9.0 - t)) + way * minf(t, 38.0) * 0.25
	var cut_high := minf(high + 14.0, 118.0)
	var eyes := StrArt.eyes(game.ids[who], "fierce")
	var top := clampf(eyes.y - cut_high * 0.5, 0.0, 150.0 - cut_high)
	draw_texture_rect_region(face, Rect2(floorf(x - 85 + way * (85 - eyes.x)), floorf(middle - cut_high * 0.55 - 2), 170 * (1 if from_left else -1), floorf(cut_high)), Rect2(0, floorf(top), 170, floorf(cut_high)))
	if t > 6 and go < 0.3:
		var picture := SprBig.picture((_cut.name as String).to_upper(), 2, "gold")
		var wide := minf(picture.get_width(), 300)
		draw_texture(picture, Vector2(floorf(470 - wide - (18 - mini(t, 18))) if from_left else floorf(10.0 + 18 - mini(t, 18)), middle + 6))
