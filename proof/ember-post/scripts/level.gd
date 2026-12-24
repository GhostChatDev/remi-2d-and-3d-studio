class_name Level
extends RefCounted
## The level as two lines of text, one letter per tile column. Easy to read, change and test.
## LAND: height of the ground in tiles (0-9), "." = a hole.
## THINGS, standing on that ground: s start, o ember, O ember high up, ^ brambles, L lamp (saves),
## m sweeper, u rising air, G the last lamp.

const LAND: Array[String] = [
	"333333333333333334444433333...33333333333344455566666...444433333333333333",
	"33........3333334444555...555...4444333333333333.........55555444433333333333",
	"3...44...55...66...4444444433333333333333333333"]
const THINGS: Array[String] = [
	"   s        o       ^          L     ^^      O          ^     m      L    ",
	"  uuuuuuuu       o                 ^    m   L   uuuuuuuuu  o  ^     m        ",
	"L         o              ^^       m       G    "]


static func land() -> String:
	return "".join(LAND)


static func things() -> String:
	return "".join(THINGS)


## Mistakes in the text, in plain words.
static func problems() -> Array[String]:
	var out: Array[String] = []
	for i in LAND.size():
		if LAND[i].length() != THINGS[i].length():
			out.append("part %d: land has %d columns, things has %d" % [i, LAND[i].length(), THINGS[i].length()])
	var l := land()
	var t := things()
	if t.count("s") != 1 or t.count("G") != 1:
		out.append("needs one start and one last lamp")
	var hole := 0
	for x in mini(l.length(), t.length()):
		if l[x] == "." and not t[x] in [" ", "u"]:
			out.append("column %d: '%s' stands over a hole" % [x, t[x]])
		hole = hole + 1 if l[x] == "." and t[x] != "u" else 0
		if hole > 4:
			out.append("column %d: a hole wider than 4 tiles without rising air" % x)
		if x > 0 and l[x] != "." and l[x - 1] != "." and int(l[x]) - int(l[x - 1]) > 3:
			out.append("column %d: a step higher than 3 tiles" % x)
	return out
