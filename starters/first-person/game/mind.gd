class_name GameMind
extends RefCounted
## What one of the others thinks. It only sees what stands before its eyes, hears shots and steps, needs a moment before it shoots, and is wrong at first. Numbers: GameData.MIND.

var me: GameSoldier
var site: String = "a"                     # where it goes this round, or what it guards
var post := Vector3.ZERO                   # its own place there
var foe: GameSoldier = null
var _way := PackedVector3Array()
var _to := Vector3.INF
var _sure: float = 0.0                     # seconds it has seen him
var _wait: float = 0.3
var _off := Vector2.ZERO
var _lost: float = 9.0                     # seconds since it saw anybody
var _last := Vector3.ZERO                  # where it saw or heard somebody
var _look: float = 0.0
var _burst: int = 0
var _pause: float = 0.0
var _side: float = 1.0
var _ask: int = 0
var _still: float = 0.0
var _was := Vector3.ZERO
var _peek: float = 0.0
var _dice := RandomNumberGenerator.new()


func _init(who: GameSoldier, seed_: int) -> void:
	me = who
	_dice.seed = seed_
	_ask = seed_


## A new round: where to, and which corner there.
func plan(site_: String) -> void:
	site = site_
	foe = null
	_lost = 9.0
	_way = PackedVector3Array()
	_to = Vector3.INF
	var near: Array = GameMain.town.cells[site]
	post = GameTown.middle(near[_dice.randi() % near.size()])
	_look = me.yaw


func hears(where: Vector3) -> void:
	if foe == null and me.alive():
		_last = where + Vector3(_dice.randf_range(-1.5, 1.5), 0, _dice.randf_range(-1.5, 1.5))
		_lost = 0.0


func think(delta: float) -> void:
	var w := me.want
	w.merge({"way": Vector2.ZERO, "jump": false, "crouch": false, "walk": false, "fire": false, "aim": false, "load": false, "use": false}, true)
	if not me.alive() or not GameMain.playing:
		return
	_ask += 1
	if _ask % 6 == 0:
		_see()
	_lost += delta
	_pause -= delta
	if foe != null:
		_fight(delta, w)
		return
	var has: Array = me.ammo.get(me.gun(), [1, 0])
	var g := me.facts()
	w.load = has[0] < g.mag * 0.5 and has[1] > 0 and _lost > 1.2
	_walk(_goal(w), delta, w)


## Where it wants to be now.
func _goal(w: Dictionary) -> Vector3:
	var c := GameMain.charge
	if me.side == "raider":
		if c.state == "set":
			return post if post.distance_to(c.place) < 9.0 else c.place + Vector3(2.4, 0, 0)
		if c.state == "lies":
			return c.place                                              # somebody must take it
		if me.charge:
			if GameTown.site(me.global_position) == site and me.global_position.distance_to(post) < 1.2:
				w.use = true
			return post
		return post
	if c.state == "set":
		if me.global_position.distance_to(c.place) < 1.5:
			w.use = true
			w.crouch = true
		return c.place
	if _lost < 5.0 and _last.distance_to(me.global_position) < 26.0 and me.side == "warden" and _dice.seed % 3 == 0:
		return _last                                                   # one in three goes to look
	return post


func _walk(to: Vector3, delta: float, w: Dictionary) -> void:
	if to.distance_to(_to) > 1.0:
		_to = to
		_way = GameMain.town.path(me.global_position, to)
	while _way.size() > 0 and (_way[0] - me.global_position).slide(Vector3.UP).length() < 0.55:
		_way.remove_at(0)
	var here := me.global_position
	var goal := here
	if _way.size() > 0:
		goal = _way[0]
	elif (to - here).slide(Vector3.UP).length() > 0.5:
		goal = to
	var way := (goal - here).slide(Vector3.UP)
	if way.length() > 0.3 and not w.use:
		way = way.normalized()
		for s: GameSoldier in GameMain.all:                             # nobody runs into the back of a mate
			var off := here - s.global_position
			if s != me and s.alive() and off.length() < 1.1:
				way += (off / maxf(off.length(), 0.1)).slide(Vector3.UP) * 0.7 + way.cross(Vector3.UP) * 0.3
		var local := Basis(Vector3.UP, -me.yaw) * way.normalized()
		w.way = Vector2(local.x, local.z)
		_still = _still + delta if here.distance_to(_was) < 0.6 * delta else 0.0
		if _still > 0.5:
			w.jump = true
			w.way = w.way.rotated(_side * 1.2)
			if _still > 1.0:
				_still = 0.0
				_side = -_side
				_to = Vector3.INF
	_was = here
	# it looks where somebody was, or where it goes; on its post it looks from one opening to the next
	if _lost < 3.0:
		_look = _yaw_to(_last)
	elif way.length() > 0.3 and (goal - here).length() > 0.6:
		_look = _yaw_to(_way[mini(1, _way.size() - 1)] if _way.size() > 0 else goal)
	else:
		_peek -= delta
		if _peek <= 0.0:
			_peek = _dice.randf_range(0.9, 2.2)
			_look = _open_way()
	_turn_to(_look, 0.0, delta, 0.55)


## Of twelve ways the one along which it sees farthest, with a little luck.
func _open_way() -> float:
	var best := me.yaw
	var most := 0.0
	for i in 12:
		var a := TAU * i / 12.0
		var ask := PhysicsRayQueryParameters3D.create(me.eye(), me.eye() + Basis(Vector3.UP, a) * Vector3.FORWARD * 40.0, 1)
		var hit := me.get_world_3d().direct_space_state.intersect_ray(ask)
		var far: float = (40.0 if hit.is_empty() else me.eye().distance_to(hit.position)) * _dice.randf_range(0.4, 1.0)
		if far > most:
			most = far
			best = a
	return best


func _yaw_to(at: Vector3) -> float:
	var way := at - me.global_position
	return atan2(-way.x, -way.z)


func _turn_to(yaw: float, pitch: float, delta: float, part: float) -> void:
	var most := deg_to_rad(GameData.MIND.turn) * delta * part
	me.yaw = wrapf(me.yaw + clampf(angle_difference(me.yaw, yaw) * minf(delta * 14.0, 1.0), -most, most), -PI, PI)
	me.pitch = clampf(me.pitch + clampf((pitch - me.pitch) * minf(delta * 14.0, 1.0), -most, most), -1.2, 1.2)


func _see() -> void:
	var best: GameSoldier = null
	var least := INF
	for s: GameSoldier in GameMain.all:
		if s.side == me.side or not s.alive():
			continue
		var way := s.eye() - me.eye()
		if way.length() > GameData.MIND.reach or way.length() > least:
			continue
		if way.angle_to(me.ahead()) > deg_to_rad(GameData.MIND.sees) and s != foe and way.length() > 2.5:
			continue
		if sees(s):
			least = way.length()
			best = s
	if best == null:
		if foe != null:
			_last = foe.global_position
			_lost = 0.0
		foe = null
		return
	if best != foe:
		foe = best
		_sure = 0.0
		var slow: float = GameData.MIND.easy if GameComfort.easy and me.side != GameMain.you.side else 1.0
		_wait = _dice.randf_range(GameData.MIND.wait[0], GameData.MIND.wait[1]) * slow
		_off = Vector2.from_angle(_dice.randf() * TAU) * GameData.MIND.off * slow * _dice.randf_range(0.5, 1.2)
		_burst = _dice.randi_range(GameData.MIND.burst[0], GameData.MIND.burst[1])
		GameMain.call_out(me, best.global_position)
	_last = best.global_position
	_lost = 0.0


func sees(s: GameSoldier) -> bool:
	for at: Vector3 in [s.eye(), s.global_position + Vector3(0, 0.9, 0)]:
		var ask := PhysicsRayQueryParameters3D.create(me.eye(), at, 1)
		if me.get_world_3d().direct_space_state.intersect_ray(ask).is_empty():
			return true
	return false


func _fight(delta: float, w: Dictionary) -> void:
	_sure += delta
	_off = _off.move_toward(Vector2.from_angle(_ask * 0.05 + me.get_index()) * GameData.MIND.least, delta * GameData.MIND.off / GameData.MIND.settle)
	var g := me.facts()
	var at := foe.global_position + Vector3(0, 1.22 if g.pellets > 1 or me.gun() == "heron" or _ask / 90 % 6 != 0 else 1.6, 0) - Vector3(0, foe._low * 0.42, 0)
	var way := at - me.eye()
	var far := way.length()
	var yaw := atan2(-way.x, -way.z) - deg_to_rad(_off.x) + deg_to_rad(me.kick.x * 0.6)
	var pitch := asin(clampf(way.y / far, -1.0, 1.0)) + deg_to_rad(_off.y * 0.5) - deg_to_rad(me.kick.y * 0.75)
	_turn_to(yaw, pitch, delta, 1.0)
	var has: Array = me.ammo.get(me.gun(), [1, 0])
	if me.slot != 2 and has[0] == 0:
		if me.slot == 0 and me.ammo[me.guns[1]][0] > 0 and far < 18.0:
			w.slot = 1                                                  # sooner than loading
		else:
			w.load = true
	var on := absf(angle_difference(me.yaw, yaw)) < 0.05 + 0.25 / far
	var stands: bool = Vector2(me.velocity.x, me.velocity.z).length() < g.speed * 0.36
	w.aim = far > 14.0 and g.zoom > 1.2
	if _pause <= 0.0 and on and _sure > _wait and (stands or far < 7.0 or g.run < 1.0):
		w.fire = g.auto or _ask % 2 == 0
		if me.run_of >= _burst and g.auto and far > 9.0:
			_pause = _dice.randf_range(0.18, 0.42)
			_burst = _dice.randi_range(GameData.MIND.burst[0], GameData.MIND.burst[1])
	elif _pause > 0.0 or g.pellets > 1 and far > 11.0:                  # between two bursts a step to the side; with short barrels nearer
		if _dice.randf() < delta * 2.0:
			_side = -_side
		w.way = Vector2(_side, -1.0 if g.pellets > 1 else 0.0)
	if _sure > 0.0 and me.side == "warden" and GameMain.charge.state == "set" and GameMain.charge.left < 9.0:
		_walk(GameMain.charge.place, delta, w)
