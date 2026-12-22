class_name BlaTrials
extends RefCounted
## Ten small rooms that teach the blade and the legs. Each has one task, checked by BlaTrial from what really happened.
##   blows  these blows must land in this order without the counter breaking      hits  so many in one counter
##   air    so many while the foe is off the ground      many   one blow hits so many at once     cuts   so many shots cut
##   flag   reach the flag (letter F)                    `gold` seconds for the golden mark

const FLAT: Array[String] = [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#.....P............#",
	"####################",
	"####################",
]
const ALL: Array[Dictionary] = [
	{"id": "three", "name": "THREE CUTS", "line": "BLADE, BLADE, BLADE", "tip": "A PRESS WAITS FOR ITS MOMENT. DO NOT HURRY.", "task": "blows", "blows": ["slash_1", "slash_2", "slash_3"], "gold": 4.0, "look": "spires", "dummies": [11]},
	{"id": "lift", "name": "LIFT AND FOLLOW", "line": "UP + BLADE, THEN JUMP AND CUT IN THE AIR", "tip": "JUMP AS SOON AS THE RISING CUT LANDS.", "task": "air", "count": 5, "gold": 8.0, "look": "spires", "dummies": [11]},
	{"id": "great", "name": "THE GREAT SLASH", "line": "HOLD BLADE UNTIL SHE GLOWS, THEN LET GO", "tip": "YOU CAN RUN, JUMP AND DASH WHILE YOU HOLD.", "task": "many", "blow": "great", "count": 3, "gold": 5.0, "look": "foundry", "dummies": [11, 13, 15]},
	{"id": "speed", "name": "KEEP THE SPEED", "line": "DASH, THEN JUMP OUT OF THE DASH", "tip": "THE JUMP KEEPS THE SPEED UNTIL YOU LAND. ONE MORE DASH IS ALLOWED IN THE AIR.", "task": "flag", "gold": 7.0, "look": "dusk", "lines": [
		"##############################################",
		"#............................................#",
		"#............................................#",
		"#............................................#",
		"#............................................#",
		"#............................................#",
		"#............................................#",
		"#............................................#",
		"#............................................#",
		"#..P.....................................F...#",
		"##########.........######...........##########",
		"##########.........######...........##########"]},
	{"id": "shaft", "name": "CHIMNEY", "line": "JUMP AT A WALL, THEN JUMP AGAIN", "tip": "HOLD DASH WHILE YOU KICK FOR A LONG KICK.", "task": "flag", "gold": 8.0, "look": "foundry", "lines": [
		"####################",
		"#..................#",
		"#..................#",
		"#..............F...#",
		"#..........#########",
		"#..........#########",
		"######.....#########",
		"######.....#########",
		"######.....#########",
		"######.....#########",
		"######.....#########",
		"######.....#########",
		"######.....#########",
		"######.....#########",
		"######.....#########",
		"#..........#########",
		"#..........#########",
		"#..P.......#########",
		"####################",
		"####################"]},
	{"id": "rain", "name": "CUT THE RAIN", "line": "CUT EIGHT SHOTS OUT OF THE AIR", "tip": "EVERY BLOW CUTS SHOTS. FACE THEM.", "task": "cuts", "count": 8, "gold": 12.0, "look": "garden", "foes": [["marksman", 16]]},
	{"id": "anvil", "name": "ANVIL FALL", "line": "IN THE AIR: DOWN + BLADE", "tip": "IT BREAKS CRACKED STONE, FLOOR AFTER FLOOR.", "task": "flag", "gold": 6.0, "look": "spires", "skill": "anvil", "lines": [
		"####################",
		"#..................#",
		"#..................#",
		"#..................#",
		"#..P...............#",
		"#######%%%##########",
		"#######%%%##########",
		"#..................#",
		"#..................#",
		"#..................#",
		"##########%%%#######",
		"##########%%%#######",
		"#..................#",
		"#..................#",
		"#..................#",
		"#...............F..#",
		"####################",
		"####################"]},
	{"id": "gale", "name": "GALE STEP", "line": "IN THE AIR: UP + BLADE", "tip": "ONCE UNTIL YOU TOUCH FLOOR OR WALL. IT HITS THREE TIMES.", "task": "flag", "gold": 7.0, "look": "spires", "skill": "gale", "lines": [
		"####################",
		"#..................#",
		"#..................#",
		"#..................#",
		"#................F.#",
		"#...............---#",
		"#..................#",
		"#..................#",
		"#..................#",
		"#..................#",
		"#........----......#",
		"#..................#",
		"#..................#",
		"#..................#",
		"#..P...............#",
		"####################",
		"####################"]},
	{"id": "rush", "name": "THE STEP BETWEEN", "line": "SPECIAL: THROUGH THORNS AND FOES", "tip": "NOTHING HURTS WHILE SHE IS BETWEEN.", "task": "flag", "gold": 7.0, "look": "garden", "skill": "rush", "clean": true, "lines": [
		"##################################",
		"#................................#",
		"#................................#",
		"#................................#",
		"##########....########....########",
		"##########....########....########",
		"##########....########....########",
		"##########....########....########",
		"#.........vvvv........vvvv.......#",
		"#..P......^^^^........^^^^.....F.#",
		"##################################",
		"##################################"]},
	{"id": "storm", "name": "FIFTEEN", "line": "FIFTEEN HITS IN ONE COUNTER", "tip": "CHANGE BLOWS. RISE, AIR, GALE, RUSH, ANVIL.", "task": "hits", "count": 15, "gold": 12.0, "look": "dusk", "dummies": [10, 14]},
]


static func lines(i: int) -> Array:
	return ALL[i].get("lines", FLAT)


static func problems() -> Array[String]:
	var out: Array[String] = []
	for t in ALL:
		for p in ActMap.problems(t.get("lines", FLAT)):
			out.append("%s: %s" % [t.id, p])
		if t.task == "flag" and not "".join(t.lines).contains("F"):
			out.append("%s: there is no flag" % t.id)
	return out
