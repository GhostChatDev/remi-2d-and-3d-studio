class_name MapEel
extends MapFoe
## An eel hand: it lives in the water under the planks and never leaves it. Rings on the water and drops that jump between the boards say where it comes up; then it shoots up through them and snaps.
## Whoever has stepped aside finds it standing there for a while, and may strike. MapFoeCrowd puts it into a wave by its name, "eel". Numbers: data/foes.json.

const UP: int = 8                          # steps until it stands
const SNAPS: Vector2 = Vector2(2, 16)      # steps of the attack in which it hits
const SINKS: int = 16
const SWIMS: float = 0.050                 # body heights a step, under the planks
const HIGH: float = 1.28
const REACH: float = 0.34
const SKIN := [Color("#171430"), Color("#3b3568"), Color("#645b9b"), Color("#e0cfa6")]
const FIN := Color("#c4713f")
const RINGS := Color("#dff3f0")

var out: float = 0.0                       # 0 under the planks, 1 all of it
var _gape: float = 0.2
var _leans: float = 0.0
var _hurts: int = 0
var _pic := Node2D.new()
var _pack := ActBatch.new()
var _own: float = 0.0


static func put_eel(on: CmbScene, at: Vector2) -> MapEel:
	var words := MapFoe.book()
	var e := MapEel.new()
	e.kind_name = "eel"
	e.hero_px = on.tall
	e.setup("walker", CmbFoe.in_px(CmbFoe.kinds(MapFoe.file())["eel"], on.tall))
	e.data.dead_steps = 46
	e.tall = on.tall / 26.0
	e.slot = e.data.keeps
	e.manner = words.manners.eel
	e.pattern = e.data.pattern
	e.nature = on.crowd.dice.randf()
	on.world.add_child(e)
	e.place(at)
	e._own = e.nature * 9.0
	e.self_modulate.a = 0.0
	e._pic.z_index = 6                              # before him: the warning is at his feet
	e._pic.draw.connect(e._paint)
	e.add_child(e._pic)
	e.go("move")
	return e


func depth() -> float:
	return 0.0


func leads() -> bool:
	return false


func _think() -> void:
	_wear_marks()
	waited += 1
	turn_t = turn_t + 1 if turn else 0
	if balance != null:
		CmbSmall.step(self)
	vel = Vector2.ZERO
	on_floor = true
	_hurts = maxi(_hurts - 1, 0)
	match st:
		"sleep": go("move")
		"move": _swims()
		"warn":
			out = 0.0
			hurt.on = false
			if t >= int(data.pattern.warn):
				face_target()
				go("attack")
				attacked.emit("eel")
				tell("swing", {"type": "eel"})
				SndBox.play("duel_splash", self, 0.08)
				ActJuice.shake(0.25)
				got_him = false
				slipped = false
				mem = {"done": {}}
		"attack":
			hurt.on = true
			out = 1.0 - pow(1.0 - minf(t / float(UP), 1.0), 2.6)
			_gape = 1.0 - smoothstep(8.0, 13.0, t)
			if t >= int(SNAPS.x) and t <= int(SNAPS.y):
				_hits_him(Rect2i(int(position.x - bodies(REACH)), int(position.y - bodies(HIGH) * out), int(bodies(REACH) * 2.0), int(bodies(HIGH) * out) + 10), {"type": "eel", "damage": data.damage, "weight": "mid"})
			if t >= int(data.pattern.active):
				go("recover")
		"recover":
			hurt.on = true
			_gape = lerpf(_gape, 0.25, 0.08)
			out = 1.0 - smoothstep(float(int(data.pattern.recover) - SINKS), float(data.pattern.recover), t)
			if t >= int(data.pattern.recover):
				_under()
		"stun", "dizzy":
			_gape = 0.8
			out = 1.0
			if t >= stun_len:
				t = maxi(int(data.pattern.recover) - 40, 0)
				st = "recover"
		"dead":
			_gape = 0.6
			out = 1.0 - smoothstep(16.0, 44.0, t)
			if t >= int(data.dead_steps):
				queue_free()
		_: go("recover")


func _under() -> void:
	out = 0.0
	hurt.on = false
	turn = false
	rest_left = int(data.rest) + int(30.0 * nature)
	go("move")


## Under the planks to where he stands, as long as there is water. It comes up only where he is, and only when it is its turn.
func _swims() -> void:
	hurt.on = false
	out = 0.0
	rest_left = maxi(rest_left - 1, 0)
	var he := target()
	if he == null:
		return
	var to: float = target_feet().x + (nature - 0.5) * bodies(0.5) * (0.0 if turn else 5.0)
	for f: CmbFoe in CmbFoe.all:                       # two never come up through the same boards
		if f != self and f is MapEel and f.st != "dead" and absf(f.position.x - to) < bodies(0.85) and (f.st != "move" or f.turn or f.get_index() < get_index()):
			to = f.position.x + (bodies(0.95) if position.x >= f.position.x else -bodies(0.95))
	var next := move_toward(position.x, to, bodies(SWIMS) * (1.7 if absf(to - position.x) > bodies(2.5) else 1.0))
	if has_water(next):
		position.x = next
		position.y = float(ActWorld.maps[0].call("way", next)) if not ActWorld.maps.is_empty() and ActWorld.maps[0].has_method("way") else position.y
	if turn and rest_left <= 0 and he.get("on_floor") and absf(target_feet().x - position.x) < bodies(0.16) and has_water(target_feet().x):
		go("warn")
		warned.emit("eel")
		tell("warn", {"type": "eel"})
		SndBox.play("duel_water", self, 0.06)
	elif turn and turn_t > 200:                         # he stands on solid ground: another one may
		turn = false
		rest_left = 40


## Is there water under the boards at this place?
static func has_water(x: float) -> bool:
	return RemiAir.waters.any(func(r: Rect2) -> bool: return x > r.position.x + 60.0 and x < r.end.x - 60.0)


func take(hit: Dictionary) -> String:
	if st in ["move", "warn"] or out < 0.3:
		return "miss"
	_hurts = 10
	return super(hit)


## It holds on to the ground of the marsh: no blow throws it, it only staggers.
func _thrown(hit: Dictionary) -> void:
	_staggers(hit)


func _last_blow(hit: Dictionary) -> void:
	_die(int(hit.get("dir", 1)))
	marks.clear()
	vel = Vector2.ZERO
	tell("die", {"at": hit.get("at", middle()), "push": hit.get("push", ActBox.push_of(hit))})


func _on_picture_near() -> bool:
	return true


# --- picture ---------------------------------------------------------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	_pic.queue_redraw()


func _lit(c: Color) -> Color:
	var he := ActWorld.hero as RemiHero
	return he.skill._light(c) if he != null and he.skill != null else c


func _paint() -> void:
	if st == "warn" or st == "move" and turn and rest_left < 30:
		_rings(clampf(t / float(data.pattern.warn), 0.0, 1.0) if st == "warn" else 0.12)
	_pic.z_index = 6 if st in ["move", "warn"] else 1
	if out > 0.01:
		_body()
	_pack.flush(_pic)


func _rings(u: float) -> void:
	var h := hero_px
	for k in 3:
		var v := fposmod(u * 2.2 + k / 3.0, 1.0)
		var last := Vector2.INF
		for i in 25:
			var a := TAU * i / 24.0
			var p := Vector2(cos(a) * h * 0.62 * v, sin(a) * h * 0.075 * v - 6.0)
			if last != Vector2.INF:
				_pack.line(last, p, Color(RINGS, (1.0 - v) * (0.55 + 0.45 * u)), 6.0 + 5.0 * (1.0 - v))
			last = p
	_pack.poly(_oval(Vector2(0, -4), Vector2(h * 0.34, h * 0.05) * (0.4 + 0.6 * u), 18), Color(0.03, 0.05, 0.12, 0.60 * u))
	for k in 11:                                            # drops jump through the gaps between the boards, higher and higher
		var v := fposmod(steps * 0.045 + k * 0.31 + _own, 1.0)
		var x := (fposmod(k * 0.37 + _own, 1.0) - 0.5) * h * 0.56
		_pack.round(Vector2(x, -4.0 * v * (1.0 - v) * h * (0.16 + 0.62 * u) * (0.6 + 0.4 * fposmod(k * 0.61, 1.0))), h * (0.014 + 0.010 * u), Color(RINGS, 0.95 * minf(u * 4.0, 1.0)))


static func _oval(at: Vector2, half: Vector2, n: int) -> PackedVector2Array:
	var out_ := PackedVector2Array()
	for i in n:
		out_.append(at + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * half)
	return out_


func _body() -> void:
	var h := hero_px
	var way := float(facing)
	var a := steps * 0.07 + _own
	var limp := smoothstep(0.0, 26.0, t) if st == "dead" else 0.0
	var shake := 0.05 * sin(steps * 1.9) * _hurts / 10.0
	var spine: Array[Vector2] = []
	const N: int = 14
	for i in N + 1:
		var u := i / float(N)
		var high := h * (HIGH - 0.16) * (u - (1.0 - out)) - h * 0.04
		var sway := (0.07 * sin(a + u * 3.2) + 0.10 * sin(u * PI) * -way + shake * u) * h + way * h * (0.16 + 0.35 * limp) * u * u
		spine.append(Vector2(sway, -high * (1.0 - 0.45 * limp * u)))
	var last := -1
	for i in N:                                              # what is still under the boards is not seen
		if spine[i + 1].y < 8.0 and last < 0:
			last = i
	if last < 0:
		return
	for layer: Array in [[1.22, SKIN[0]], [1.0, SKIN[1]], [0.72, SKIN[2]]]:
		for i in range(last, N):
			var p := spine[i]
			var q := spine[i + 1]
			p.y = minf(p.y, 8.0)
			var w0 := _thick(i / float(N)) * h * float(layer[0])
			var w1 := _thick((i + 1) / float(N)) * h * float(layer[0])
			var s := (q - p).orthogonal().normalized()
			var off := Vector2(way * h * 0.012, 0) if layer[1] == SKIN[2] else Vector2.ZERO
			_pack.poly(PackedVector2Array([p - s * w0 + off, q - s * w1 + off, q + s * w1 + off, p + s * w0 + off]), _lit(layer[1]))
	for i in range(last, N - 1):                             # the belly, on the side it bites with, with rings across it
		var p := spine[i]
		var q := spine[i + 1]
		p.y = minf(p.y, 8.0)
		var w := _thick(i / float(N)) * h
		_pack.poly(PackedVector2Array([p + Vector2(way * w * 0.35, 0), q + Vector2(way * w * 0.35, 0), q + Vector2(way * w * 0.92, 0), p + Vector2(way * w * 0.92, 0)]), _lit(Color(SKIN[3], 0.80)))
		_pack.line(q + Vector2(way * w * 0.38, 0), q + Vector2(way * w * 0.90, 4), _lit(Color(SKIN[1], 0.6)), 2.5)
		if i % 2 == 0:                                       # and a fin of thin skin down its back
			var b := p + Vector2(-way * w * 1.05, 0)
			var c := q + Vector2(-way * w * 1.05, 0)
			var tip := (b + c) * 0.5 + Vector2(-way * h * (0.075 + 0.015 * sin(a * 2.0 + i)), -h * 0.045)
			_pack.poly(PackedVector2Array([b, tip, c]), _lit(Color(FIN, 0.88)))
			_pack.line((b + c) * 0.5, tip, _lit(FIN.darkened(0.4)), 2.5)
	_head(spine[N], (spine[N] - spine[N - 2]).normalized(), way, h)
	if out < 0.98 or st == "attack" and t < 14:              # splinters and foam where it came through
		for k in 6:
			var v := clampf(t / 16.0, 0.0, 1.0)
			_pack.round(Vector2((k - 2.5) * h * 0.075, -h * 0.05 * absf(sin(k * 2.1 + t * 0.4)) - 2.0), h * 0.032 * (1.2 - v * 0.4), Color(RINGS, 0.75))


static func _thick(u: float) -> float:
	return lerpf(0.125, 0.072, smoothstep(0.0, 0.85, u)) + 0.012 * sin(u * 9.0)


## The hand: two jaws like a thumb and a finger, teeth, an eye that shines, and three feelers.
func _head(at: Vector2, up: Vector2, way: float, h: float) -> void:
	var ahead := (up * 0.35 + Vector2(way, 0.10)).normalized()
	var over := ahead.orthogonal() * (-1.0 if ahead.orthogonal().y > 0.0 else 1.0)
	var open := _gape * 0.62
	for jaw: float in [1.0, -1.0]:
		var d := ahead.rotated(-open * jaw * way * (0.75 if jaw > 0.0 else 0.95))
		var n := d.orthogonal() * (1.0 if d.orthogonal().dot(over) > 0.0 else -1.0) * jaw
		var long := h * (0.31 if jaw > 0.0 else 0.26)
		for layer: Array in [[1.25, SKIN[0], 1.05], [1.0, SKIN[1] if jaw > 0.0 else SKIN[2], 1.0]]:
			var k: float = layer[0]
			_pack.poly(PackedVector2Array([at - d * h * 0.07, at - d * h * 0.02 + n * h * 0.085 * k, at + d * long * 0.45 + n * h * 0.080 * k, at + d * long * 0.88 + n * h * 0.040 * k, at + d * long * float(layer[2]), at + d * long * 0.5 - n * h * 0.006, at]), _lit(layer[1]))
		for i in 4:                                          # teeth on the inside
			var p := at + d * long * (0.42 + 0.15 * i)
			_pack.poly(PackedVector2Array([p - d * h * 0.013, p + d * h * 0.013, p - n * h * (0.050 - 0.006 * i)]), _lit(Color("#f1ead2")))
		if jaw > 0.0:
			var eye := at + d * long * 0.30 + n * h * 0.045
			_pack.round(eye, h * 0.034, SKIN[0])
			_pack.round(eye, h * 0.026, Color("#ffd86a") if st != "dead" else Color("#8d8a70"))
			_pack.round(eye + d * h * 0.007, h * 0.011, Color("#14110c"))
			_pack.round(eye + Vector2(-0.008, -0.010) * h, h * 0.006, Color.WHITE)
	for k in 3:
		var root := at + over * h * (0.03 + 0.03 * k) - ahead * h * 0.05
		var tip := root + (over * (0.13 + 0.03 * k) - ahead * (0.12 - 0.03 * k)).rotated(0.15 * sin(steps * 0.09 + k)) * h
		_pack.line(root, tip, _lit(FIN), 5.0)
