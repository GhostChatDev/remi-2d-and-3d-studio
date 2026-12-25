class_name NerinArts
extends Node2D
## What Nerin's later skills leave in the world and how long it lasts: needles, a block of ice to stand on, rain, a coat of water round Remi, a mirror of ice, a river that stops everything.
##   nerin.arts.begins("ice_needles")      arts.shields(hit) -> true: that blow is spent        numbers: "arts" in data/nerin.json

const ICE: Array[Color] = [Color("#2f6f8c"), Color("#8fd3e6"), Color("#e9fbff")]

var mate: NerinMate
var needles: Array[Dictionary] = []        # {at, v, age, done}
var blocks: Array[Dictionary] = []         # {at, age, board}
var rain: int = 0
var coat: bool = false
var mirror: int = 0
var river: int = 0                         # steps since it began, 0: none
var _t: int = 0
var _pack := ActBatch.new()


func numbers() -> Dictionary:
	return NerinMate.book().arts


func begins(id: String) -> void:
	var h := float(mate.hero.feel.size.y)
	var n := numbers()
	match id:
		"ice_needles":
			var foe := mate.nearest()
			var from := mate._hand
			var to := from.direction_to(foe.middle()) if foe != null else Vector2(mate.facing, 0)
			for i in 5:
				needles.append({"at": from + Vector2(0, (i - 2) * 9.0), "v": to.rotated((i - 2) * 0.085) * float(n.needles.fast) * h, "age": -i * 3, "done": {}})
			SndBox.play("duel_ice", mate, 0.10)
		"ice_step":
			var he := mate.hero
			var y := he.position.y + 6.0 if not he.on_floor else he.position.y - 0.62 * h
			var x := he.position.x + (0.0 if not he.on_floor else he.facing * 0.85 * h)
			var half := float(n.step.half) * h
			var g := mate.game.stage.place.ground
			g._board([Vector2(x - half, y), Vector2(x + half, y)], "unseen")
			blocks.append({"at": Vector2(x, y), "half": half, "age": 0, "board": g.boards[-1]})
			SndBox.play("duel_ice", mate, 0.05)
		"soft_rain":
			rain = int(n.rain.steps)
			SndBox.play("duel_water", mate, 0.0)
		"water_coat":
			coat = true
			SndBox.play("duel_splash", mate, 0.0)
		"ice_mirror":
			mirror = int(n.mirror.steps)
			SndBox.play("duel_ice", mate, 0.0)
		"frozen_river":
			river = 1
			SndBox.play("duel_wave", mate, 0.0)
			ActJuice.shake(0.5)


## A blow on Remi: is it stopped?
func shields(hit: Dictionary) -> bool:
	var from: Variant = hit.get("from")
	if coat:
		coat = false
		mate.frost.splash(mate.hero.middle(), 22, false)
		SndBox.play("duel_splash", mate, 0.0)
		return true
	if mirror > 0 and from is CmbFoe and is_instance_valid(from) and from.duel == null:
		mate.frost.wets(from, 60)
		mate.frost.freezes(from)
		mate.frost.splash(mate.hero.middle(), 14, true)
		return true
	return false


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(mate) or mate.game.stage == null or not ActStep.running():
		return
	_t += 1
	var h := float(mate.hero.feel.size.y)
	var n := numbers()
	for o in needles:
		o.age += 1
		if o.age <= 0:
			continue
		o.at += o.v
		for f: CmbFoe in CmbFoe.all.duplicate():
			if f.st != "dead" and f.hurt.on and not o.done.has(f) and Rect2(f.box()).grow(0.05 * h).has_point(o.at):
				o.done[f] = true
				var wet := mate.frost.is_wet(f)
				ActBox.strike(ActBox.HERO, Rect2i(int(o.at.x - 6), int(o.at.y - 6), 12, 12).merge(f.box()), mate._blow("nerin_needle", n.needles.damage, signf(o.v.x), {"stun": 16}), {})
				if wet and is_instance_valid(f):
					mate.frost.freezes(f)
				o.age = 999
				mate.frost.splash(o.at, 5, true)
				break
	needles = needles.filter(func(o: Dictionary) -> bool: return o.age < 46)
	for b in blocks:
		b.age += 1
		if b.age >= int(n.step.steps):
			mate.game.stage.place.ground.boards.erase(b.board)
			mate.frost.splash(b.at, 16, true)
	blocks = blocks.filter(func(b: Dictionary) -> bool: return b.age < int(n.step.steps))
	if rain > 0:
		rain -= 1
		if rain % int(n.rain.every) == 0 and mate.hero.st != "dead":
			mate.hero.heal(int(n.rain.heals))
		if rain % 30 == 0:
			for f: CmbFoe in CmbFoe.all:
				if f.st != "dead" and absf(f.position.x - mate.hero.position.x) < 2.2 * h:
					mate.frost.wets(f, 200)
	mirror = maxi(mirror - 1, 0)
	if river > 0:
		river += 1
		var reach := river * float(n.river.fast) * h
		for f: CmbFoe in CmbFoe.all.duplicate():
			if f.st != "dead" and f.hurt.on and not mate.frost.is_ice(f) and absf(f.position.x - mate.position.x) < reach and absf(f.position.x - mate.position.x) < 6.0 * h:
				mate.frost.wets(f, 120)
				mate.frost.freezes(f)
		if river > int(n.river.steps):
			river = 0
	queue_redraw()


func _exit_tree() -> void:
	if is_instance_valid(mate) and mate.game.stage != null and is_instance_valid(mate.game.stage.place):
		for b in blocks:
			mate.game.stage.place.ground.boards.erase(b.board)


# --- pictures --------------------------------------------------------------------------------------------------------------------------------------

func _tone(c: Color) -> Color:
	return mate._tone(c)


func _draw() -> void:
	var h := float(mate.hero.feel.size.y)
	for o in needles:
		if o.age <= 0:
			continue
		var way := (o.v as Vector2).normalized()
		var side := way.orthogonal() * h * 0.020
		_pack.poly(PackedVector2Array([o.at + way * h * 0.13, o.at + side, o.at - way * h * 0.10, o.at - side]), _tone(ICE[1]))
		_pack.line(o.at - way * h * 0.08, o.at + way * h * 0.12, _tone(ICE[2]), 2.5)
	for b in blocks:
		var left := float(int(numbers().step.steps) - int(b.age))
		var grow := smoothstep(0.0, 8.0, b.age)
		if left < 50.0 and int(left) % 8 < 3:                       # it is about to break
			grow *= 0.96
		var w: float = b.half * grow
		var at: Vector2 = b.at
		_pack.poly(PackedVector2Array([at + Vector2(-w, 0), at + Vector2(w, 0), at + Vector2(w * 0.78, h * 0.20), at + Vector2(w * 0.10, h * 0.34), at + Vector2(-w * 0.70, h * 0.22)]), _tone(Color(ICE[0], 0.90)))
		_pack.poly(PackedVector2Array([at + Vector2(-w * 0.96, 1), at + Vector2(w * 0.96, 1), at + Vector2(w * 0.80, h * 0.07), at + Vector2(-w * 0.82, h * 0.08)]), _tone(ICE[1]))
		_pack.line(at + Vector2(-w * 0.95, 2), at + Vector2(w * 0.95, 2), _tone(ICE[2]), 4.0)
	var he := mate.hero
	var mid := he.middle()
	if rain > 0:
		var fade := minf(rain / 30.0, 1.0)
		for k in 34:
			var u := fposmod(_t * 0.034 + k * 0.381, 1.0)
			var x := (fposmod(k * 0.618, 1.0) - 0.5) * 2.6 * h
			var p := Vector2(he.position.x + x - 14.0 * u, he.position.y - 1.9 * h + 1.9 * h * u)
			_pack.line(p, p + Vector2(-3, h * 0.07), _tone(Color(NerinMate.WATER[2], 0.75 * fade)), 2.6)
			if u > 0.93:
				_pack.line(Vector2(p.x - 9, he.position.y - 2), Vector2(p.x + 9, he.position.y - 2), _tone(Color(NerinMate.WATER[2], 0.6 * fade)), 2.0)
	if coat or mirror > 0:
		var ice := mirror > 0
		var n := 8 if ice else 30
		var last := Vector2.INF
		for i in n + 1:
			var a := TAU * i / n + (0.2 if ice else 0.0)
			var wob := 1.0 if ice else 1.0 + 0.03 * sin(a * 4.0 + _t * 0.13)
			var p := mid + Vector2(cos(a) * 0.46, sin(a) * 0.62) * h * wob
			if last != Vector2.INF:
				var glint := 0.45 + 0.45 * absf(sin(a + _t * 0.04))
				_pack.line(last, p, _tone(Color(ICE[2] if ice else NerinMate.WATER[2], glint * (minf(mirror / 40.0, 1.0) if ice else 1.0))), 6.0 if ice else 4.5)
				if ice:
					_pack.line(p, mid + (p - mid) * 0.72, _tone(Color(ICE[1], 0.35)), 2.0)
			last = p
		_pack.poly(_ring(mid, h, 16), _tone(Color(ICE[1] if ice else NerinMate.WATER[1], 0.13)))
	if river > 0:
		var n := numbers().river as Dictionary
		var out := 1.0 - smoothstep(float(n.steps) - 40.0, float(n.steps), river)
		for side: float in [-1.0, 1.0]:
			var reach := minf(river * float(n.fast), 6.0) * h
			var x := 0.0
			var k := 0
			while x < reach:
				var foot := mate.game.stage.stands_from(mate.position.x + side * x, mate.position.y - 60.0)
				var tall := h * (0.16 + 0.12 * sin(k * 2.4)) * smoothstep(0.0, 14.0, (reach - x) / (h * float(n.fast)))
				var at := Vector2(mate.position.x + side * x, foot + 4.0)
				_pack.poly(PackedVector2Array([at + Vector2(-20, 0), at + Vector2(side * 10.0 + 4.0 * sin(k), -tall * 1.7), at + Vector2(22, 0)]), _tone(Color(ICE[1], 0.92 * out)))
				_pack.line(at + Vector2(-14, 0), at + Vector2(side * 10.0, -tall * 1.6), _tone(Color(ICE[2], 0.9 * out)), 2.6)
				x += 34.0
				k += 1
	_pack.flush(self)


static func _ring(mid: Vector2, h: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(mid + Vector2(cos(TAU * i / n) * 0.45, sin(TAU * i / n) * 0.61) * h)
	return out
