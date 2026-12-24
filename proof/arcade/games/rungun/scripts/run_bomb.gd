class_name RunBomb
extends ActBody
## Something thrown in an arc: the cymbal bombs of the heroes, the socks of the Hush, cannon balls, bombs from above, bales of scrap.
## It hops as often as `hops` says and then goes off; a hit on someone of the other side sets it off at once.

const PULL: float = 0.24

var team: int = ActBox.HERO
var art: String = "grenade"
var hops: int = 2
var radius: float = 26.0
var damage: int = 8
var age: int = 0
var spin: int = 3                  # steps a frame of its turning
var turns: bool = false            # points where it flies, instead of turning
var owner_body: Node = null


## with: any of the fields above.
static func throw(into: Node, from: Vector2, v: Vector2, with: Dictionary) -> RunBomb:
	var b := RunBomb.new()
	b.size = with.get("size", Vector2i(8, 8))
	for key: String in with:
		b.set(key, with[key])
	b.z_index = 8
	into.add_child(b)
	b.position = from.round()
	b.vel = v
	return b


## The speed with which something lands on `to` after n steps.
static func arc(from: Vector2, to: Vector2, n: int) -> Vector2:
	return Vector2((to.x - from.x) / n, (to.y - from.y) / n - PULL * (n + 1) / 2.0)


static func count_of(who: Node) -> int:
	return ActWorld.actors.reduce(func(n: int, a: ActBody) -> int: return n + int(a is RunBomb and (a as RunBomb).owner_body == who), 0)


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	age += 1
	vel.y = minf(vel.y + PULL, 7.0)
	var before := vel
	move(vel)
	if age > 3 and _touches():
		go_off()
	elif wall != 0:
		vel.x = -before.x * 0.4
	elif on_floor and before.y > 0.0:
		hops -= 1
		if hops < 0:
			go_off()
		else:
			SndBox.play("run_shell", position, 0.1)
			vel = Vector2(before.x * 0.62, -maxf(before.y * 0.5, 1.4))
			on_floor = false
	if position.y > ActWorld.bottom() + 30 or age > 400:
		queue_free()
	queue_redraw()


func _touches() -> bool:
	return ActBox.all.any(func(b: ActBox) -> bool: return b.team != team and b.team != ActBox.NEUTRAL and b.on and b.safe <= 0 and b.rect().intersects(box()))


func go_off() -> void:
	RunFx.blast(team, position - Vector2(0, 4), radius, damage, owner_body)
	if art == "bale":
		RunFx.scrap(position, ["bit_steel", "bit_red", "wheel"], 12, 4.0)
	queue_free()


func _draw() -> void:
	var middle_ := Vector2(0, -size.y / 2)
	if turns:
		RunArt.along(self, art, 0, middle_, vel)
	else:
		RunArt.draw(self, art, age / spin % RunArt.count(art), middle_ if art != "bale" else Vector2.ZERO)
