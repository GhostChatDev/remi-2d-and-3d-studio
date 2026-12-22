class_name RunParts
extends RefCounted
## The five parts of the stage as data. A column or row is a tile of 16 px; the floor is row 10; x of things in px.
##   ground [from column, to column, row]     plat [column, row, columns]     block [column, row, columns, rows]
##   lift [column, row, columns, px it moves, steps, wait]     press [x, bottom y at rest, px down, steps, wait]
##   things [x, what, options]: options row (the floor it stands on), act, gift, from, over
##   gates  {x of the camera, foes: [steps after the last, what, "L" / "R" / px in the picture, options]}, boss

const FLOOR: int = 10
const ROWS: int = 12
const TILE: int = 16
const CAR: int = 16                       # columns of a train car, then a gap of 2

const ALL: Array[Dictionary] = [
	{"id": "harbour", "title": "THE DROWNED HARBOUR", "place": "harbour", "music": "run_gun", "cols": 118, "water": 167,
		"ground": [[0, 21, 10], [27, 46, 10], [38, 46, 8], [59, 84, 10], [70, 76, 8], [92, 107, 10], [116, 117, 10]],
		"plat": [[23, 9, 3], [32, 7, 4], [48, 9, 3], [52, 8, 4], [57, 9, 1], [86, 9, 3], [90, 8, 1], [100, 7, 4], [109, 9, 3], [113, 9, 2]],
		"things": [[250, "soldier", {"act": "talk", "side": 1}], [274, "soldier", {"act": "talk"}], [330, "crate", {"gift": "h"}], [380, "diver", {"y": 170}],
			[470, "soldier", {}], [530, "soldier", {"row": 7, "post": true}], [556, "tuba", {"gift": "s"}], [640, "thrower", {"row": 8}], [700, "soldier", {"row": 8, "act": "laugh"}],
			[780, "diver", {"y": 170}], [850, "soldier", {"row": 8, "from": "hang"}], [900, "diver", {"y": 170}], [990, "soldier", {"act": "sit"}], [1012, "cook", {"act": "sit", "side": 1}], [1034, "soldier", {"act": "sit"}],
			[1070, "barrel", {}], [1100, "barrel", {}], [1090, "soldier", {"act": "talk", "side": 1}], [1146, "crate", {"gift": "g", "row": 8}], [1180, "officer", {"row": 8}], [1260, "trumpet", {"gift": "f"}],
			[1290, "guard", {}], [1420, "diver", {"y": 170}], [1500, "crate", {"gift": "r"}], [1524, "crate", {}], [1524, "crate", {"y": 136, "gift": "medal"}], [1640, "drum", {"gift": "h", "row": 7}]],
		"gates": [{"x": 560, "foes": [[0, "soldier", "R", {}], [40, "soldier", "L", {}], [30, "thrower", "R", {}], [70, "soldier", 200, {"from": "hang"}]]},
			{"x": 1568, "foes": [[0, "boat", "R", {"y": 172}], [80, "soldier", "L", {}], [200, "soldier", 90, {"from": "hang"}], [160, "soldier", 150, {"from": "hang"}]]}]},
	{"id": "train", "title": "ON THE ROOFS OF THE NIGHT TRAIN", "place": "ruins", "music": "fight_1", "cols": 140, "train": 7.0, "arms": 640,
		"cars": 7, "ground": [], "plat": [[24, 7, 5], [60, 7, 6], [98, 7, 5]],
		"things": [[280, "soldier", {"act": "climb", "side": 1}], [330, "crate", {"gift": "h"}], [352, "soldier", {}], [420, "thrower", {"row": 7}], [500, "soldier", {"act": "sit"}], [596, "guard", {}],
			[640, "trumpet", {"gift": "g"}], [700, "soldier", {"from": "hang"}], [740, "soldier", {"from": "hang"}], [820, "bomber", {}], [900, "barrel", {}], [930, "soldier", {"act": "talk", "side": 1}], [954, "soldier", {"act": "talk"}],
			[1010, "tuba", {"gift": "l", "row": 7}], [1100, "cook", {}], [1170, "cook", {}], [1240, "turret", {}], [1300, "crate", {"gift": "s"}], [1330, "guard", {}], [1380, "thrower", {}],
			[1500, "officer", {}], [1600, "drum", {"gift": "h", "row": 7}], [1640, "bomber", {}], [1720, "soldier", {"act": "climb", "side": 1}]],
		"gates": [{"x": 620, "foes": [[0, "gyro", "R", {"gift": "r"}]]}, {"x": 1220, "foes": [[0, "soldier", 60, {"from": "hang"}], [30, "soldier", 220, {"from": "hang"}], [40, "soldier", 140, {"from": "hang"}], [60, "guard", "R", {}], [30, "cook", "L", {}]]},
			{"x": 1800, "foes": [[0, "gyro", "R", {}], [120, "gyro", "L", {"gift": "g"}], [100, "soldier", 160, {"from": "hang"}]]}]},
	{"id": "yard", "title": "THE SCRAP YARD", "place": "desert", "music": "run_gun", "cols": 122,
		"ground": [[0, 121, 10], [30, 37, 9], [33, 37, 8], [62, 70, 8], [64, 68, 6]],
		"plat": [[42, 7, 5], [84, 7, 5]],
		"things": [[210, "walker", {}], [300, "soldier", {}], [340, "soldier", {"act": "talk", "side": 1}], [362, "soldier", {"act": "talk"}], [400, "sandbags", {}], [430, "soldier", {"post": true}], [560, "bomber", {"row": 8, "post": true}],
			[620, "crate", {}], [644, "crate", {"gift": "h"}], [632, "crate", {"y": 136, "gift": "g"}], [700, "tuba", {"gift": "r", "row": 7}], [760, "cook", {}], [790, "cook", {}], [820, "soldier", {}], [900, "barrel", {}], [920, "barrel", {}],
			[940, "thrower", {}], [1050, "turret", {"row": 6}], [1130, "guard", {}], [1160, "guard", {}], [1230, "crate", {"gift": "s"}], [1290, "drum", {"gift": "h"}], [1360, "trumpet", {"gift": "medal", "row": 7}],
			[1420, "soldier", {"act": "laugh"}], [1444, "soldier", {"act": "laugh"}], [1500, "crate", {"gift": "g"}], [1524, "crate", {"gift": "r"}]],
		"gates": [{"x": 480, "foes": [[0, "tank", "R", {"gift": "f"}], [160, "soldier", "L", {}], [120, "thrower", "R", {}]]},
			{"x": 1180, "foes": [[0, "tank", "R", {}], [60, "bomber", "R", {}], [140, "soldier", 100, {"from": "hang"}], [40, "soldier", 200, {"from": "hang"}]]},
			{"x": 1632, "boss": "crab", "foes": []}]},
	{"id": "works", "title": "INSIDE THE WALKING FACTORY", "place": "factory", "music": "fight_2", "cols": 126, "sway": 96,
		"ground": [[0, 24, 10], [16, 24, 9], [31, 44, 9], [50, 72, 10], [57, 63, 8], [80, 88, 9], [95, 125, 10]],
		"plat": [[10, 7, 4], [36, 6, 5], [66, 7, 4], [104, 7, 5]],
		"block": [[34, 0, 9, 2], [68, 0, 5, 2]],
		"lift": [[25, 8, 2, 0, -32, 100, 30], [28, 9, 2, 0, -48, 110, 30], [45, 9, 2, 32, 0, 100, 30], [73, 9, 3, 56, 0, 130, 30], [89, 9, 2, 0, -40, 100, 30], [92, 9, 2, 0, -40, 90, 40]],
		"press": [[948, 60, 68, 46, 84], [1040, 60, 100, 46, 104], [1540, 60, 100, 46, 70]],
		"things": [[230, "soldier", {"act": "sit"}], [190, "crate", {"gift": "h", "row": 7}], [320, "guard", {"row": 9}], [350, "soldier", {"row": 9}], [520, "cook", {"row": 9}], [560, "turret", {"y": 58, "stiff": true}], [610, "trumpet", {"gift": "f", "row": 6}], [660, "bomber", {"row": 9}],
			[840, "soldier", {"act": "talk", "side": 1}], [864, "soldier", {"act": "talk"}], [890, "barrel", {}], [950, "tuba", {"gift": "s", "row": 8}], [1122, "turret", {"y": 58, "stiff": true}], [1110, "drum", {"gift": "g", "row": 7}], [1130, "officer", {}],
			[1300, "guard", {"row": 9}], [1340, "thrower", {"row": 9}], [1370, "crate", {"gift": "l", "row": 9}], [1540, "crate", {"gift": "h"}], [1650, "cook", {}], [1690, "tuba", {"gift": "r", "row": 7}], [1710, "guard", {}]],
		"gates": [{"x": 800, "foes": [[0, "soldier", "R", {}], [30, "guard", "R", {}], [40, "soldier", "L", {}], [60, "bomber", "R", {}], [60, "cook", "L", {}]]},
			{"x": 1600, "foes": [[0, "cook", "R", {}], [20, "cook", "L", {}], [40, "guard", "R", {}], [40, "bomber", "R", {}], [80, "thrower", "L", {}], [30, "tank", "R", {"gift": "h"}]]}]},
	{"id": "head", "title": "THE HALL OF SILENCE", "place": "castle", "music": "run_gun", "cols": 74, "sway": 130,
		"ground": [[0, 20, 10], [24, 40, 10], [28, 34, 8], [44, 73, 10]],
		"plat": [[21, 8, 3], [41, 9, 3], [48, 7, 4]],
		"things": [[220, "crate", {"gift": "h"}], [250, "soldier", {}], [300, "soldier", {"act": "laugh"}], [380, "turret", {}], [500, "guard", {"row": 8}], [540, "bomber", {"row": 8}], [600, "trumpet", {"gift": "r"}], [720, "drum", {"gift": "g"}], [780, "tuba", {"gift": "h", "row": 7}],
			[800, "crate", {"gift": "s"}], [824, "crate", {"gift": "l"}]],
		"gates": [{"x": 330, "foes": [[0, "gyro", "R", {}], [60, "soldier", 80, {"from": "hang"}], [40, "soldier", 200, {"from": "hang"}], [100, "gyro", "L", {"gift": "g"}]]},
			{"x": 864, "boss": "hush", "foes": []}]}]


## The lines for ActMap.
static func lines(part: Dictionary) -> Array[String]:
	var rows: Array = []
	for y in ROWS:
		var row: Array = []
		row.resize(part.cols)
		row.fill(".")
		rows.append(row)
	var ground: Array = part.ground.duplicate()
	for i in int(part.get("cars", 0)):
		ground.append([i * (CAR + 2), i * (CAR + 2) + CAR - 1, FLOOR])
	if part.has("cars"):
		ground.append([int(part.cars) * (CAR + 2), part.cols - 1, FLOOR])
	for g: Array in ground:
		for x in range(g[0], g[1] + 1):
			for y in range(g[2], ROWS):
				rows[y][x] = "#"
	for b: Array in part.get("block", []):
		for x in range(b[0], b[0] + b[2]):
			for y in range(b[1], b[1] + b[3]):
				rows[y][x] = "#"
	for p: Array in part.get("plat", []):
		for x in range(p[0], p[0] + p[2]):
			rows[p[1]][x] = "-"
	rows[FLOOR - 1][3] = "P"
	var out: Array[String] = []
	for row: Array in rows:
		out.append("".join(row))
	return out


static func problems() -> Array[String]:
	var out: Array[String] = []
	for part in ALL:
		out.append_array(ActMap.problems(lines(part)).map(func(s: String) -> String: return "%s: %s" % [part.id, s]))
		var wide: int = part.cols * TILE
		for thing: Array in part.things:
			if thing[0] < 0 or thing[0] > wide:
				out.append("%s: %s stands outside at %d" % [part.id, thing[1], thing[0]])
			if not known(thing[1]):
				out.append("%s: nobody knows '%s'" % [part.id, thing[1]])
			elif not _stands(part, thing):
				out.append("%s: %s at %d hangs in the air" % [part.id, thing[1], thing[0]])
		var last := -1
		for gate: Dictionary in part.gates:
			if gate.x <= last or gate.x > wide - 320:
				out.append("%s: the gate at %d can not be reached in order" % [part.id, gate.x])
			last = gate.x
			for f: Array in gate.foes:
				if f[2] is String and f[2] == "R" and f[1] not in ["boat", "gyro"] and gate.x + 320 + 50 > wide:
					out.append("%s: %s would come from behind the end of the map" % [part.id, f[1]])
				if not (RunFoe.PEOPLE.has(f[1]) or RunMachine.MACHINES.has(f[1])):
					out.append("%s: no foe '%s'" % [part.id, f[1]])
	return out


## Has a thing firm ground under both feet? Who climbs must have a gap under him and the edge of a roof right beside him.
static func _stands(part: Dictionary, thing: Array) -> bool:
	var opts: Dictionary = thing[2]
	if opts.has("y") or opts.get("from", "") == "hang":
		return true
	var rows := lines(part)
	var floor_at := func(x: int) -> bool:
		return range(maxi(int(opts.get("row", 8)), 0), ROWS).any(func(y: int) -> bool: return rows[y][clampi(x / TILE, 0, int(part.cols) - 1)] in ["#", "-"])
	if opts.get("act", "") == "climb":
		var side: int = opts.get("side", -1)
		return not floor_at.call(thing[0] - 6) and not floor_at.call(thing[0] + 6) and floor_at.call(thing[0] + side * 9)
	return floor_at.call(thing[0] - 5) and floor_at.call(thing[0] + 5)


static func known(what: String) -> bool:
	return RunFoe.PEOPLE.has(what) or RunMachine.MACHINES.has(what) or RunBox.KINDS.has(what) or what in RunCaptive.KINDS or what == "walker"


static func captives() -> int:
	return ALL.reduce(func(n: int, p: Dictionary) -> int: return n + p.things.filter(func(t: Array) -> bool: return t[1] in RunCaptive.KINDS).size(), 0)
