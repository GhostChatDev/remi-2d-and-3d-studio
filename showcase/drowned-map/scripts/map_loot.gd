class_name MapLoot
extends Node2D
## What a beaten one or a chest gives, to be seen: coins and things jump out, bounce once and fly to the hero, with a little sound as they arrive.
## The tale has given them already: this is only the picture of it.
##   MapLoot.burst(world, at, {"coins": 12, "items": {"reed": 2}}, tale)

const FLY: int = 34                     # steps before it comes to him
const LONGEST: int = 200                # and by then it is gone, wherever it is
const GOLD: Color = Color("#f2bd3a")
const LEAD: Color = Color("#2b2a30")

var tale: TalGame
var bits: Array[Dictionary] = []        # {"at", "vel", "what", "colour", "floor", "t"}
var _pack := ActBatch.new()
var _heard: int = 0
var _t: int = 0


static func burst(world: Node, at: Vector2, loot: Dictionary, tale_: TalGame, floor_y: float = INF) -> MapLoot:
	var me := MapLoot.new()
	me.tale = tale_
	me.z_index = 20
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([at, Engine.get_physics_frames()])
	var many: Array = []
	var coins := int(loot.get("coins", 0))
	for i in mini(ceili(coins / 3.0), 8):
		many.append(["coin", GOLD, ""])
	for id: String in loot.get("items", {}):
		var row: Dictionary = tale_.book.items.get(id, {})
		for i in mini(int(loot.items[id]), 2):
			many.append(["item", Color(str(row.get("colour", "#cfd6dc"))), str(row.get("shape", "ring"))])
	for one: Array in many:
		me.bits.append({"at": at + Vector2(dice.randf_range(-14, 14), dice.randf_range(-20, 0)), "vel": Vector2(dice.randf_range(-5.0, 5.0), dice.randf_range(-11.0, -5.5)),
			"what": one[0], "colour": one[1], "shape": one[2], "floor": floor_y if floor_y != INF else at.y + 60.0, "t": -dice.randi_range(0, 8)})
	if me.bits.is_empty():
		me.free()
		return null
	world.add_child(me)
	return me


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	_t += 1
	var hero := ActWorld.hero
	for b: Dictionary in bits:
		b.t += 1
		if b.t < 0:
			continue
		if b.t < FLY or hero == null:
			b.vel += Vector2(0, 0.55)
			b.at += b.vel
			if b.at.y > b.floor and b.vel.y > 0.0:                    # it bounces where the ground is, then lies a moment
				b.at.y = b.floor
				b.vel = Vector2(b.vel.x * 0.6, -b.vel.y * 0.42)
		else:
			var goal := hero.middle()
			var way: Vector2 = goal - (b.at as Vector2)
			b.vel = (b.vel as Vector2) * 0.80 + way.normalized() * (2.0 + (b.t - FLY) * 0.55)
			b.at += b.vel
			if way.length() < 34.0 + (b.vel as Vector2).length():
				b.t = LONGEST
				if _t - _heard >= 4:
					_heard = _t
					MapSounds.play("get", b.at, 0.05)
	bits = bits.filter(func(b: Dictionary) -> bool: return b.t < LONGEST)
	if bits.is_empty():
		queue_free()
	queue_redraw()


func _draw() -> void:
	for b: Dictionary in bits:
		if b.t < 0:
			continue
		var at: Vector2 = b.at
		var colour: Color = b.colour
		if b.t >= FLY:                                                # a streak behind it on its way to him
			_pack.line(at - (b.vel as Vector2) * 2.2, at, Color(colour, 0.45), 6.0)
		match b.what:
			"coin":
				var wide := maxf(absf(cos(_t * 0.25 + at.x * 0.05)), 0.25)
				_oval(at, Vector2(11.0 * wide + 2.5, 13.5), LEAD)
				_oval(at, Vector2(11.0 * wide, 11.0), colour)
				_oval(at + Vector2(-3.0 * wide, -3.5), Vector2(3.5 * wide, 3.5), Color(1, 0.96, 0.78, 0.95))
			_:
				_oval(at, Vector2(14.0, 14.0), LEAD)
				match String(b.shape):
					"leaf":
						_pack.poly(PackedVector2Array([at + Vector2(-11, 6), at + Vector2(0, -10), at + Vector2(11, -6), at + Vector2(2, 8)]), colour)
					"paper", "cloth":
						_pack.poly(PackedVector2Array([at + Vector2(-9, -8), at + Vector2(9, -10), at + Vector2(10, 8), at + Vector2(-8, 10)]), colour)
					"wood":
						_pack.line(at + Vector2(-8, 8), at + Vector2(8, -8), colour, 7.0)
					_:
						_oval(at, Vector2(10.5, 10.5), colour)
				_pack.round(at + Vector2(-4, -5), 3.0, Color(1, 1, 1, 0.85))
		_pack.round(at, 18.0, Color(colour, 0.14))
	_pack.flush(self)


func _oval(at: Vector2, size: Vector2, colour: Color) -> void:
	var p := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		p.append(at + Vector2(cos(a) * size.x, sin(a) * size.y))
	_pack.poly(p, colour, at)
