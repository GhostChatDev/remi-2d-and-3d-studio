class_name WarBot
extends RefCounted
## A player made of rules. It looks at the game and presses the same actions as a hand: it never moves the hero itself.
## Walks along the baked ways, fights what wakes up, rolls or parries when a blow is about to land, drinks when hurt.

var tree: SceneTree
var g: WarGame
var care: float = 1.0                ## share of the blows it answers; the rest it does not see coming
var log: bool = false
var steps: int = 0
var worst_buried: int = 0            ## steps the camera was inside a wall
var hidden: int = 0                  ## steps nothing of her could be seen
var hidden_run: int = 0
var hidden_most: int = 0             ## the longest time without a sight of her
var fights: int = 0
var _rng := RandomNumberGenerator.new()
var _seen: Dictionary = {}           ## attack already judged
var _leave: Dictionary = {}          ## foe -> until this step she lets it be: it stands behind bars or out of reach
var _down: Dictionary[String, int] = {}


func _init(a_tree: SceneTree, a_game: WarGame) -> void:
	tree = a_tree
	g = a_game
	_rng.seed = 11


## One physics step, with the taps let go after two.
func step() -> void:
	await tree.physics_frame
	steps += 1
	for a: String in _down.keys():
		_down[a] -= 1
		if _down[a] <= 0:
			Input.action_release(a)
			_down.erase(a)
	if g.mode == WarGame.Mode.PLAY and g.rest_left == 0:
		hidden_run = hidden_run + 1 if g.camera.hides(g.hero) else 0
		hidden += signi(hidden_run)
		hidden_most = maxi(hidden_most, hidden_run)
		if log and hidden_run == 5:
			note("nothing to be seen of her from %s" % g.camera.eye.global_position)
	if steps % 7 == 0 and g.mode == WarGame.Mode.PLAY and g.camera.buried():
		worst_buried += 1
		if log and worst_buried % 10 == 1:
			note("camera %s in a wall" % g.camera.eye.global_position)


func wait(n: int) -> void:
	for i in n:
		await step()


func tap(a: String, n: int = 2) -> void:
	if not _down.has(a):
		Input.action_press(a)
		_down[a] = n


func let_go() -> void:
	for a: String in ["war_up", "war_down", "war_left", "war_right", "war_jump", "war_roll"]:
		Input.action_release(a)


## Pushes the stick towards a way in the world.
func lean(way: Vector3, much: float = 1.0) -> void:
	way.y = 0.0
	way = way.normalized() * much if way.length() > 0.01 else Vector3.ZERO
	var s: Vector3 = way.rotated(Vector3.UP, -g.camera.yaw)
	for pair: Array in [["war_right", s.x], ["war_left", -s.x], ["war_down", s.z], ["war_up", -s.z]]:
		if pair[1] > 0.02:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func at() -> Vector3:
	return g.hero.global_position


func alive() -> bool:
	return g.mode == WarGame.Mode.PLAY and not g.hero.dead()


func far(to: Vector3) -> float:
	return Vector2(to.x - at().x, to.z - at().z).length()


func note(text: String) -> void:
	if log:
		print("%5d %s  hp %d  at (%.1f, %.1f, %.1f) %s" % [steps, text, g.hero.hp, at().x, at().y, at().z, g.hero.st])


## Straight at a point, over edges if `jump`. True if it got there.
func straight(to: Vector3, near: float = 0.5, most: int = 300, jump: bool = false) -> bool:
	for i in most:
		if far(to) < near and (g.hero.is_on_floor() or not jump):
			let_go()
			return true
		lean(to - at())
		if jump and g.hero.st == "free" and g.hero.is_on_floor() and i % 20 == 8:
			tap("war_jump", 12)
		await step()
		if not alive():
			break
	let_go()
	return false


## Along the ways of the map, with fights on the road.
func go(to: Vector3, near: float = 0.8, most: int = 2400, fight_too: bool = true) -> bool:
	var way: PackedVector3Array = []
	var n: int = 0
	var last: Vector3 = at()
	var top: float = at().y
	for i in most:
		if at().y < minf(top, to.y) - 10.0:
			break                        # fell into the deep: the route must find a new way up
		if fight_too and _danger() != null:
			let_go()
			await fight()
			way = []
		if not alive():
			let_go()
			return false
		if far(to) < near and absf(to.y - at().y) < 2.0:
			let_go()
			return true
		if way.is_empty() or i % 90 == 0:
			way = NavigationServer3D.map_get_path(g.world.walk.get_navigation_map(), at(), to, true)
			n = 0
		while n < way.size() and far(way[n]) < 0.45:
			n += 1
		lean((way[n] if n < way.size() else to) - at())
		if i % 40 == 39:
			if last.distance_to(at()) < 0.5 and g.hero.st == "free":
				tap("war_jump", 12)
				lean((to - at()).rotated(Vector3.UP, _rng.randf_range(-1.2, 1.2)))
				await wait(16)
			last = at()
		await step()
	let_go()
	note("did not get to %s" % to)
	return false


func _danger() -> WarFoe:
	var best: WarFoe = null
	for f: WarActor in g.fight.foes:
		var w := f as WarFoe
		if int(_leave.get(w.get_instance_id(), 0)) > steps:
			continue
		if w.dead() or not w.fights() or w.st == "beaten" or absf(w.global_position.y - at().y) > 3.0:
			continue
		if w.global_position.distance_to(at()) < 14.0 and (best == null or far(w.global_position) < far(best.global_position)):
			best = w
	return best


## Fights until nobody near is awake.
func fight(most: int = 7200) -> void:
	fights += 1
	var quiet: int = 0
	var lost: int = 0
	var away: int = 0                    # steps in which the foe was never near enough for a blow
	for i in most:
		if not alive():
			break
		var foe: WarFoe = _danger()
		if foe == null:
			quiet += 1
			lean(Vector3.ZERO)
			if quiet > 12:
				break
			await step()
			continue
		quiet = 0
		away = away + 1 if far(foe.global_position) > 3.4 else 0
		if away > 480:
			_leave[foe.get_instance_id()] = steps + 1800
			note("lets the %s at %s be" % [foe.kind, foe.global_position])
			away = 0
			continue
		if g.hero.lock != foe and i % 24 == 0:
			tap("war_lock") if g.hero.lock == null or i % 72 == 0 else null
		if not _answer():
			_strike(foe)
		var before: Vector3 = at()
		await step()
		lost = lost + 1 if is_instance_valid(foe) and before.distance_to(at()) < 0.01 and far(foe.global_position) > 3.4 and g.hero.st == "free" else 0
		if lost > 60:
			tap("war_jump", 12)
			lost = 0
	let_go()
	if g.hero.lock != null and alive():
		tap("war_lock")
	await wait(3)


## Looks for a blow that is about to land and rolls or parries. True = busy with that.
func _answer() -> bool:
	var h: WarHero = g.hero
	if h.st in ["roll", "parry", "hurt", "down"]:
		return true
	for f: WarActor in g.fight.foes:
		if f.st != "attack" or f.dead():
			continue
		var left: int = int(f.attack.startup) - f.t
		var reach: float = float(f.attack.reach) + float(f.attack.get("step", 0.0)) + h.radius + 0.5
		if left < 0 or left > 9 or far(f.global_position) > maxf(reach, float(f.attack.get("ring", 0.0)) + 0.4):
			continue
		var key: String = "%d %s" % [f.get_instance_id(), str(f.attack.clip) + str(g.fight.steps - f.t)]
		if not _seen.has(key):
			_seen[key] = _rng.randf() < care
		if not _seen[key] or h.st not in ["free", "attack"]:
			continue
		if not f.attack.get("ring", 0.0) > 0.0 and not f.attack.has("leap") and h.stamina > 10.0 and h.st == "free":
			lean(Vector3.ZERO)
			if left <= 7:
				tap("war_parry")
			return true
		if left <= 5 and not h.tired:
			lean((at() - f.global_position).cross(Vector3.UP) + (at() - f.global_position) * 0.6)
			tap("war_roll")
			return true
	for s: WarShots.Shot in g.shots.shots:
		var d: float = s.at.distance_to(at() + Vector3(0, 1.0 if s.kind == "bolt" else 0.0, 0))
		if s.kind == "bolt" and not s.back and d < 1.9:
			tap("war_parry")
			return true
		if s.kind == "wave" and d < 2.6 and (at() - s.at).dot(s.way) > 0.0:
			lean(s.way.cross(Vector3.UP))
			tap("war_roll")
			return true
		if s.kind == "sky" and d < 2.4 and s.t > WarShots.SKY_WARN - 16:
			lean(at() - s.at + Vector3(0.1, 0, 0.1))
			tap("war_roll")
			return true
	return false


func _strike(foe: WarFoe) -> void:
	var h: WarHero = g.hero
	var d: float = far(foe.global_position) - foe.radius
	if h.hp < 45 and h.flasks > 0 and foe.st != "attack" and d > 1.5:
		lean(at() - foe.global_position, 0.5)
		tap("war_drink")
		return
	if d > 1.75:
		lean(foe.global_position - at())
		return
	lean(Vector3.ZERO)
	if h.stamina < 22.0 or h.tired:
		lean(at() - foe.global_position)
		return
	if foe.st == "attack" and int(foe.attack.startup) - foe.t < 22 and foe.t < int(foe.attack.startup) and foe.st != "open":
		return
	if h.st == "attack" and h.t < int(h.attack.startup):
		return
	if foe.st == "open" or (foe.kind == "bulwark" and foe.covers({"way": h.flat_to(foe.global_position)})):
		tap("war_heavy")
	else:
		tap("war_light")


## Up onto something in front: jump against it until the feet are higher.
func climb(way: Vector3, high: float, most: int = 260) -> bool:
	var from: float = at().y
	for i in most:
		if at().y > from + high and g.hero.st == "free" and g.hero.is_on_floor():
			let_go()
			return true
		lean(way)
		if g.hero.st == "free" and g.hero.is_on_floor() and i % 30 == 5:
			tap("war_jump", 14)
		await step()
	let_go()
	return false


func use(kind: String, id: String) -> bool:
	for i in 60:
		if g.near != null and g.near.kind == kind and (id == "" or g.near.id == id):
			lean(Vector3.ZERO)
			tap("war_use")
			await wait(4)
			return true
		var t: WarThings.Thing = g.things.get_thing(kind, id)
		if t == null:
			return false
		lean((t.body.global_position if t.body is RigidBody3D else t.at) - at(), 0.5)
		await step()
	let_go()
	return false


func rest(id: String) -> bool:
	if not await use("hearth", id):
		return false
	while g.rest_left > 0:
		await step()
	return g.save.hearth == id


## Glides to a point: runs, leaps, opens the sail.
func glide(to: Vector3, near: float, most: int = 900) -> bool:
	for i in most:
		lean(to - at())
		if g.hero.is_on_floor() and i > 20 and far(to) < near:
			break
		if g.hero.is_on_floor() and g.hero.st == "free" and i % 40 == 14:
			Input.action_press("war_jump")
		elif not g.hero.is_on_floor():
			Input.action_press("war_jump")
		elif i % 40 == 38:
			Input.action_release("war_jump")
		if far(to) < 0.4:
			Input.action_release("war_jump")
		await step()
		if not alive():
			break
	let_go()
	return far(to) < near and g.hero.is_on_floor()
