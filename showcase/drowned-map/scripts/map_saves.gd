class_name MapSaves
extends RefCounted
## Where he is, beside what kit tale keeps: the place in the room, which way he looks, how late it is. All of it goes into the same three slots.
##   MapSaves.keep(tale, hero.position, hero.facing, place.hour)       now and then, at doors, beats and lamps
##   MapSaves.place(tale) -> {"x": 1220.0, "facing": 1} or {}          {}: he comes in at the door
##   MapSaves.hour(tale, 12.6)                                          the hour of the tale; it never goes back

static func keep(tale: TalGame, at: Vector2, facing: int, hour_: float, quiet: bool = true) -> bool:
	if tale.now.room == "":
		return false
	tale.now["x"] = roundf(at.x)
	tale.now["facing"] = facing
	tale.now["hour"] = snappedf(hour_, 0.001)
	return tale.slots.save(tale.slots.slot, quiet)


static func place(tale: TalGame) -> Dictionary:
	return {"x": float(tale.now.x), "facing": int(tale.now.get("facing", 1))} if tale.now.has("x") else {}


## Through a door: the old place means nothing there.
static func forget_place(tale: TalGame) -> void:
	tale.now.erase("x")
	tale.now.erase("facing")


static func hour(tale: TalGame, least: float) -> float:
	return maxf(float(tale.now.get("hour", 0.0)), least)


## The first slot that is free; 0 if there is none.
static func free_slot(tale: TalGame) -> int:
	for n in range(1, TalSlots.COUNT + 1):
		if tale.slots.look(n).is == "empty":
			return n
	return 0
