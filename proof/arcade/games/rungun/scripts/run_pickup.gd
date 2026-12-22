class_name RunPickup
extends ActBody
## A thing to walk into: a gun under its sign, an instrument on a drum skin, bombs, or something that only counts. It hops out, waits, blinks and goes.

const POINTS: Dictionary = {"note": 200, "note_big": 1000, "fish": 500, "bun": 300, "medal": 2000}
const GUNS: Array[String] = ["h", "s", "f", "r", "l"]
const STAY: int = 900              # steps

var what: String = "note"
var age: int = 0
var stays: bool = false            # laid down by the level: waits for ever


static func lay(into: Node, id: String, at: Vector2, v: Vector2 = Vector2(0, -3.4), forever: bool = false) -> RunPickup:
	var p := RunPickup.new()
	p.what = id
	p.size = Vector2i(14, 12)
	p.stays = forever
	p.z_index = 6
	into.add_child(p)
	p.position = at.round()
	p.vel = v
	return p


func art() -> String:
	return "sign_" + what if what in GUNS or what == "g" else what


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	age += 1
	var down := vel.y
	vel.y = minf(vel.y + 0.2, 4.0)
	move(vel)
	if wall != 0:
		vel.x = -signf(wall) * 0.8
	if on_floor:
		vel = Vector2(0, -down * 0.4) if down > 1.6 else Vector2.ZERO
	if age > 14:
		for a in ActWorld.actors:
			if a is RunHero and (a as RunHero).may_take() and a.box().grow(3).intersects(box()):
				(a as RunHero).pick(what, position)
				queue_free()
				return
	if (age > STAY and not stays) or position.y > ActWorld.bottom() + 30:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if not stays and age > STAY - 150 and age % 8 < 3:
		return
	RunArt.draw(self, art(), age / 8 % RunArt.count(art()), Vector2.ZERO)
