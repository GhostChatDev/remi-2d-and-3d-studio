class_name CasBot
extends RefCounted
## Plays Lowcandle House with real key presses. It finds its way with CasReach (the same arcs that say what is possible),
## fights what stands in the way, rolls or steps back from warned blows, drinks when it is weak. It changes nothing in the game.

const KEYS: Dictionary = {1: KEY_LEFT, 2: KEY_RIGHT, 4: KEY_UP, 8: KEY_DOWN, 16: KEY_Z, 32: KEY_X, 64: KEY_V, 128: KEY_C, 256: KEY_F, 512: KEY_G, 1024: KEY_Q, 2048: KEY_ESCAPE, 4096: KEY_M, 8192: KEY_ENTER}
const FLASK: int = 1024

var game: CasGame
var which: String                       # feel: hunter or runner
var goals: Array = []                   # [room id, cell or sign, what]
var steps: int = 0
var falls: int = 0
var rooms_seen: Dictionary = {}
var tricks: int = 0                     # moves that landed elsewhere than expected
var moves: int = 0
var log: Array[String] = []
var unseen: Array[String] = []          # steps in which nobody could have seen the hero
var want_row: Callable = Callable()     # func(menu) -> int: which row to take
var _held: int = 0
var _reach: Dictionary = {}
var _edge: Dictionary = {}
var _edge_t: int = 0
var _edge_from: int = -1
var _stuck: int = 0
var _last_at := Vector2.ZERO
var _tap: bool = false
var _dodge: int = 0
var _dull: int = 0
var _used: int = 0
var _dull_of: int = 0


func _init(g: CasGame, feel: String) -> void:
	game = g
	which = feel


## Sends only what changed, as events of the keyboard.
func send(bits: int) -> void:
	for b: int in KEYS:
		if (bits & b) != (_held & b):
			var e := InputEventKey.new()
			e.physical_keycode = KEYS[b]
			e.keycode = KEYS[b]
			e.pressed = bits & b != 0
			Input.parse_input_event(e)
	_held = bits


func tap(b: int) -> int:
	_tap = not _tap
	return b if _tap else 0


## One step. Call it once for each physics step.
func step() -> void:
	steps += 1
	if game.play != null and game._fade == 0 and is_instance_valid(stage()):
		var why := blind()
		if why != "":
			unseen.append(why)
	send(_think())


func _think() -> int:
	if game._fade != 0:
		return 0
	if not game.lines.is_empty():
		return tap(ActInput.JUMP)
	if game.menu != null:
		if game.menu.age < 6:
			return 0
		var row: int = want_row.call(game.menu) if want_row.is_valid() else 0
		return tap(ActInput.JUMP if game.menu.i == row else (ActInput.DOWN if game.menu.i < row else ActInput.UP))
	if game.ending != null:
		return tap(ActInput.JUMP)
	if game.play == null:
		return 0
	return _play()


func hero() -> CasHero:
	return game.play.hero


func stage() -> CasStage:
	return game.play.stage


func room_id() -> String:
	return stage().room.id


func rooms() -> Dictionary:
	return game.play.t.plan.rooms if which == "runner" else game.play.h.rooms


func grid() -> Dictionary:
	return game.play.t.plan.grid if which == "runner" else game.play.h.grid


func skills() -> int:
	var n := 0
	if which == "hunter":
		for a: String in game.play.h.d.abilities:
			n |= CasReach.SKILLS[a]
	return n


func reach_of(id: String) -> CasReach:
	var key := "%s%d" % [id, rooms()[id].get_instance_id()]
	if not _reach.has(key):
		_reach[key] = CasReach.new(rooms()[id], which)
	return _reach[key]


func cell_of(at: Vector2) -> int:
	var r := reach_of(room_id())
	var c := Vector2i(clampi(floori(at.x / 16.0), 0, r.cols - 1), floori((at.y - 1) / 16.0))
	if r._node(c.x, c.y):
		return r.index(c)
	for d: int in [-1, 1]:
		if r._node(c.x + d, c.y):
			return r.index(c + Vector2i(d, 0))
	return -1


func _play() -> int:
	var h := hero()
	rooms_seen[room_id()] = true
	if h.st in ["dead", "hurt"]:
		_edge = {}
		return 0
	if h.hp < h.feel.max_hp * 0.42 and _flasks() > 0 and steps % 8 < 2:
		return FLASK
	if _edge.is_empty() or _edge.move in ["walk", "step_off"]:
		var f := _fight()
		if f >= 0:
			_edge = {}
			return f
	return _go()


func _flasks() -> int:
	return game.play.t.flasks if which == "runner" else int(game.play.h.d.flasks)


## What is wrong with the picture right now, or "". A room can be played by a bot that no human could see, so ask the view:
## it must look through the camera of this room, stand where that camera stands, and have the hero in it.
func blind() -> String:
	var small := game.view.small
	var cam := stage().camera
	if small.get_camera_2d() != cam:
		return "%s: the view looks through %s" % [room_id(), small.get_camera_2d()]
	var seen := small.canvas_transform * hero().middle()
	if not Rect2(-8, -8, 336, 196).has_point(seen):
		return "%s: the hero is at %s of the picture" % [room_id(), seen.round()]
	return ""


# ---- fighting

func _near() -> ActFoe:
	var best: ActFoe = null
	var h := hero()
	for n in stage().actors.get_children():
		var f := n as ActFoe
		if f == null or f.st == "dead" or (f is ActBoss and f.st == "sleep") or not f.on_picture():
			continue
		if best == null or f.position.distance_to(h.position) < best.position.distance_to(h.position):
			best = f
	return best


func _fight() -> int:
	var h := hero()
	var f := _near()
	if f != null:                                      # nothing gained for four seconds: walk on
		var left := f.hp + f.get_instance_id() * 1000
		_dull = 0 if left != _dull_of else _dull + 1
		_dull_of = left
		if _dull > 240 and not f is ActBoss:
			if _dull > 420:
				_dull = 0
			return -1
	if _dodge > 0:
		_dodge -= 1
		return 0
	if f == null:
		return -1
	var d := f.middle() - h.middle()
	var side := ActInput.RIGHT if d.x > 0 else ActInput.LEFT
	var away := ActInput.LEFT if d.x > 0 else ActInput.RIGHT
	var gap := absf(d.x) - f.size.x * 0.5 - 6.0
	var boss_ := f is ActBoss
	# What comes: a blow that is about to fall, or a shot.
	var danger := (f.st == "warn" and f.t >= int(f.pattern.get("warn", 24)) - 5 or f.st == "attack" and f.t < 3) and gap < (34 if which == "hunter" else 46) and absf(d.y) < 60
	if f.st == "attack" and gap < 34 and signf(f.vel.x) == -signf(d.x) and absf(f.vel.x) > 1.0 and absf(d.y) < 40:
		danger = true                                 # it comes running
	for s in ActShots.current.list:
		if s.team == ActBox.FOE and (s.at + s.v * (13.0 if which == "hunter" else 9.0)).distance_to(h.middle()) < 20.0:
			danger = true
			if which == "hunter" and h.on_floor and h.st == "stand" and not s.v.y > 1.0:      # over an arrow
				_dodge = 14
				return ActInput.JUMP
	if boss_ and h.st == "backdash":                      # let it carry you out of reach
		return 0
	if boss_ and which == "hunter" and h.on_floor and h.st in ["stand", "attack"]:      # what a lord shows, and the answer to it
		var type: String = f.pattern.get("type", "")
		var left := int(f.pattern.get("warn", 24)) - f.t if f.st == "warn" else 0
		var back := f.t - int(f.pattern.get("steps", 24))       # steps since it stands there again; the blow falls at 14
		if type == "blink" and f.st == "attack" and back < 2:
			return side if back >= 0 and h.facing != (1 if d.x > 0 else -1) else 0      # no cut at thin air, then turn to it
		if type == "blink" and f.st == "attack" or type == "strike" and f.st == "warn" and left <= 10 and gap < 74.0:
			danger = true
		elif type == "strike" and f.st == "warn" and left <= 20 and gap < 74.0:
			return 0                                  # a cut begun now would not be over in time
		elif type == "charge" and f.st == "attack" and gap < 56.0 and h.st == "stand":
			_dodge = 14
			return ActInput.JUMP | side
	if danger and h.on_floor and h.dash_rest == 0 and h.can("dash"):
		_dodge = 2
		return ActInput.DASH | (0 if which == "hunter" else (side if gap < 60 or h.position.x < 60 or h.position.x > stage().room.size.x * 320 - 60 else away))
	var boss := f is ActBoss
	var level := absf(f.position.y - h.position.y) < 26.0 or (f.flies() and d.y > -84.0 and d.y < 30.0)
	if not level or (gap > 130.0 and not boss):
		return -1
	var long := float(CasArms.reach(h.arms[h.hand])) - 10.0
	if gap < long:
		if h.facing != (1 if d.x > 0 else -1) and absf(d.x) > 4.0 and h.st == "stand":
			return side
		if d.y < -30.0 and h.on_floor:                # it hangs above: jump and cut
			return tap(ActInput.JUMP) | side
		return tap(ActInput.ATTACK) | (ActInput.DOWN if f.size.y < 22 and not f.flies() else 0)      # grubs and hounds: crouch and cut low
	if which == "runner" and gap < 110.0 and h.st == "stand" and _has_skill():
		return tap(ActInput.SPECIAL)
	if which == "hunter" and gap < 130.0 and h.st == "stand" and h_faces() and absf(d.y) < 24.0 and h.wax >= 4 and steps % 40 < 2:
		return ActInput.SHOOT
	if gap < 90 and (f.st == "attack" or f.st == "warn" and f.t > int(f.pattern.get("warn", 24)) - 14):
		return 0
	if h.st == "attack" or not h.on_floor:
		return 0
	var ahead := h.position + Vector2(20 if d.x > 0 else -20, 0)
	if not h.ground_ahead(1 if d.x > 0 else -1, 8) or ActWorld.spikes(Rect2i(Vector2i(ahead) - Vector2i(6, 12), Vector2i(12, 12))) or h.wall_near(1 if d.x > 0 else -1):
		return -1
	return side


func _has_skill() -> bool:
	return game.play.t.skills[0].get("id", "guard") != "guard" and game.play.t.rest[0] == 0 and h_faces()


func h_faces() -> bool:
	return hero().facing == (1 if _near().position.x > hero().position.x else -1)


# ---- walking

func _cell(goal: Array) -> int:
	var r := reach_of(goal[0])
	if goal[1] is int:
		return goal[1]
	return r.below((rooms()[goal[0]] as CasRooms.Room).find(goal[1])[0])


func _go() -> int:
	var h := hero()
	if not _edge.is_empty():
		return _on_edge()
	if h.st not in ["stand", "ladder", "crouch"]:
		return 0
	if goals.is_empty():
		return 0
	var here := cell_of(h.position)
	if here < 0:
		return ActInput.RIGHT if steps / 30 % 2 else ActInput.LEFT
	var goal: Array = goals[0]
	var target := _cell(goal) if goal[0] == room_id() else -1
	var way: Array = reach_of(room_id()).path(here, target, skills()) if target >= 0 else []
	if target == here:
		return _arrived(goal)
	if way.is_empty():
		var out := _door_to(here, goal)
		if out.is_empty():
			log.append("no way from %s to %s" % [room_id(), goal])
			goals.pop_front()
			return 0
		if out.cell == here:
			return ActInput.RIGHT if out.side > 0 else ActInput.LEFT
		way = reach_of(room_id()).path(here, out.cell, skills())
	_edge = way[0]
	_edge_t = 0
	_edge_from = here
	_stuck = 0
	return _on_edge()


## The first door on the shortest way (in rooms) to the goal.
func _door_to(here: int, goal: Array) -> Dictionary:
	var open: Array = [[room_id(), here, {}]]
	var seen := {"%s:%d" % [room_id(), here]: true}
	var sk := skills()
	while not open.is_empty():
		var now: Array = open.pop_front()
		var r: CasRooms.Room = rooms()[now[0]]
		var w := reach_of(now[0])
		var there := w.reach(now[1], sk)
		if now[0] == goal[0] and there.has(_cell(goal)) and not now[2].is_empty():
			return now[2]
		for side: int in [-1, 1]:
			for k: int in (r.left if side < 0 else r.right):
				var c := w.door(side, k)
				var to := CasRooms.behind(rooms(), grid(), r, side, k)
				if to.is_empty() or not there.has(c) or (which == "runner" and r.zone == "ante" and side > 0 and not game.play.t.key and not game.play.t.gone.has("lock")):
					continue
				var into := reach_of(to.id).door(-side, to.k)
				var key := "%s:%d" % [to.id, into]
				if not seen.has(key):
					seen[key] = true
					open.append([to.id, into, now[2] if not now[2].is_empty() else {"cell": c, "side": side}])
	return {}


func _arrived(goal: Array) -> int:
	var h := hero()
	var what: String = goal[2] if goal.size() > 2 else ""
	if what == "use":
		var spot := stage().near_spot()
		if not h.on_floor:                           # above the chair is not in the chair
			return 0
		if spot.is_empty():                          # used up, or not in the middle yet
			var back := _centre(_cell(goal))
			if back == 0:
				goals.pop_front()
			return back
		if spot.sign == "l" and game.play.h.d.met and game.play.h.untold() == 0:      # the librarian has heard it
			_used = 0                                # its presses are not for the chair
			goals.pop_front()
			return 0
		_used += 1
		if spot.sign == "s" and _used > 5:            # sat down
			_used = 0
			goals.pop_front()
			return 0
		return tap(ActInput.UP)
	if what.begins_with("walk"):
		return ActInput.RIGHT if what == "walk_right" else ActInput.LEFT
	if absf(h.position.x - (_cell(goal) % reach_of(goal[0]).cols * 16 + 8)) > 3.0:
		return _centre(_cell(goal))
	goals.pop_front()
	return 0


func _centre(cell: int) -> int:
	var x := cell % reach_of(room_id()).cols * 16 + 8
	var dx := x - hero().position.x
	return 0 if absf(dx) <= 2.0 else (ActInput.RIGHT if dx > 0 else ActInput.LEFT)


## Plays one move of the way: first to the middle of its cell, then the same buttons as in CasReach.
func _on_edge() -> int:
	var h := hero()
	var r := reach_of(room_id())
	var dir_bit: int = ActInput.RIGHT if _edge.dir > 0 else (ActInput.LEFT if _edge.dir < 0 else 0)
	_stuck += 1
	if _stuck > 200:
		_edge = {}
		tricks += 1
		return ActInput.JUMP
	var here := cell_of(h.position) if h.st in ["stand", "crouch", "ladder"] else -1
	match _edge.move:
		"walk":
			if here == _edge.to or (h.on_floor and here >= 0 and here != _edge_from):
				_edge = {}
				return dir_bit
			if _weak_ahead():
				return tap(ActInput.ATTACK)
			return dir_bit
		"step_off":
			if h.on_floor:
				if here >= 0 and here != _edge_from:
					_edge = {}
				return dir_bit
			return 0
		"climb":
			if here == _edge.to or h.st == "stand" and here >= 0 and here != _edge_from:
				_edge = {}
				return 0
			if h.st != "ladder" and absf(h.position.x - (_edge.to % r.cols * 16 + 8)) > 2.0:
				return _centre(_edge.to)
			return ActInput.DOWN if _edge.dir > 0 else ActInput.UP
		"slide":
			if here == _edge.to or (h.st == "stand" and _edge_t > 6 and h.can_stand() and here != _edge_from):
				_edge = {}
				return 0
			_edge_t += 1
			if h.st == "slide":
				return dir_bit
			return dir_bit if h.st == "stand" and _edge_t < 10 else (ActInput.DOWN | (ActInput.JUMP if _edge_t % 3 == 0 else 0) | dir_bit)
		"mist":
			_edge_t += 1
			if here == _edge.to or (h.st == "stand" and _edge_t > 20 and here != _edge_from and here >= 0):
				_edge = {}
				return 0
			var far: float = (_edge.to % r.cols * 16 + 8 - h.position.x) * _edge.dir
			return dir_bit | (ActInput.SPECIAL if far > 4.0 and _edge_t % 60 > 1 else 0)
	# A jump: stand still in the middle first.
	if _edge_t == 0 and (absf(h.position.x - (_edge_from % r.cols * 16 + 8)) > 2.5 or absf(h.vel.x) > 0.3 or h.st != "stand" or h.dash_rest > 0):
		if h.st not in ["stand", "crouch"]:
			_edge = {}
			return 0
		return 0 if absf(h.position.x - (_edge_from % r.cols * 16 + 8)) <= 2.5 else _centre(_edge_from)
	if _edge_t > 4 and h.on_floor and h.st == "stand":
		moves += 1
		if here != _edge.to and absi(here - _edge.to) != 1:
			tricks += 1
		_edge = {}
		return 0
	_edge_t += 1
	return CasReach.bits(_edge.move, _edge.dir, _edge_t - 1) | _cut_in_air()


## A cut on the way: it does not change the jump.
func _cut_in_air() -> int:
	var f := _near()
	if f == null or hero().st != "air" or steps % 6 > 0:
		return 0
	var d := f.middle() - hero().middle()
	return ActInput.ATTACK if absf(d.y) < 26.0 and d.x * hero().facing > -8.0 and absf(d.x) < 52.0 else 0


func _weak_ahead() -> bool:
	var h := hero()
	var b := h.box()
	return stage().map.first(Rect2i(b.position.x + (b.size.x if h.facing > 0 else -6), b.position.y, 6, b.size.y), ActMap.WEAK).x >= 0
