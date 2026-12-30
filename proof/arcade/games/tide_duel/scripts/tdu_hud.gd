class_name TduHud
extends CanvasLayer
## Life, posture, skill meter, rounds and the great words of a duel, painted with the brush of the game on a picture of 1920 x 1080.

const INK := Color("1b1c2b")
const PAPER := Color("f6e8c8")
const POSTURE := Color("ffc861")
const RED := Color("e8503a")
const WRITES: int = 54                 ## steps in which he writes FIGHT!
const FONT: FontFile = preload("res://games/tide_duel/art/Nunito-Black.ttf")

var stage: TduStage
const CALLS: Dictionary = {"DEFLECT": Color("ffe08a"), "SENT BACK": Color("ffe08a"), "DODGE": Color("9fe8ff"), "OPEN!": Color("ff8a5c")}
var _on := Control.new()
var _faces: Array[Texture2D] = [null, null]
var _shown: Array[float] = [1.0, 1.0]
var _wait: Array[int] = [0, 0]
var writing := TduWriting.new()          # the great words, by Remi's own hand
var _count: Array[int] = [0, 0]
var _pops: Array[int] = [0, 0]
var _small: Array = [["", 0, 0], ["", 0, 0]]
var _great: Array = ["", 0, 0]
var _clock: int = 0
var _scene: float = 0.0                # 1: a finishing move runs, no bars, a strip of ink above and below
var _hurt: Array[int] = [0, 0]         # steps for which the face of whoever was hit still shakes


func _ready() -> void:
	layer = 20
	_on.set_anchors_preset(Control.PRESET_FULL_RECT)
	_on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_on)
	_on.draw.connect(_paint)
	add_child(writing)
	writing.landed.connect(_landed)
	for i in 2:
		var path := "res://games/tide_duel/art/%s/face.webp" % stage.fighters[i].one.art
		_faces[i] = load(path) if ResourceLoader.exists(path) else null


func call_out(word: String, who: int, steps: int) -> void:
	_small[who] = [word, steps, 0]


## The last stroke of a word is a blow, and all feel it.
func _landed() -> void:
	SndLayers.play("hit", {"weight": 4, "material": "wood"})
	ActJuice.shake(0.42)


func ko() -> void:
	writing.clear()
	writing.write("K.O.", {"at": Vector2(960, 242), "high": 180.0, "steps": 20, "stays": 64})


## The other one hardly stands: now a finishing move.
func last(who: int) -> void:
	writing.clear()
	writing.write("FINISH!", {"at": Vector2(960, 236), "high": 150.0, "steps": 26, "stays": 40})
	call_out("CUT!", 1 - who, 160)


func scene(who: int, name_: String) -> void:
	writing.clear()
	_small = [["", 0, 0], ["", 0, 0]]
	_great = [name_, 54, who]
	_scene = 1.0


func hurts(who: int, weight: int) -> void:
	_hurt[who] = 6 + 4 * weight


func great(who: int, name_: String) -> void:
	_great = [name_, 54, who]


func _physics_process(_delta: float) -> void:
	_clock += 1
	_great[1] = maxi(int(_great[1]) - 1, 0)
	var sim := stage.sim
	if sim.finish_by < 0:
		_scene = maxf(_scene - 0.1, 0.0)
	if sim.phase_id == FightSim.INTRO and stage.runs:
		if sim.phase_t == 4:
			writing.clear()
			writing.write("ROUND %d" % mini(sim.round, 3), {"at": Vector2(960, 196), "high": 84.0, "steps": 34, "stays": 52, "pencil": false})
		if sim.phase_t == sim.rules.intro_steps - WRITES:      # the last stroke falls in the step in which the fight begins
			writing.write("FIGHT!", {"at": Vector2(960, 385), "high": 235.0, "steps": WRITES, "stays": 12})
	if stage.runs:
		writing.step()
	for i in 2:
		_hurt[i] = maxi(_hurt[i] - 1, 0)
		_pops[i] = maxi(_pops[i] - 1, 0)
		if sim.fighters[i].taken < 2:
			_count[i] = 0
		_small[i][1] = maxi(int(_small[i][1]) - 1, 0)
		_small[i][2] += 1
		var part := float(sim.fighters[i].hp) / sim.fighters[i].data.hp
		_wait[i] = 34 if sim.fighters[i].taken > 0 else maxi(_wait[i] - 1, 0)      # what was lost in this row of blows stays to be seen until it is over
		_shown[i] = part if _shown[i] < part else maxf(part, _shown[i] - 0.012) if _wait[i] == 0 else _shown[i]
	_on.queue_redraw()


func _slab(x: float, y: float, w: float, h: float, way: float, c: Color) -> void:
	var lean := h * 0.45 * way
	_on.draw_colored_polygon(PackedVector2Array([Vector2(x + lean, y), Vector2(x + w * way + lean, y), Vector2(x + w * way, y + h), Vector2(x, y + h)]), c)


func _text(at: Vector2, words: String, size: int, c: Color, side: int = 0, rim: int = 10) -> void:
	text_on(_on, at, words, size, c, side, rim)


## A face cut round. way: 1 as painted, -1 looks the other way.
static func face_on(on: CanvasItem, c: Vector2, r: float, picture: Texture2D, way: float = 1.0) -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 48:
		var a := Vector2.from_angle(i * TAU / 48.0)
		points.append(c + a * r)
		uvs.append(Vector2(a.x * way, a.y) * 0.5 + Vector2(0.5, 0.5))
	on.draw_polygon(points, [Color.WHITE], uvs, picture)


## side: -1 begins at `at`, 0 its middle, 1 ends there.
static func text_on(on: CanvasItem, at: Vector2, words: String, size: int, c: Color, side: int = 0, rim: int = 10) -> void:
	var wide := FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at - Vector2(wide * (0.5 if side == 0 else 1.0 if side > 0 else 0.0), 0)
	on.draw_string_outline(FONT, p, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, rim, INK)
	on.draw_string(FONT, p, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


## A word that is stamped over a fighter: large, a little too small, right, on a stroke of ink so that no flash swallows it. say_: [word, steps left, age]
func _stamp(at: Vector2, say_: Array) -> void:
	var word: String = say_[0]
	var age: float = say_[2]
	var c: Color = CALLS.get(word.get_slice(" x", 0), PAPER)
	var great := word == "OPEN!"
	var k := lerpf(1.9, 0.92, minf(age / 4.0, 1.0)) if age < 4 else lerpf(0.92, 1.0, minf((age - 4.0) / 4.0, 1.0))
	if great and age > 8:
		k += 0.05 * sin(age * 0.5)
	var goes := clampf(say_[1] / 6.0, 0.0, 1.0)
	var size := 84 if great else 62
	var wide := FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	at.x = clampf(at.x, wide * 0.5 + 50.0, 1870.0 - wide * 0.5)
	at.y = maxf(at.y - (1.0 - goes) * 26.0, 270.0)
	var small := minf(_on.size.x / 1920.0, _on.size.y / 1080.0)
	var corner := (_on.size - Vector2(1920, 1080) * small) * Vector2(0.5, 0.0)
	_on.draw_set_transform(corner + at * small, -0.07, Vector2.ONE * small * k)
	var w := wide * 0.5 + 34.0
	var h := size * 0.56
	for one: Array in [[0.0, Color(INK, 0.92 * goes)], [h * 0.80, Color(c, goes)]]:       # the ink, and a thin line of his colour under it
		var y: float = -h + one[0] * 2.0
		var low: float = h if one[0] == 0.0 else y + 8.0
		_on.draw_colored_polygon(PackedVector2Array([Vector2(-w + 6, y), Vector2(-w * 0.2, y - (7.0 if one[0] == 0.0 else 0.0)), Vector2(w + 22, y + 3), Vector2(w + 2, (y + low) * 0.5), Vector2(w - 4, low), Vector2(-w * 0.3, low + (6.0 if one[0] == 0.0 else 0.0)), Vector2(-w - 20, low - 3), Vector2(-w - 2, (y + low) * 0.5)]), one[1])
	text_on(_on, Vector2(0, size * 0.32), word, size, Color(Color.WHITE if age < 3 else c, goes), 0, 0)
	_on.draw_set_transform(corner, 0.0, Vector2.ONE * small)


## How many blows in a row the other one has landed: each one makes the number jump, and a long row makes it larger.
func _hits(beaten: int, count: int) -> void:
	if count != _count[beaten]:
		_count[beaten] = count
		_pops[beaten] = 7
	var side := 1.0 if beaten == 0 else -1.0                    # it stands on the side of whoever strikes
	var small := minf(_on.size.x / 1920.0, _on.size.y / 1080.0)
	var corner := (_on.size - Vector2(1920, 1080) * small) * Vector2(0.5, 0.0)
	var c := Color("ffe08a").lerp(Color("ff6a3c"), clampf((count - 2) / 6.0, 0.0, 1.0))
	_on.draw_set_transform(corner + Vector2(960.0 + side * 790.0, 350.0) * small, -0.09, Vector2.ONE * small * (1.0 + 0.075 * _pops[beaten]))
	var number := str(count)
	var size := mini(104 + count * 7, 160)
	var wide := FONT.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	text_on(_on, Vector2(-54, 0), number, size, Color.WHITE if _pops[beaten] > 5 else c, 0, 26)
	text_on(_on, Vector2(-40 + wide * 0.5, -4), "HITS", 50, PAPER, -1, 16)
	_on.draw_set_transform(corner, 0.0, Vector2.ONE * small)


func _paint() -> void:
	var k := minf(_on.size.x / 1920.0, _on.size.y / 1080.0)
	if k <= 0.0:
		return
	writing.scale = Vector2.ONE * k
	writing.position = (_on.size - Vector2(1920, 1080) * k) * Vector2(0.5, 0.0)
	_on.draw_set_transform((_on.size - Vector2(1920, 1080) * k) * Vector2(0.5, 0.0), 0.0, Vector2.ONE * k)
	if not stage.shows_bars:
		return
	var sim := stage.sim
	if _scene > 0.0:
		var high := 96.0 * _scene
		_on.draw_rect(Rect2(-1000, 0, 3920, high), INK)
		_on.draw_rect(Rect2(-1000, 1080 - high, 3920, high + 1000), INK)
		_banner()
		return
	for i in 2:
		var b := sim.fighters[i]
		var f := stage.fighters[i]
		var way := 1.0 if i == 0 else -1.0                      # the bars empty towards the faces
		var x := 188.0 if i == 0 else 1732.0
		var own := Color(f.one.colour)
		var part := float(b.hp) / b.data.hp
		_slab(x - 6 * way, 46, 676, 46, way, INK)
		_slab(x, 52, 664.0, 34, way, Color("3a3346"))
		_slab(x, 52, 664.0 * _shown[i], 34, way, Color("fff3df"))
		_slab(x, 52, 664.0 * part, 34, way, RED if part < 0.25 and _clock / 10 % 2 == 0 else own)
		_slab(x, 54, 664.0 * part, 8, way, own.lightened(0.45))
		var hurt := float(sim.posture[i]) / int(TduBook.POSTURE.most)
		var shiver := Vector2(sin(_clock * 2.1), cos(_clock * 1.7)) * 3.0 if hurt > 0.8 else Vector2.ZERO
		_slab(x + shiver.x - 4 * way, 97 + shiver.y, 468, 20, way, INK)
		_slab(x + shiver.x, 100 + shiver.y, 460.0 * hurt, 14, way, Color.WHITE if hurt > 0.8 and _clock / 5 % 2 == 0 else POSTURE)
		_text(Vector2(x + 8 * way, 40), f.one.name, 32, PAPER, -1 if i == 0 else 1)
		for r in sim.rules.rounds_to_win:                       # a lamp for each round
			var at := Vector2(x + way * (640.0 - r * 44.0), 116)
			_on.draw_circle(at, 16, INK)
			_on.draw_circle(at, 11, Color("ffd36a") if r < sim.wins[i] else Color("4a4458"))
			if r < sim.wins[i]:
				_on.draw_circle(at, 5, Color.WHITE)
		# the skill meter, below: four parts, full is the great one
		var low := 1006.0
		var full := b.meter >= sim.rules.meter_max
		var mx := 60.0 if i == 0 else 1860.0
		_slab(mx - 5 * way, low - 5, 432, 32, way, INK)
		_slab(mx, low, 422.0, 22, way, Color("3a3346"))
		_slab(mx, low, 422.0 * b.meter / sim.rules.meter_max, 22, way, (Color.WHITE if _clock / 6 % 2 == 0 else own) if full else own)
		for q in [1, 2, 3]:
			_slab(mx + way * 422.0 * q / 4.0, low, 4, 22, way, INK)
		if full:
			_text(Vector2(mx, low - 14), "GREAT SKILL READY", 26, Color("fff3c0"), -1 if i == 0 else 1, 8)
		# the face
		var c := Vector2(104.0 if i == 0 else 1816.0, 92) + Vector2(sin(_hurt[i] * 2.3), cos(_hurt[i] * 1.9)) * minf(_hurt[i], 9.0)
		_on.draw_circle(c, 82, INK)
		_on.draw_circle(c, 75, own.darkened(0.45))
		if _faces[i] != null:
			face_on(_on, c, 75.0, _faces[i], way)
		if _hurt[i] > 0:
			_on.draw_circle(c, 75, Color(RED, 0.55 * minf(_hurt[i] / 10.0, 1.0)))
		_on.draw_arc(c, 77, 0, TAU, 48, own, 6.0, true)
		if b.taken > 1:
			_hits(i, b.taken)
		if _small[i][1] > 0:
			_stamp(_seen(f.position + Vector2(0, -f.size.y - 58)), _small[i])
		if sim.is_warned(i):                                      # red: no guard stops what comes now
			var p := _seen(f.position + Vector2(f.facing * 30, -f.size.y - 70))
			var big := 40.0 + 9.0 * sin(_clock * 0.6)
			for one: Array in [[big + 9, INK], [big, TduBook.RED], [big * 0.4, Color.WHITE]]:
				var s: float = one[0]
				_on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 1.3), p + Vector2(s * 0.62, 0), p + Vector2(0, s * 1.3), p + Vector2(-s * 0.62, 0)]), one[1])
	_on.draw_circle(Vector2(960, 74), 52, INK)
	_text(Vector2(960, 95), str(ceili(sim.timer / 60.0)), 56, PAPER, 0, 0)
	_banner()


func _banner() -> void:
	if _great[1] > 0:
		var u: float = 1.0 - _great[1] / 54.0
		var way := 1.0 if _great[2] == 0 else -1.0
		var open := smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.86, 1.0, u))
		if _scene > 0.0:                       # the name of a finishing move stands in the lower strip, nothing before the two
			_text(Vector2(960 - way * (1.0 - smoothstep(0.0, 0.25, u)) * 1300.0, 1052), _great[0], 58, Color(Color(stage.fighters[_great[2]].one.colour).lightened(0.35), open), 0, 10)
			return
		_on.draw_rect(Rect2(-1000, 760 - 58 * open, 3920, 116 * open), Color(INK, 0.86))
		_text(Vector2(960 - way * (1.0 - smoothstep(0.0, 0.25, u)) * 900.0 + way * u * 30.0, 786), _great[0], 78, Color(stage.fighters[_great[2]].one.colour).lightened(0.35), 0, 14)


## Where a place of the world stands on the picture of 1920 x 1080.
func _seen(at: Vector2) -> Vector2:
	return (at - stage.camera.position - stage.camera.offset) * stage.camera.zoom - Vector2((stage.view.size.x - 1920) * 0.5, 0.0)
