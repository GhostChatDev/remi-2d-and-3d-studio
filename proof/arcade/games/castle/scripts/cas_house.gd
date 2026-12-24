class_name CasHouse
extends RefCounted
## The first mode as rules without a picture: where you have been, what you carry, how strong you are, and what the
## librarian lent you. Everything that must survive is in `d`, so saving is writing `d` down.

const FILE: String = "res://games/castle/data/house.txt"
const HP: int = 40
const HP_LEVEL: int = 5
const LEVEL_MOST: int = 30
const LOAN_HARM: float = 1.2           # what an unpaid book costs you
const LOAN_FOES: int = 8               # when every room is known, so many beaten foes count as a room

const WAY: Array = [["h7", "doorman", "lord", "Meet the Doorman"], ["h10", "air_jump", "skill", "Look in the Cloakroom"], ["c5", "tallow", "lord", "Down to the Tallow Works"], ["c6", "slide", "skill", "Search the Low Drain"],
	["l7", "archivist", "lord", "Find the Archivist"], ["l8", "rise", "skill", "Climb to the Wind Shelf"], ["a7", "mist", "skill", "Find the Breath Room"], ["a10", "host", "lord", "Sit at the Host's Table"]]

static var _rooms: Dictionary = {}

var rooms: Dictionary = {}
var grid: Dictionary = {}
var d: Dictionary = fresh()
var news: Array[String] = []           # what the game should say, oldest first


static func fresh() -> Dictionary:
	return {"room": "h1", "level": 1, "exp": 0, "hp": HP, "wax": 10, "flasks": 2, "seen": [], "taken": [], "broken": [], "beaten": [], "abilities": [], "arms": ["blade"], "hold": "blade", "sub": "taper", "subs": ["taper"], "chair": "h1", "met": false,
		"gear": [], "coat": "", "charm": "", "names": [], "told": [], "loan": "", "due": 0, "owed": 0, "steps": 0, "kills": 0, "falls": 0, "ending": ""}


func _init() -> void:
	if _rooms.is_empty():
		_rooms = CasRooms.load_file(FILE)
	rooms = _rooms
	grid = CasRooms.cells(rooms)


func room() -> CasRooms.Room:
	return rooms[d.room]


func count(gift: String) -> int:
	return d.taken.filter(func(key: String) -> bool: return key.ends_with(":" + gift)).size()


func gear(key: String) -> float:
	var n := 0.0
	for id: String in [d.coat, d.charm]:
		n += float(CasThings.GEAR.get(id, {}).get(key, 0.0))
	return n


func hp_max() -> int:
	return HP + HP_LEVEL * (int(d.level) - 1) + 10 * count("heart")


func wax_max() -> int:
	return 20 + 6 * count("jar") + int(d.level) / 5 * 2


func flasks_max() -> int:
	return 2 + count("flask")


func power() -> float:
	return (1.0 + 0.09 * (int(d.level) - 1)) * (1.0 + gear("power"))


## What a blow of the hero does. `behind`: it comes from the back of the foe.
func harm_out(damage: int, behind: bool) -> int:
	return maxi(roundi(damage * power() * (1.25 + gear("behind") if behind else 1.0)), 1)


func harm_in(damage: int) -> int:
	var n := damage * (LOAN_HARM if d.loan != "" else 1.0)
	return maxi(roundi(n) - int(gear("guard")), 1)


## Foes of later parts are stronger: they grow with the bosses you have beaten.
func foe_health() -> float:
	return 1.0 + 0.22 * d.beaten.size() + (0.25 if room().zone == "attic" else 0.0)


func foe_harm() -> float:
	return 1.0 + 0.16 * d.beaten.size()


static func exp_for(level: int) -> int:
	return 18 + 9 * (level - 1) + 2 * (level - 1) * (level - 1)


## True when a level was reached.
func learn(points: int) -> bool:
	d.exp += roundi(points * (1.0 + gear("exp")))
	d.kills += 1
	if d.loan != "" and unseen() == 0:
		d.owed += 1
		if d.owed >= LOAN_FOES:
			d.owed = 0
			_pay()
	var up := false
	while int(d.level) < LEVEL_MOST and int(d.exp) >= exp_for(d.level):
		d.exp -= exp_for(d.level)
		d.level += 1
		d.hp = mini(d.hp + HP_LEVEL + 8, hp_max())
		up = true
	return up


## Goes into a room. New cells are written into the map; the first step into a room pays for the book you borrowed.
func enter(id: String) -> void:
	d.room = id
	if not visited(id):
		var r: CasRooms.Room = rooms[id]
		for y in r.size.y:
			for x in r.size.x:
				d.seen.append("%d,%d" % [r.at.x + x, r.at.y + y])
		if d.loan != "":
			_pay()


func visited(id: String) -> bool:
	var at: Vector2i = rooms[id].at
	return ("%d,%d" % [at.x, at.y]) in d.seen


func unseen() -> int:
	return grid.size() - d.seen.size()


func _pay() -> void:
	d.due -= 1
	if d.due <= 0:
		news.append("%s is yours now" % CasThings.of(d.loan).title)
		d.loan = ""


## One book at a time, and only what you do not have.
func borrow(i: int) -> bool:
	var s := CasThings.SHELF[i]
	if d.loan != "" or s.id in d.gear:
		return false
	d.gear.append(s.id)
	d.loan = s.id
	d.due = s.due
	d.owed = 0
	wear(s.id)
	return true


func wear(id: String) -> void:
	d[CasThings.GEAR[id].slot] = id
	d.hp = mini(d.hp, hp_max())


## What to do next on the way to the end: {"room", "text", "sign" of the place there}. The torn names are never told here: they are a secret.
func goal() -> Dictionary:
	for g: Array in WAY:
		if g[1] not in (d.beaten if g[2] == "lord" else d.abilities):
			return {"room": g[0], "text": g[3], "sign": "B" if g[2] == "lord" else "a"}
	return {}


## The abilities as bits of CasReach.
func skills() -> int:
	var out := 0
	for a: String in d.abilities:
		out |= int(CasReach.SKILLS[a])
	return out


## The things of a room that still lie there: [{"key", "id", "cell", "sort"}].
func things(r: CasRooms.Room) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var items := r.list("items")
	var cells := r.find("i")
	for i in cells.size():
		out.append({"key": "%s:%d:%s" % [r.id, i, items[i]], "id": items[i], "cell": cells[i], "sort": "item"})
	for cell in r.find("a"):
		out.append({"key": "%s:a:%s" % [r.id, r.list("ability")[0]], "id": r.list("ability")[0], "cell": cell, "sort": "ability"})
	for cell in r.find("u"):
		out.append({"key": "%s:u:%s" % [r.id, r.list("sub")[0]], "id": r.list("sub")[0], "cell": cell, "sort": "item"})
	for cell in r.find("n"):
		out.append({"key": "%s:n:%s" % [r.id, r.list("name")[0]], "id": r.list("name")[0], "cell": cell, "sort": "name"})
	return out.filter(func(t: Dictionary) -> bool: return t.key not in d.taken)


func take(thing: Dictionary) -> void:
	d.taken.append(thing.key)
	match thing.sort:
		"ability": d.abilities.append(thing.id)
		"name": d.names.append(int(thing.id) - 1)
		_:
			if CasArms.ALL.has(thing.id):
				d.arms.append(thing.id)
			elif CasThings.GEAR.has(thing.id):
				d.gear.append(thing.id)
				if d[CasThings.GEAR[thing.id].slot] == "":
					wear(thing.id)
			elif CasArms.THROWN.has(thing.id):
				d.subs.append(thing.id)
				d.sub = thing.id
			elif thing.id == "heart":
				d.hp = hp_max()
			elif thing.id == "flask":
				d.flasks = flasks_max()


func rest() -> void:
	d.hp = hp_max()
	d.wax = maxi(d.wax, wax_max() / 2)
	d.flasks = flasks_max()


## Names that were found and not yet given back to the guest book.
func untold() -> int:
	return d.names.filter(func(i: int) -> bool: return i not in d.told).size()


func tell() -> int:
	var n := untold()
	d.told = d.names.duplicate()
	return n


## Which end waits: the true one needs all three names in the guest book.
func ending() -> String:
	return "dawn" if d.told.size() >= CasThings.NAMES.size() else "chair"


## Rooms, things, abilities, names and lords together.
func percent() -> int:
	var all := grid.size()
	var have: int = d.seen.size() + d.taken.size() + d.beaten.size()
	for r: CasRooms.Room in rooms.values():
		all += r.find("i").size() + r.find("a").size() + r.find("n").size() + r.find("u").size() + (1 if r.opts.has("boss") else 0)
	return floori(100.0 * have / all)


func to_dict() -> Dictionary:
	return d.duplicate(true)


func from_dict(from: Dictionary) -> bool:
	var into := fresh()
	for key: String in into:
		if from.has(key):
			into[key] = from[key]
			if into[key] is float:
				into[key] = int(into[key])
	for key: String in ["names", "told"]:
		into[key] = into[key].map(func(v: Variant) -> int: return int(v))
	if not rooms.has(into.room) or not rooms.has(into.chair):
		return false
	d = into
	return true
