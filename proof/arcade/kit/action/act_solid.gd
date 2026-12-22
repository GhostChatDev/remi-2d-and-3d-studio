class_name ActSolid
extends Node2D
## One solid block outside the map: a door, a crate, a moving platform. `position` is its top left corner.
##   ActSolid.make(Rect2i(100, 80, 48, 8), true).travel(Vector2i(64, 0), 120)   one-way platform that goes 64 px right in 120 steps and back

signal broken(block: ActSolid)

var size: Vector2i = Vector2i(16, 16)
var one_way: bool = false
var on: bool = true: set = _set_on     # false: a door that is open
var hp: int = 0                        # above 0: blows break it
var by: Vector2i = Vector2i.ZERO       # the way it travels, px
var steps: int = 0                     # steps for one way
var wait: int = 30                     # steps it rests at both ends
var clock: int = 0
var colour: Color = Color("#c08a52")
var _home: Vector2i


static func make(r: Rect2i, one_way_top: bool = false) -> ActSolid:
	var s := ActSolid.new()
	s.position = r.position
	s.size = r.size
	s.one_way = one_way_top
	return s


func travel(way: Vector2i, for_steps: int, rest_steps: int = 30) -> ActSolid:
	by = way
	steps = for_steps
	wait = rest_steps
	return self


func _init() -> void:
	process_physics_priority = -20   # moves before those who stand on it


func _enter_tree() -> void:
	ActWorld.solids.append(self)
	_home = Vector2i(position)


func _exit_tree() -> void:
	ActWorld.solids.erase(self)


func _set_on(value: bool) -> void:
	on = value
	visible = value


func rect() -> Rect2i:
	return Rect2i(Vector2i(position), size)


func _physics_process(_delta: float) -> void:
	if steps <= 0 or not on or not ActStep.running():
		return
	clock += 1
	var lap := clock % (2 * (steps + wait))
	var part := clampf(float(lap) / steps, 0.0, 1.0)
	if lap >= steps + wait:
		part = 1.0 - clampf(float(lap - steps - wait) / steps, 0.0, 1.0)
	part = part * part * (3.0 - 2.0 * part)   # soft start and stop
	shift(_home + Vector2i((Vector2(by) * part).round()) - rect().position)


## Moves by whole pixels, carries who stands on it and pushes who is in the way.
func shift(d: Vector2i) -> void:
	if d == Vector2i.ZERO:
		return
	var old := rect()
	var riders: Array[ActBody] = []
	for a in ActWorld.actors:
		var b := a.box()
		if not a.ghost and a.vel.y >= 0.0 and a.drop <= 0 and b.end.y == old.position.y and b.position.x < old.end.x and b.end.x > old.position.x:
			riders.append(a)
	on = false                       # it does not stop its own riders
	position += Vector2(d)
	var now := rect()
	for a in riders:
		a.pushed(d)
	if not one_way:
		for a in ActWorld.actors.duplicate():
			if a.ghost or a in riders or not a.box().intersects(old.merge(now)):
				continue
			var b: Rect2i = a.box()
			var out := Vector2i.ZERO
			if d.x != 0 and not old.intersects(b):
				out.x = now.end.x - b.position.x if d.x > 0 else now.position.x - b.end.x
			if d.y != 0 and out.x == 0:
				out.y = now.end.y - b.position.y if d.y > 0 else now.position.y - b.end.y
			if not a.pushed(out):
				a.squashed.emit()
	on = true


func strike(damage: int) -> void:
	hp -= damage
	if hp <= 0:
		on = false
		broken.emit(self)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, colour.darkened(0.35))
	draw_rect(Rect2(0, 0, size.x, mini(3, size.y)), colour)
	draw_rect(Rect2(0, 0, size.x, 1), colour.lightened(0.35))
