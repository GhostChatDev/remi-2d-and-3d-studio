class_name ActWorld
extends RefCounted
## What is solid, for every actor of the action kit: blocks (ActSolid) sign in here.
## All questions are asked with whole pixels, so nothing sinks in, jitters or slips through.
## Actors and blocks live under parents that stand at 0,0.

const EVERYWHERE: Rect2i = Rect2i(-1000000, -1000000, 2000000, 2000000)

static var solids: Array[ActSolid] = []
static var actors: Array[ActBody] = []
static var hero: ActBody = null          # whom foes look for


static func solid(r: Rect2i) -> bool:
	for s in solids:
		if s.on and not s.one_way and s.rect().intersects(r):
			return true
	return false


## A one-way top exactly under the feet line y, somewhere between x0 and x1 (x1 not included).
static func one_way(y: int, x0: int, x1: int) -> bool:
	for s in solids:
		if s.on and s.one_way:
			var r := s.rect()
			if r.position.y == y and r.position.x < x1 and r.end.x > x0:
				return true
	return false


## A blow or a shot breaks weak walls. Returns how many blocks were touched.
static func strike_walls(r: Rect2i, damage: int) -> int:
	var n := 0
	for s in solids:
		if s.on and s.hp > 0 and s.rect().intersects(r):
			s.strike(damage)
			n += 1
	return n
