class_name WarThings
extends Node3D
## Everything on the island that can be used, opened, carried or thrown. Holds the state of doors, embers and stones and moves them
## once per step. The game asks near() what the use button would do here.

signal did(what: String, at: Vector3, more: Dictionary)

const USE_REACH: float = 1.9
const GATE_STEPS: int = 80
const THROW_SPEED: float = 13.0

class Thing:
	var kind: String
	var id: String
	var node: Node3D
	var at: Vector3
	var on: bool = false             ## gate open, bridge down, lever pulled, fire lit
	var x: float = 0.0               ## 0..1, how far it has moved
	var body: PhysicsBody3D
	var spin: Node3D
	var yaw: float = 0.0
	var wide: float = 1.0
	var high: float = 1.0
	var by: String = ""


var all: Array[Thing] = []
var hero: WarHero
var fight: WarFight
var world: WarWorld
var flying: Dictionary[RigidBody3D, int] = {}
var steps: int = 0
var _found := {}


func _new(kind: String, id: String, at: Vector3) -> Thing:
	var t := Thing.new()
	t.kind = kind
	t.id = id
	t.at = at
	t.node = Node3D.new()
	add_child(t.node)
	t.node.position = at
	all.append(t)
	return t


func get_thing(kind: String, id: String) -> Thing:
	for t: Thing in all:
		if t.kind == kind and t.id == id:
			return t
	return null


## Puts everything on the island. `state`: what the player has done so far (WarSave).
func build(state: WarSave) -> void:
	_found = {}
	for h: Array in WarSpots.HEARTHS:
		var t: Thing = _new("hearth", h[0], WarSpots.place(h[1]))
		t.yaw = deg_to_rad(h[2])
		WarShapes.draw_hearth(t)
		set_hearth(t, h[0] in state.lit)
	for e: Array in WarSpots.EMBERS:
		if not e[0] in state.embers:
			WarShapes.draw_gem(_new("ember", e[0], WarSpots.place(e[1])), Color(1.0, 0.62, 0.20), 0.34)
	for s: Array in WarSpots.SHARDS:
		if not s[0] in state.shards:
			WarShapes.draw_gem(_new("shard", s[0], WarSpots.place(s[1])), Color(0.45, 0.80, 1.0), 0.22)
	for g: Array in WarSpots.GATES:
		var t: Thing = _new("gate", g[0], WarSpots.place(g[1]))
		t.wide = g[2]
		t.high = g[3]
		t.yaw = deg_to_rad(g[4])
		t.by = g[5]
		WarShapes.draw_gate(t)
		_jump_to(t, g[0] in state.opened)
	for b: Array in WarSpots.BRIDGES:
		var t: Thing = _new("bridge", b[0], b[1])
		t.high = b[2]
		t.wide = b[3]
		WarShapes.draw_bridge(t)
		_jump_to(t, b[0] in state.opened)
	for l: Array in WarSpots.LEVERS:
		var t: Thing = _new("lever", l[0], WarSpots.place(l[1]))
		t.yaw = deg_to_rad(l[2])
		WarShapes.draw_lever(t)
		_jump_to(t, l[0] in state.opened)
	for p: Array in WarSpots.PLATES:
		var t: Thing = _new("plate", p[0], WarSpots.place(p[1]))
		t.wide = p[2]
		WarShapes.draw_plate(t)
		t.by = "stone" if p[0] in state.opened else ""
	for w: Array in WarSpots.WINDS:
		var t: Thing = _new("wind", "", w[0])
		t.wide = w[1]
		t.high = w[2]
		WarShapes.draw_wind(t)
	for l: Array in WarSpots.LOOSE:
		var t: Thing = _new(l[0], "", WarSpots.place(l[1]))
		WarShapes.draw_loose(t)
	for p: Array in WarSpots.PEOPLE:
		var t: Thing = _new("person", p[0], WarSpots.place(p[1]))
		t.yaw = deg_to_rad(p[2])
		t.by = p[3]
		var b := RigBody3.build(WarClips.looks()[p[0]])
		b.rotation.y = t.yaw
		t.node.add_child(b)
		t.spin = b


func set_hearth(t: Thing, lit: bool) -> void:
	t.on = lit
	t.spin.visible = lit


# ---------------------------------------------------------------- use

## What the use button does here: the nearest thing in front that can be used now. Null = nothing.
func near() -> Thing:
	var best: Thing = null
	var least: float = INF
	for t: Thing in all:
		if not usable(t):
			continue
		var at: Vector3 = t.body.global_position if t.body is RigidBody3D else t.at
		var to: Vector3 = at - hero.global_position
		if absf(to.y) > 1.9:
			continue
		to.y = 0.0
		var d: float = to.length()
		var reach: float = USE_REACH + (0.8 if t.kind in ["hearth", "person", "gate"] else 0.0)
		if d < reach and (d < 0.8 or hero.ahead().dot(to / d) > -0.2) and d < least:
			least = d
			best = t
	return best


func usable(t: Thing) -> bool:
	match t.kind:
		"hearth", "person": return true
		"lever": return not t.on
		"gate": return t.by == "embers" and not t.on
		"key", "jar": return hero.held == null and is_instance_valid(t.body)
	return false


func pick_up(t: Thing) -> void:
	var r: RigidBody3D = t.body
	hero.held = r
	r.freeze = true
	r.collision_layer = 0
	r.collision_mask = 0
	flying.erase(r)
	did.emit("lift", r.global_position, {})


func throw_it(put_down: bool) -> void:
	var r: RigidBody3D = hero.held
	hero.held = null
	r.global_position = hero.global_position + Vector3(0, 1.25, 0) + hero.ahead() * (0.85 if put_down else 0.6)
	r.collision_layer = WarWorld.LAYER_THING
	r.collision_mask = WarWorld.LAYER | WarWorld.LAYER_THING | WarWorld.LAYER_FOE | WarWorld.LAYER_HERO
	r.freeze = false
	r.add_collision_exception_with(hero)
	var heavy: float = 0.55 if r.mass > 20.0 else 1.0
	r.linear_velocity = hero.ahead() * 1.0 if put_down else hero.ahead() * THROW_SPEED * heavy + Vector3(0, 3.6, 0)
	if not put_down:
		var mark: WarActor = hero.lock if hero.lock != null else fight.pick(hero.global_position, hero.ahead(), 12.0, 25.0)
		if mark != null:
			r.linear_velocity = (hero.flat_to(mark.global_position).normalized() * THROW_SPEED * heavy) + Vector3(0, 2.6, 0)
		r.angular_velocity = Vector3(4, 1, 2)
		did.emit("toss", r.global_position, {})
	flying[r] = 0 if not put_down else -1


func open(id: String) -> void:
	for t: Thing in all:
		if t.id == id and t.kind in ["gate", "bridge", "lever"] and not t.on:
			t.on = true
			if t.kind != "lever":
				did.emit("open", t.at, {"id": id})


func _jump_to(t: Thing, on: bool) -> void:
	t.on = on
	t.x = 1.0 if on else 0.0
	_place(t)


# ---------------------------------------------------------------- once per step

func step() -> void:
	steps += 1
	hero.wind = 0.0
	for t: Thing in all:
		match t.kind:
			"gate", "bridge", "lever":
				var goal: float = 1.0 if t.on else 0.0
				if t.x != goal:
					t.x = move_toward(t.x, goal, 1.0 / (GATE_STEPS if t.kind != "lever" else 24))
					_place(t)
					if t.x == 1.0 and t.kind == "bridge":
						did.emit("bridge_down", t.at + Vector3(0, 0, t.high), {})
			"plate": _step_plate(t)
			"wind":
				var to: Vector3 = hero.global_position - t.at
				if Vector2(to.x, to.z).length() < t.wide and to.y > -0.5 and to.y < t.high:
					hero.wind = WarData.HERO.wind_up
			"ember", "shard":
				t.spin.rotation.y = steps * 0.03
				t.spin.position.y = sin(steps * 0.04) * 0.08
				if hero.global_position.distance_to(t.at) < 1.35 and not hero.dead() and not _found.has(t.id):
					_found[t.id] = true
					did.emit("found_" + t.kind, t.at + Vector3(0, 0.9, 0), {"id": t.id})
			"hearth":
				if t.on:
					t.spin.scale = Vector3(1.0 + 0.06 * sin(steps * 0.31), 1.0 + 0.12 * sin(steps * 0.23) + 0.06 * sin(steps * 0.57), 1.0)
			"person":
				if t.at.distance_to(hero.global_position) < 40.0:
					var look: float = t.yaw          # turns to her while they talk
					if hero.st == "talk" and t.at.distance_to(hero.global_position) < 5.0:
						look = WarActor.yaw_to(hero.global_position - t.at)
					t.spin.rotation.y = lerp_angle(t.spin.rotation.y, look, 0.12)
					(t.spin as RigBody3).pose(t.by, "loop", fmod(steps / 130.0, 1.0))
	for i in range(all.size() - 1, -1, -1):
		if all[i].kind in ["ember", "shard"] and _found.has(all[i].id):
			all[i].node.queue_free()
			all.remove_at(i)
	_carry()
	_fly()
	_push()


func _place(t: Thing) -> void:
	var x: float = t.x * t.x * (3.0 - 2.0 * t.x)
	if t.kind != "lever":
		world.open_way(t.id, t.x > 0.98)
	match t.kind:
		"gate": t.body.position.y = -(t.high + 0.4) * x if t.by != "embers" else (t.high - 0.2) * x
		"bridge": t.body.rotation.x = -deg_to_rad(86.0) * (1.0 - t.x * t.x)
		"lever": t.spin.rotation.x = lerpf(-0.6, 0.6, x)


## Pressed by weight. The key stone opens for good; a person only while she stands on it.
func _step_plate(t: Thing) -> void:
	var kg: float = 0.0
	for o: Thing in all:
		if o.kind in ["key", "crate", "jar"] and is_instance_valid(o.body) and o.body != hero.held and (o.body.global_position - t.at).length() < t.wide + 0.35:
			kg += (o.body as RigidBody3D).mass
	var gate: Thing = get_thing("gate", t.id)
	if kg >= 50.0 and t.by == "":
		t.by = "stone"
		did.emit("open", gate.at, {"id": t.id})
	if hero.global_position.distance_to(t.at) < t.wide and hero.is_on_floor():
		kg += 60.0
	var down: bool = kg >= 50.0 or t.by == "stone"
	if down != t.on:
		t.on = down
		gate.on = down
		did.emit("plate", t.at, {"down": down})
	t.spin.position.y = move_toward(t.spin.position.y, -0.12 if down else 0.0, 0.02)


func _carry() -> void:
	if hero.held != null:
		var r: RigidBody3D = hero.held
		r.global_transform = Transform3D(Basis(Vector3.UP, hero.yaw + hero.twist), hero.body.joint("hand_l").lerp(hero.body.joint("hand_r"), 0.5) + Vector3(0, 0.22, 0) + hero.ahead() * 0.12)


## A thrown thing hurts whom it meets; jars and crates break.
func _fly() -> void:
	for r: RigidBody3D in flying.keys():
		if not is_instance_valid(r):
			flying.erase(r)
			continue
		if flying[r] < 0:
			flying[r] -= 1
			if flying[r] < -20:
				r.remove_collision_exception_with(hero)
				flying.erase(r)
			continue
		flying[r] += 1
		var fast: float = r.linear_velocity.length()
		for f: WarActor in fight.foes:
			if not f.dead() and r.global_position.distance_to(f.global_position + Vector3(0, 1.0 * f.size, 0)) < f.radius + 0.65 and fast > 3.0:
				f.take({"damage": 16 if r.mass < 20.0 else 40, "poise": 30 if r.mass < 20.0 else 80, "knock": 5.0, "way": Vector3(r.linear_velocity.x, 0, r.linear_velocity.z).normalized(), "heavy": true})
				ActStep.freeze(5)
				did.emit("smash", r.global_position, {})
				r.linear_velocity *= -0.2
				if r.mass < 20.0:
					break_it(r)
				else:
					flying[r] = 200
				break
		if not is_instance_valid(r) or r.is_queued_for_deletion():
			continue
		if flying[r] > 3 and r.mass < 20.0 and fast < THROW_SPEED * 0.6:
			break_it(r)
		elif flying[r] > 90 or fast < 0.4:
			r.remove_collision_exception_with(hero)
			flying.erase(r)


func break_it(r: RigidBody3D) -> void:
	did.emit("break", r.global_position, {})
	flying.erase(r)
	for i in all.size():
		if all[i].body == r:
			all[i].node.queue_free()
			all.remove_at(i)
			return


## Her blade breaks crates and jars.
func blade(a: Dictionary) -> void:
	for t: Thing in all.duplicate():
		if t.kind in ["jar", "crate"] and is_instance_valid(t.body) and t.body != hero.held:
			var to: Vector3 = t.body.global_position - hero.global_position
			if absf(to.y) < 1.8 and Vector2(to.x, to.z).length() < float(a.reach) + 0.5 and rad_to_deg(hero.ahead().angle_to(Vector3(to.x, 0, to.z))) < float(a.arc) * 0.5:
				break_it(t.body)


## A character body does not push by itself: what she runs into gets a push that brings it to walking speed.
func _push() -> void:
	if hero.st != "free" or not hero.is_on_floor():
		return
	for i in hero.get_slide_collision_count():
		var c: KinematicCollision3D = hero.get_slide_collision(i)
		var r := c.get_collider() as RigidBody3D
		if r == null or r.freeze:
			continue
		var way: Vector3 = -c.get_normal()
		way.y = 0.0
		if way.length() < 0.7 or hero.wish.dot(way) < 0.3:
			continue
		way = way.normalized()
		if r.mass > 20.0:
			way = Vector3(signf(way.x), 0, 0) if absf(way.x) > absf(way.z) else Vector3(0, 0, signf(way.z))
		var missing: float = 1.9 - r.linear_velocity.dot(way)
		if missing > 0.0:
			r.apply_central_impulse(way * missing * r.mass * 0.45)
			if steps % 26 == 0 and r.mass > 20.0:
				did.emit("drag", r.global_position, {})
