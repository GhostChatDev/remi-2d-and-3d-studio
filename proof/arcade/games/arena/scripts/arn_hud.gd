class_name ArnHud
extends Control
## Everything flat over a fight: health with its late part, lamps for rounds won, clock, meter, lantern, combos, shouts.
## It listens to ArnFight and draws; it decides nothing.

const BAR: float = 452.0
const WORD_TIME: int = 70

var fight: ArnFight
var names: Array[String] = ["", ""]
var faces: Array[Texture2D] = [null, null]
var tones: Array[Color] = [Color.WHITE, Color.WHITE]
var practice: bool = false
var calm: bool = false
var online: String = ""             ## both names and the ping, for a match over a line
var alarm: String = ""

var clock: int = 0
var _late: int = 0
var _shout: String = ""
var _small: String = ""
var _shout_t: int = 999
var _shout_for: int = 60
var _shout_color := ArnStyle.PAPER
var _combo: Array[Dictionary] = [{}, {}]      ## {"hits", "damage", "t", "live"}
var _words: Array[Dictionary] = [{}, {}]      ## {"text", "t", "color"}
var _jolt: Array[float] = [0.0, 0.0]


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR


func watch(f: ArnFight) -> void:
	fight = f
	_combo = [{}, {}]                                  # nothing of the fight before
	_words = [{}, {}]
	_shout_t = 999
	_late = 0
	f.said.connect(_hear)


func shout(words: String, small: String = "", steps: int = 60, color := ArnStyle.PAPER) -> void:
	_shout = words
	_small = small
	_shout_t = 0
	_shout_for = steps
	_shout_color = color


func word(who: int, words: String, color: Color) -> void:
	_words[who] = {"text": words, "t": 0, "color": color}


func shouted() -> String:
	return _shout if _shout_t < _shout_for else ""


func _hear(e: Dictionary) -> void:
	var who: int = e.who
	match e.id:
		"hit", "counter":
			_jolt[1 - who] = minf(1.0, _jolt[1 - who] + 0.3 * e.level)
			_combo[who] = {"hits": e.combo, "damage": fight.sim.fighters[1 - who].taken_damage, "t": 0, "live": true}
			if e.id == "counter":
				word(who, "COUNTER", Color("#ff5a7a"))
			elif e.punish and e.combo == 1:
				word(who, "PUNISH", ArnStyle.COOL)
		"combo":
			if not _combo[who].is_empty():
				_combo[who].live = false
		"tech":
			word(who, "THROW BROKEN", ArnStyle.GOOD)
		"armor":
			word(who, "WALKED THROUGH", ArnStyle.LAMP)
		"quick":
			word(who, "QUICK RISE", ArnStyle.COOL)
		"wall":
			word(1 - who, "WALL!", ArnStyle.LAMP)
		"glow":
			word(who, "LANTERN LIT", ArnStyle.LAMP)
		"round":
			shout("BURN BRIGHT!", "", 46, ArnStyle.LAMP)
		"time":
			shout("TIME", "", 80)
		"ko":
			_late = 34
		"new_round":
			_combo = [{}, {}]
			_words = [{}, {}]


func step() -> void:
	clock += 1
	_late -= 1
	if _late == 0:                                    # the blow first, then the words
		shout("LIGHTS OUT", "", 96, ArnStyle.HOT)
	_shout_t += 1
	for i in 2:
		_jolt[i] = maxf(0.0, _jolt[i] - 0.06)
		if not _combo[i].is_empty():
			_combo[i].t += 1
			if _combo[i].t > (180 if _combo[i].live else 75):
				_combo[i] = {}
		if not _words[i].is_empty():
			_words[i].t += 1
			if _words[i].t > WORD_TIME:
				_words[i] = {}
	var sim: FightSim = fight.sim
	if not practice and sim.phase_id == FightSim.INTRO and sim.phase_t == sim.rules.intro_steps - 58:
		var last_one: bool = sim.wins[0] == sim.rules.rounds_to_win - 1 and sim.wins[1] == sim.rules.rounds_to_win - 1
		shout("LAST ROUND" if last_one else "ROUND %d" % sim.round, "", 56)
	if not practice and sim.phase_id == FightSim.KO and sim.phase_t == 104 and not fight.demo:
		if sim.round_winner < 0:
			shout("BOTH LAMPS OUT", "", 90)
		elif fight.perfect:
			shout("UNTOUCHED", names[sim.round_winner], 90, ArnStyle.LAMP)
		elif fight.is_decided():
			shout("%s WINS" % names[sim.round_winner], "", 150, tones[sim.round_winner].lightened(0.3))
	queue_redraw()


func _draw() -> void:
	if fight == null or not is_instance_valid(fight):
		return
	var sim: FightSim = fight.sim
	var wide: float = size.x
	var hidden: bool = sim.phase_id == FightSim.INTRO and sim.round == 1 and sim.phase_t < 118 and not practice or fight.camera.shot == ArnCamera.Shot.WIN and fight.is_decided()
	if not hidden:
		var drop: float = 0.0
		if sim.phase_id == FightSim.INTRO and sim.round == 1 and not practice:
			drop = (1.0 - ArnStyle.arrive((sim.phase_t - 118) / 24.0)) * -110.0
		draw_set_transform(Vector2(0, drop))
		for i in 2:
			_health(i, sim, wide)
		_time(sim, wide)
		draw_set_transform(Vector2(0, -drop))
		for i in 2:
			_meter(i, sim, wide)
		draw_set_transform(Vector2.ZERO)
		for i in 2:
			_say_combo(i, wide)
	elif sim.phase_id == FightSim.INTRO:
		_name_card(sim, wide)
	if online != "":
		ArnStyle.text(self, Vector2(wide * 0.5, size.y - 16), online, 17, ArnStyle.PAPER, 0, false, 6)
	if alarm != "":
		ArnStyle.text(self, Vector2(wide * 0.5, 150), alarm, 24, ArnStyle.HOT.lightened(0.3), 0, true, 8)
	_say_loud(wide)


func _name_card(sim: FightSim, wide: float) -> void:
	var i: int = 0 if sim.phase_t < 60 else 1
	var t: float = float(sim.phase_t % 60)
	var k: float = ArnStyle.arrive(t / 12.0) - ArnStyle.arrive((t - 52.0) / 8.0)
	var c: FightData = sim.fighters[i].data
	var x: float = 70.0 if i == 0 else wide - 70.0
	var side: int = -1 if i == 0 else 1
	var y: float = size.y - 150.0
	var slip: float = (1.0 - k) * -120.0 * (1 if i == 0 else -1)
	ArnStyle.plate(self, Rect2(0 if i == 0 else wide - 620, y - 60, 620, 104), 0.0, Color(ArnStyle.INK, 0.0 if i == 1 else 0.75 * k), Color(ArnStyle.INK, 0.72 * k))
	draw_rect(Rect2(x + slip - (0 if i == 0 else 360), y + 14, 360, 4), Color(tones[i], k))
	ArnStyle.text(self, Vector2(x + slip, y), names[i], 58, Color(ArnStyle.PAPER, k), side, true, 10)
	ArnStyle.text(self, Vector2(x + slip * 0.6, y + 40), c.style, 22, Color(tones[i].lightened(0.35), k), side, false, 5)


func _health(i: int, sim: FightSim, wide: float) -> void:
	var b: FightBody = sim.fighters[i]
	var left: bool = i == 0
	var s: float = 1.0 if left else -1.0
	var x: float = 98.0 if left else wide - 98.0
	var y: float = 34.0
	if _jolt[i] > 0.0 and not calm:
		y += sin(clock * 2.3) * 4.0 * _jolt[i]
	var part: float = float(b.hp) / b.data.hp
	var late: float = fight.ghost[i] / b.data.hp
	# x of a share of the bar; the full end is at the picture's edge, the bar empties toward the edge
	var share := func(u: float) -> float: return x + s * BAR * (1.0 - u)
	var strip := func(from: float, to: float, top: float, low: float, c1: Color, c2: Color) -> void:
		var lean: float = 10.0 * s
		var x0: float = share.call(from)
		var x1: float = share.call(to)
		if absf(x1 - x0) < 0.5:
			return
		draw_polygon([Vector2(x0 - lean * (top - y) / 24.0, top), Vector2(x1 - lean * (top - y) / 24.0, top), Vector2(x1 - lean * (low - y) / 24.0, low), Vector2(x0 - lean * (low - y) / 24.0, low)], [c1, c1, c2, c2])
	strip.call(1.012, -0.012, y - 5, y + 29, ArnStyle.INK, ArnStyle.INK)
	strip.call(1.006, -0.006, y - 2.5, y + 26.5, tones[i].darkened(0.1), tones[i].darkened(0.55))
	strip.call(1.0, 0.0, y, y + 24, Color("#2a2030"), Color("#191420"))
	# the full end is at the centre side: health runs from there to the edge
	strip.call(late, 0.0, y, y + 24, Color("#ffe9c8"), Color("#ff7a5a"))
	var full := Color("#ffd978")
	var deep := Color("#e07a1e")
	if part <= 0.25:
		var beat: float = 0.5 + 0.5 * sin(clock * 0.22)
		full = Color("#ff8a6a").lerp(Color("#ff4a3a"), beat)
		deep = Color("#a01a1a").lerp(Color("#d0301e"), beat)
	strip.call(part, 0.0, y, y + 24, full, deep)
	strip.call(part, 0.0, y + 3, y + 8, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.12))
	strip.call(0.256, 0.250, y, y + 24, Color(ArnStyle.INK, 0.6), Color(ArnStyle.INK, 0.6))
	# the face in its frame
	var f := Rect2(14 if left else wide - 84, 14, 70, 70)
	draw_rect(f.grow(4), ArnStyle.INK)
	draw_rect(f.grow(2), tones[i])
	draw_rect(f, tones[i].darkened(0.72))
	if faces[i] != null:
		draw_texture_rect(faces[i], f if left else Rect2(f.position, Vector2(-f.size.x, f.size.y)), false, Color.WHITE.lerp(Color(1, 0.5, 0.5), _jolt[i]))
	ArnStyle.text(self, Vector2(x + s * 2, y + 52), names[i], 23, ArnStyle.PAPER, -1 if left else 1, true, 7)
	if not practice:
		for n in sim.rules.rounds_to_win:
			var won: bool = n < sim.wins[i]
			ArnStyle.lantern(self, Vector2(x + s * (BAR - 14 - n * 27), y + 45), 10.5, ArnStyle.LAMP if won else Color("#3a3542"), 1.0 if won else 0.0)


func _time(sim: FightSim, wide: float) -> void:
	var mid := Vector2(wide * 0.5, 48)
	var left: int = ceili(sim.timer / 60.0)
	var hurry: bool = left <= 10 and sim.phase_id == FightSim.FIGHT and sim.rules.round_steps > 0
	var glow: float = 0.55 + (0.45 * absf(sin(clock * 0.105)) if hurry else 0.0)
	ArnStyle.lantern(self, mid, 43.0, Color("#3a2432") if not hurry else Color("#5c1f22"), 0.0)
	draw_circle(mid, 60.0, Color(ArnStyle.LAMP if not hurry else ArnStyle.HOT, 0.10 * glow))
	var words: String = str(left) if sim.rules.round_steps > 0 else "--"
	ArnStyle.text(self, mid + Vector2(-2, 14), words, 40, ArnStyle.PAPER if not hurry else Color("#ff9a7a"), 0, true, 8)


func _meter(i: int, sim: FightSim, wide: float) -> void:
	var b: FightBody = sim.fighters[i]
	var left: bool = i == 0
	var s: float = 1.0 if left else -1.0
	var y: float = size.y - 40.0
	var x: float = 74.0 if left else wide - 74.0
	var part: float = clampf(float(b.meter) / sim.rules.meter_max, 0.0, 1.0)
	var ready: bool = part >= 1.0
	var at: Vector2 = Vector2(40.0 if left else wide - 40.0, y + 2)
	if b.glow > 0:
		var rest: float = float(b.glow) / sim.rules.glow_steps
		ArnStyle.lantern(self, at, 24.0, ArnStyle.LAMP, 0.8 + 0.2 * sin(clock * 0.4))
		draw_arc(at, 33.0, -PI / 2.0, -PI / 2.0 + TAU * rest, 36, ArnStyle.LAMP, 5.0, true)
		for n in 3:
			draw_circle(at + Vector2(s * (46 + n * 17), -20), 6.5, ArnStyle.INK)
			draw_circle(at + Vector2(s * (46 + n * 17), -20), 4.8, ArnStyle.HOT if n < b.marks else Color("#3a3542"))
	elif b.glow_used == 0:
		ArnStyle.lantern(self, at, 22.0, Color("#c8813a"), 0.25 + 0.15 * sin(clock * 0.07))
	else:
		ArnStyle.lantern(self, at, 22.0, Color("#2c2833"), 0.0)
	var w: float = 232.0
	var box := Rect2(x if left else x - w, y, w, 13)
	ArnStyle.plate(self, box.grow(3), 6.0 * s, ArnStyle.INK, ArnStyle.INK)
	ArnStyle.plate(self, box, 6.0 * s, Color("#241f30"), Color("#181420"))
	var fill := Rect2(x if left else x - w * part, y, w * part, 13)
	var tone: Color = Color("#c78bff") if not ready else Color("#c78bff").lerp(Color.WHITE, 0.35 + 0.35 * sin(clock * 0.2))
	if part > 0.01:
		ArnStyle.plate(self, fill, 6.0 * s, tone.lightened(0.3), tone.darkened(0.25))
	if ready:
		ArnStyle.text(self, Vector2(x + s * 6, y - 7), "SUPER READY", 15, tone, -1 if left else 1, true, 5)


func _say_combo(i: int, wide: float) -> void:
	var left: bool = i == 0
	var x: float = 46.0 if left else wide - 46.0
	var side: int = -1 if left else 1
	var y: float = 236.0
	if not _words[i].is_empty():
		var w: Dictionary = _words[i]
		var k: float = ArnStyle.arrive(w.t / 7.0)
		var fade: float = clampf((WORD_TIME - w.t) / 14.0, 0.0, 1.0)
		ArnStyle.text(self, Vector2(x + (1.0 - k) * (-120 if left else 120), y - 58), w.text, 27 + int((1.0 - k) * 14), Color(w.color, fade), side, true, 9)
	var c: Dictionary = _combo[i]
	if c.is_empty() or c.hits < 2 and not practice:
		return
	var fade: float = 1.0 if c.live else clampf((75 - c.t) / 18.0, 0.0, 1.0)
	var pop: float = 1.0 + 0.45 * maxf(0.0, 1.0 - c.t / 8.0)
	var number: String = str(c.hits)
	var tone: Color = ArnStyle.PAPER.lerp(ArnStyle.LAMP, clampf((c.hits - 2) / 6.0, 0.0, 1.0))
	var w: float = ArnStyle.width(number, 64, true)
	var words: String = "HITS" if c.hits != 1 else "HIT"
	if left:
		ArnStyle.text(self, Vector2(x, y + 22 * (pop - 1.0) * 2.0), number, int(64 * pop), Color(tone, fade), -1, true, 14)
		ArnStyle.text(self, Vector2(x + w * pop + 12, y), words, 28, Color(tone, fade), -1, true, 9)
	else:
		var u: float = ArnStyle.text(self, Vector2(x, y), words, 28, Color(tone, fade), 1, true, 9)
		ArnStyle.text(self, Vector2(x - u - 12, y + 22 * (pop - 1.0) * 2.0), number, int(64 * pop), Color(tone, fade), 1, true, 14)
	ArnStyle.text(self, Vector2(x, y + 30), "%d DAMAGE" % c.damage, 20, Color(ArnStyle.HOT.lightened(0.35), fade), side, true, 7)


func _say_loud(wide: float) -> void:
	if _shout_t >= _shout_for:
		return
	var k: float = ArnStyle.arrive(_shout_t / 9.0)
	var fade: float = clampf((_shout_for - _shout_t) / 12.0, 0.0, 1.0)
	var big: int = int(lerpf(150.0, 86.0, k))
	while ArnStyle.width(_shout, big, true) > wide - 60.0 and big > 30:
		big -= 6
	var y: float = size.y * 0.44
	var band: float = 74.0 * k * fade
	draw_polygon([Vector2(0, y - 28 - band * 0.5), Vector2(wide, y - 42 - band * 0.5), Vector2(wide, y - 42 + band * 0.75), Vector2(0, y - 28 + band * 0.75)],
		[Color(ArnStyle.INK, 0.0), Color(ArnStyle.INK, 0.0), Color(ArnStyle.INK, 0.62 * fade), Color(ArnStyle.INK, 0.62 * fade)])
	ArnStyle.text(self, Vector2(wide * 0.5, y), _shout, big, Color(_shout_color, k * fade), 0, true, 18)
	if _small != "":
		ArnStyle.text(self, Vector2(wide * 0.5, y + 42), _small, 28, Color(ArnStyle.PAPER, k * fade), 0, true, 9)
