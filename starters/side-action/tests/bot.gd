class_name GameBot
extends RefCounted
## Plays the room with the buttons of a player: runs from mark to mark (the digits in GameData.ROOM), jumps when something is in the way or the mark is
## higher, dashes over what a jump does not reach, kicks off walls, and cuts foes until they are gone.
##   room.hero.control = GameBot.new(room).think

var room: GameRoom
var marks: Array[Vector2] = []
var at: int = 0                        # the mark it goes to
var seen: Dictionary = {}              # states and moves of the hero so far -> the first step
var steps: int = 0
var _jumped: int = 0                   # steps since the last press


func _init(of: GameRoom) -> void:
	room = of
	for n in range(1, 10):
		if room.map.spawns.has(str(n)):
			marks.append(room.map.spawn(str(n)))
	marks.append(room.goal)


func think() -> int:
	var hero := room.hero
	steps += 1
	for what: String in [hero.st, hero.attack.name if hero.attack != null else hero.st]:
		if not seen.has(what):
			seen[what] = steps
	var foe := _foe_near()
	if foe != null:
		return _fight(hero, foe)
	while at < marks.size() - 1 and hero.on_floor and absf(marks[at].x - hero.position.x) < 8.0 and absf(marks[at].y - hero.position.y) < 4.0:
		at += 1
	while at > 0 and hero.on_floor and hero.position.y - maxf(marks[at].y, marks[at - 1].y) > 24.0:      # it fell down: back to where the way goes up
		at -= 1
	var way := marks[at] - hero.position
	var side := signi(roundi(way.x / 4.0))
	var bits := ActInput.RIGHT if side > 0 else (ActInput.LEFT if side < 0 else 0)
	_jumped += 1
	if hero.on_floor:
		var blocked := side != 0 and hero.wall_near(side, 6)
		var gap := side != 0 and not hero.ground_ahead(side, 6) and way.y < 8.0
		if _jumped > 8 and (blocked or gap or (way.y < -8.0 and absf(way.x) < 44.0)):
			_jumped = 0
	elif hero.st == "wall" or (hero.vel.y > 0.0 and way.y < -12.0 and absf(way.x) < 60.0 and hero.wall_near(hero.facing, 2)):
		if _jumped > 8:
			_jumped = 0
	elif hero.vel.y > 0.5 and way.y < 4.0 and absf(way.x) > 40.0 and hero.air_dashes > 0:
		return bits | ActInput.DASH
	return bits | (ActInput.JUMP if _jumped < 24 and (_jumped < 2 or hero.vel.y < 0.0) else 0)


## The foe to fight now. Below an edge it first climbs up, whoever stands there.
func _foe_near() -> GameFoe:
	var me := room.hero
	for f: Variant in room.foes:
		if is_instance_valid(f) and f.st != "dead":
			var way: Vector2 = f.position - me.position
			if absf(way.x) < 60.0 and absf(way.y) < (70.0 if f.st == "fly" else 24.0) and (me.on_floor or way.y > -4.0 or f.st == "fly"):
				return f
	return null


## Close in and cut; when a cut throws it up, then after it. Steps back in time when it warns and no cut is on its way.
func _fight(hero: GameHero, foe: GameFoe) -> int:
	var dx := foe.position.x - hero.position.x
	var side := ActInput.RIGHT if dx > 0.0 else ActInput.LEFT
	if foe.st == "warn" and foe.t > 14 and hero.st == "stand" and absf(dx) < 40.0:
		return ActInput.LEFT + ActInput.RIGHT - side
	if foe.st == "fly" and hero.on_floor and hero.connected and hero.st == "attack":
		return ActInput.JUMP
	if absf(dx) > 28.0 and hero.st != "attack":
		return side
	if hero.facing * dx < 0.0 and hero.st == "stand":
		return side
	return (ActInput.JUMP if hero.vel.y < 0.0 and hero.st == "air" else 0) | (ActInput.ATTACK if steps % 6 < 2 else 0)
