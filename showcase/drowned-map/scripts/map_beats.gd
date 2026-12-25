class_name MapBeats
extends RefCounted
## What happens in a room, one beat after the other (data/beats.json). No picture and no buttons: it is told where he is and what he did, and says what is to be done.
##   var beats := MapBeats.of("field", tale)
##   for e in beats.step(hero.x): match e[0]: "begin", "hint", "done": e[1] is the row              every step
##   beats.tell("wave")   beats.tell("swing")   beats.tell("moment", "dark")                        something happened
## Which are done stands in the flags of the tale ("beat.field.first"), so a saved game goes on with the right one.

const FILE: String = "res://game/data/beats.json"
const STEPS: float = 60.0
const DOES: Array[String] = ["reach", "ask", "swing", "apples", "straw", "wave", "fly", "duel", "moment", "now"]

static var _all: Dictionary = {}

var room: String
var tale: TalGame
var rows: Array = []
var at: int = 0
var begun: bool = false
var n: int = 0                       # what was counted for the beat that runs
var t: int = 0                       # steps since it began
var quiet: int = 0                   # steps since something of it happened


static func all() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all


static func of(which: String, tale_: TalGame, rows_: Array = []) -> MapBeats:
	var b := MapBeats.new()
	b.room = which
	b.tale = tale_
	b.rows = rows_ if not rows_.is_empty() else all().get(which, [])
	while b.at < b.rows.size() and b.is_done(b.rows[b.at].id):
		b.at += 1
	return b


func flag(id: String) -> String:
	return "beat.%s.%s" % [room, id]


func is_done(id: String) -> bool:
	return flag(id) in tale.now.flags


## The beat that runs or waits for him; {} when the room has told all.
func now() -> Dictionary:
	return rows[at] if at < rows.size() else {}


func runs(id: String) -> bool:
	return begun and now().get("id", "") == id


## Everything that happens in this step: ["begin" | "hint" | "done", row]. One beat ends in a step at most.
func step(x: float, on_floor: bool = true) -> Array:
	var out := []
	var row := now()
	if row.is_empty():
		return out
	if not begun:
		if not _is_there(row, x):
			return out
		begun = true
		n = 0
		t = 0
		quiet = 0
		var first := row
		if row.do == "ask" and TalAsk.yes(row.ask, tale):          # it has happened already: no words about it
			first = row.duplicate()
			for word: String in ["talk", "thought", "sign"]:
				first.erase(word)
		out.append(["begin", first])
	t += 1
	quiet += 1
	if _over(row, x, on_floor):
		tale.set_flag(flag(row.id), true)
		at += 1
		while at < rows.size() and is_done(rows[at].id):          # he fights an old one again: what came after it has been told
			at += 1
		begun = false
		out.append(["done", row])
	elif row.has("hint") and (quiet - int(all().hint_after * STEPS)) % int(all().hint_again * STEPS) == 0 and quiet >= int(all().hint_after * STEPS):
		out.append(["hint", row])
	return out


func _is_there(row: Dictionary, x: float) -> bool:
	return x >= float(row.at) if row.has("at") else true


func _over(row: Dictionary, x: float, on_floor: bool) -> bool:
	if row.has("gives_up") and t >= int(row.gives_up * STEPS) or row.has("past") and x >= float(row.past):
		return true
	match row.do:
		"reach": return x >= float(row.to)
		"fly": return x >= float(row.to) and on_floor
		"ask": return TalAsk.yes(row.ask, tale)
		"now": return true
	return n >= int(row.get("n", 1))


## Something of this kind happened. what: the name of a moment.
func tell(word: String, what: String = "") -> void:
	if begun and now().get("do", "") == word and now().get("moment", "") == what:
		n += 1
		quiet = 0


## Something went on that this beat waits for, though it is not over: the hint waits. Whatever else he strikes on the way does not count.
func moves_on() -> void:
	quiet = 0


## Mistakes in the file, as plain sentences.
static func problems(book: TalBook, all_: Dictionary = all()) -> Array[String]:
	var out: Array[String] = []
	for room_: String in all_:
		if not all_[room_] is Array or room_ == "say":
			continue
		var ids := {}
		if not book.rooms.has(room_):
			out.append("%s: there is no such room" % room_)
		for row: Dictionary in all_[room_]:
			var where := "%s, %s" % [room_, row.get("id", "a beat without a name")]
			if ids.has(row.get("id", "")):
				out.append(where + ": the name is there twice")
			ids[row.get("id", "")] = true
			if not row.get("do", "") in DOES:
				out.append("%s: nobody can do \"%s\"" % [where, row.get("do", "")])
			for word: Array in {"reach": ["to"], "fly": ["to"], "ask": ["ask"], "wave": ["foes"], "duel": ["lock"], "moment": ["moment"]}.get(row.get("do", ""), []).map(func(w: String) -> Array: return [w]):
				if not row.has(word[0]):
					out.append("%s: \"%s\" is missing" % [where, word[0]])
			for word: String in ["talk", "thought"]:
				if row.has(word) and not book.talks.talks.has(row[word]):
					out.append("%s: there is no talk \"%s\"" % [where, row[word]])
			if row.has("shut") and not book.words.has(str(row.shut)):
				out.append("%s: no words for an end that is shut, \"%s\"" % [where, row.shut])
			if row.has("bar") and not MapBar.HIGH.has(row.bar[1]):
				out.append("%s: there is no bar \"%s\"" % [where, row.bar[1]])
			if row.has("lock") and row.has("wakes") and not MapWaves.is_inside(row, float(row.wakes)):
				out.append("%s: he would wake outside of the fight" % where)
			if row.has("hint") and not book.words.has("hint." + str(row.hint)) and not (row.has("goal") and book.words.has("hint.%s.left" % row.hint) and book.words.has("hint.%s.right" % row.hint)):
				out.append("%s: no words for the hint \"%s\"" % [where, row.hint])
			if row.has("sign") and not book.words.has("sign." + str(row.sign[1])):
				out.append("%s: no words for the sign \"%s\"" % [where, row.sign[1]])
			if row.has("ask"):
				for told: String in TalAsk.problems(row.ask, book):
					out.append("%s: %s" % [where, told])
			for foe: String in row.get("foes", []):
				if not book.foes.has(foe):
					out.append("%s: there is no foe \"%s\"" % [where, foe])
	return out
