class_name RunBoss
extends ActBody
## A big one made of parts. Each part has its own box and health, breaks off by itself with a bang, and takes its attacks along;
## the core ends the fight. The order is always: move, warn (the player can see what comes), attack, recover (open).
## A boss says its attacks in ATTACKS: name -> {warn, active, recover, needs (part)}, and runs them in _attack_step().

signal part_broken(id: String)
signal died(boss: RunBoss)
signal wants(what: String)             # the stage should send something for the heroes

const REST: int = 34
const GIFT_EVERY: int = 780            # steps

var title: String = ""
var attacks: Dictionary = {}
var parts: Dictionary = {}             # id -> {hp, full, box, flash, on}
var core: String = "body"
var points: int = 10000
var st: String = "sleep"               # sleep, enter, move, warn, attack, recover, change, dead
var t: int = 0
var steps: int = 0
var rest_left: int = 60
var now: String = ""
var killer: Node = null
var angry: bool = false
var dice := RandomNumberGenerator.new()
var _turn: int = 0
var _done: Dictionary = {}


func _init() -> void:
	super()
	ghost = true
	dice.seed = 7
	z_index = 3


func add_part(id: String, hp: int, on: bool = true) -> void:
	var box_ := ActBox.make(self, ActBox.FOE, _take.bind(id))
	box_.on = on
	add_child(box_)
	parts[id] = {"hp": hp, "full": hp, "box": box_, "flash": 0}


func has(id: String) -> bool:
	return parts[id].hp > 0


func worn(id: String) -> float:
	return 1.0 - float(maxi(parts[id].hp, 0)) / parts[id].full


func health() -> float:
	return float(maxi(parts[core].hp, 0)) / parts[core].full


## Puts the box of a part round a place seen from the feet.
func box_at(id: String, at: Vector2, wide: Vector2i) -> void:
	(parts[id].box as ActBox).part = Rect2i(Vector2i(at.round()) - wide / 2, wide)


func open(id: String, value: bool) -> void:
	(parts[id].box as ActBox).on = value and has(id)


func _take(hit: Dictionary, id: String) -> String:
	if st in ["sleep", "enter", "dead"] or not has(id):
		return "miss"
	if is_instance_valid(hit.get("from")):
		killer = hit.from
	parts[id].hp -= int(hit.get("damage", 1))
	parts[id].flash = 4
	if has(id):
		return "hit"
	(parts[id].box as ActBox).on = false
	if id == core:
		go("dead")
		for other: String in parts:
			(parts[other].box as ActBox).on = false
		RunShots.here().clear(ActBox.FOE)
		died.emit(self)
	else:
		part_broken.emit(id)
		_part_gone(id)
	return "hit"


func go(to: String) -> void:
	st = to
	t = 0


func start() -> void:
	if st == "sleep":
		go("enter")


func target() -> RunHero:
	var best: RunHero = null
	for a in ActWorld.actors:
		var h := a as RunHero
		if h != null and h.st != "dead" and not h.chute and (best == null or absf(h.position.x - position.x) < absf(best.position.x - position.x)):
			best = h
	return best


func target_feet() -> Vector2:
	var h := target()
	return h.position if h != null else Vector2(ActWorld.view().get_center().x - 60, 160)


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	t += 1
	steps += 1
	rest_left = maxi(rest_left - 1, 0)
	for id: String in parts:
		parts[id].flash = maxi(parts[id].flash - 1, 0)
	if st not in ["sleep", "enter", "dead"] and steps % GIFT_EVERY == 200:
		wants.emit(["h", "g", "r", "s", "l", "f"][(steps / GIFT_EVERY) % 6])
	match st:
		"enter":
			if _enter_step():
				go("move")
		"move":
			_move_step()
			if rest_left <= 0 and target() != null:
				now = _choose()
				_done = {}
				if now != "":
					go("warn")
		"warn":
			_warn_step()
			if t >= int(attacks[now].warn):
				go("attack")
		"attack":
			_attack_step()
			if t >= int(attacks[now].active) and st == "attack":
				go("recover")
		"recover":
			_recover_step()
			if t >= int(attacks[now].recover) and st == "recover":
				rest_left = REST if not angry else REST / 2
				go("move")
		"change":
			if _change_step():
				go("move")
		"dead": _dead_step()
	_pose()
	queue_redraw()


## The next attack in its order that still has its part.
func _choose() -> String:
	var names: Array = _order()
	for i in names.size():
		var id: String = names[_turn % names.size()]
		_turn += 1
		if not attacks[id].has("needs") or has(attacks[id].needs):
			return id
	return ""


func strike(r: Rect2, kind: String = "blow") -> void:
	ActBox.strike(ActBox.FOE, Rect2i(r), {"damage": 1, "dir": 1 if target_feet().x > r.get_center().x else -1, "from": self, "kind": kind, "freeze": 4, "strength": 2}, _done)


func shoot(from: Vector2, v: Vector2, art: String = "orb", more: Dictionary = {}) -> void:
	RunShots.here().fire(ActBox.FOE, from, v, {"speed": v.length(), "size": 6 if art == "orb" else 9, "damage": 1, "art": art, "owner": self, "life": 300}.merged(more, true))


func tint(id: String) -> Color:
	if parts[id].flash > 1:
		return RunArt.WHITE_HOT
	return Color(1.0, 0.72, 0.66) if parts[id].hp > 0 and worn(id) > 0.7 and steps % 16 < 8 else Color.WHITE


# What each boss fills in.
func _order() -> Array: return attacks.keys()
func _enter_step() -> bool: return t > 60
func _move_step() -> void: pass
func _warn_step() -> void: pass
func _attack_step() -> void: pass
func _recover_step() -> void: pass
func _change_step() -> bool: return true
func _dead_step() -> void: pass
func _pose() -> void: pass
func _part_gone(_id: String) -> void: pass
