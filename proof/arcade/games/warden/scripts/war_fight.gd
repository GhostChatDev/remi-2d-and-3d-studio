class_name WarFight
extends RefCounted
## Who is in the fight, who may attack now (tokens), who sees whom. The foes ask here before they strike, so the hero is never
## hit from all sides at once and a group still looks dangerous.

var hero: WarActor
var foes: Array[WarActor] = []
var space: PhysicsDirectSpaceState3D
var steps: int = 0
var hot: bool = false                ## somebody has seen the hero
var gap: int = 0                     ## steps until the next attack may start
var tokens: Dictionary[WarActor, int] = {}      ## who has one, since when
var most: int = WarData.TOKENS
var camera: Camera3D
var most_seen: int = 0               ## most attackers at once so far, for the test


func others(who: WarActor) -> Array[WarActor]:
	if who.good:
		return foes
	return [hero] as Array[WarActor]


func sees(from: Vector3, to: Vector3) -> bool:
	if space == null:
		return true
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WarWorld.LAYER)).is_empty()


func step() -> void:
	steps += 1
	gap = maxi(gap - 1, 0)
	for who: WarActor in tokens.keys():
		# nobody sits on a token: 4 s to walk up and strike
		if not is_instance_valid(who) or who.dead() or (who.st != "attack" and steps - tokens[who] > 240):
			tokens.erase(who)
	var now: int = 0
	for f: WarActor in foes:
		now += 1 if f.st == "attack" else 0
	most_seen = maxi(most_seen, now)


## A foe wants to attack. Near ones in the picture come first; behind the hero's back only a warning sound tells.
func ask(who: WarActor) -> bool:
	if tokens.has(who):
		return true
	if gap > 0 or tokens.size() >= most or hero.dead() or hero.st in ["down", "talk", "rest"]:
		return false
	var d: float = who.flat_to(hero.global_position).length()
	if not in_picture(who.global_position + Vector3(0, 1, 0)) and d > 3.0:
		return false
	for f: WarActor in foes:
		if f != who and not tokens.has(f) and f.st == "ring" and f.flat_to(hero.global_position).length() < d - 1.5 and int(f.get("rest")) <= 0:
			return false
	tokens[who] = steps
	gap = WarData.TOKEN_GAP
	return true


func give_back(who: WarActor) -> void:
	tokens.erase(who)


func in_picture(at: Vector3) -> bool:
	return camera == null or not camera.is_inside_tree() or camera.is_position_in_frustum(at)


## Best foe for the blade's help or the lock: near and in front of `way`. Null = nobody.
func pick(from: Vector3, way: Vector3, reach: float, arc: float) -> WarActor:
	var best: WarActor = null
	var least: float = INF
	for f: WarActor in foes:
		if f.dead():
			continue
		var to: Vector3 = f.global_position - from
		if absf(to.y) > 4.0:
			continue
		to.y = 0.0
		var d: float = to.length()
		var off: float = rad_to_deg(way.angle_to(to)) if d > 0.05 else 0.0
		if d > reach + f.radius or off > arc:
			continue
		var cost: float = d + off * 0.045
		if cost < least and sees(from + Vector3(0, 1.2, 0), f.global_position + Vector3(0, 1.2, 0)):
			least = cost
			best = f
	return best
