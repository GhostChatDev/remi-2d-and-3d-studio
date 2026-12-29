class_name CmbRow
extends RefCounted
## A row of blows with a rhythm, as steps on one line: when each lands, which one is on its way, how far its wind-up is. CmbDuel runs it, a picture and a bot ask it.
##   {"id": "one two", "warn": 34, "blows": ["right", "left"], "beats": [22], "open": 44}      warn: steps until the first lands; beats: from one contact to the next

var blows: Array[Dictionary] = []      # the numbers of each blow, and "at": the step of its contact, "id", "i", "last", "done"
var s: int = 0                         # steps since it began


## pace: 1 as it is written, more is slower.
func starts(r: Dictionary, known: Dictionary, pace: float) -> void:
	blows.clear()
	s = 0
	var at := 0
	for i in (r.blows as Array).size():
		var b: Dictionary = (known[r.blows[i]] as Dictionary).duplicate()
		at += roundi(float(r.warn if i == 0 else r.beats[i - 1]) * pace)
		b.merge({"id": r.blows[i], "at": at, "done": {}, "last": i == (r.blows as Array).size() - 1, "i": i}, true)
		blows.append(b)


## The blow that is on its way or lands, or empty.
func now() -> Dictionary:
	for b in blows:
		if s < end_of(b):
			return b
	return {}


func end_of(b: Dictionary) -> int:
	return int(b.at) + int(b.get("active", 4))


## The step from which it can be seen: the first one from the beginning, each other when the one before is over.
func from(b: Dictionary) -> int:
	return 0 if b.i == 0 else end_of(blows[b.i - 1])


## {"in": steps until it lands, "seen": steps since it could be seen, "danger", "blow"}, or empty.
func coming() -> Dictionary:
	var b := now()
	return {} if b.is_empty() else {"in": int(b.at) - s, "seen": s - from(b), "danger": b.get("answer", ""), "blow": b}


func shown(st: Dictionary) -> void:
	var b := now()
	if b.is_empty():
		return
	var before := s < int(b.at)
	st.merge({"blow": b.id, "side": b.side, "clip": b.get("clip", "hook"), "phase": "startup" if before else "active", "contact_in": int(b.at) - s,
		"t": clampf(float(s - from(b)) / maxi(int(b.at) - from(b), 1), 0.0, 0.99) if before else clampf(float(s - int(b.at)) / maxi(int(b.get("active", 4)) - 1, 1), 0.0, 1.0)}, true)


# --- which row -------------------------------------------------------------------------------------------------------------------------------------

## A row that fits how far away he is, never the same three times, and no two warnings one after the other. Empty: none fits.
static func choose(rows: Array, words: Dictionary, far: float, lately: Array[String], warned: bool, dice: RandomNumberGenerator) -> Dictionary:
	var sum := 0.0
	var fits: Array[Dictionary] = []
	for r: Dictionary in rows:
		if far < float(r.get("from", 0.0)) or far > float(r.get("to", 1.35)) or lately.count(r.id) >= 2 or warned and warns(r, words):
			continue
		fits.append(r)
		sum += float(r.get("often", 1.0))
	var pick := dice.randf() * sum
	for r in fits:
		pick -= float(r.get("often", 1.0))
		if pick <= 0.0:
			return r
	return {}


## Is a thrust, a sweep or a grab in it?
static func warns(r: Dictionary, words: Dictionary) -> bool:
	return (r.blows as Array).any(func(id: String) -> bool: return words[id].has("answer"))


## "in" of a row names the parts of a fight it belongs to; left out: always.
static func of_part(rows: Array, part: int) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return not r.has("in") or part in (r["in"] as Array).map(func(v: Variant) -> int: return int(v)))
