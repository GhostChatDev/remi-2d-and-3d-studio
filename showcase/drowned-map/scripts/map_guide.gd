class_name MapGuide
extends RefCounted
## Tells him where he has to go now: hints that know on which side of him it is, what somebody says at a shut end, and from the second hint on an arrow at the edge of the picture.
##   guide.hint(row)              guide.refuses("map_ui.shut")              guide.goal(row) -> x or INF              guide.arrow() -> {} or {"way": 1, "who": "wick"}

const AGAIN: int = 900                   # steps until the same words may be said again
const ARROW_FROM: int = 2                # the so-manyeth hint of a beat brings the arrow
const ASIDE: float = 860.0               # px from the middle of the picture: farther away it is not seen

var game: MapGame
var hints: int = 0                       # for the beat that runs
var _said: Dictionary = {}               # words -> step in which they were said
var _t: int = 0
var _heard: int = -1


static func of(g: MapGame) -> MapGuide:
	var m := MapGuide.new()
	m.game = g
	return m


func step() -> void:
	_t += 1
	var many: int = game.tale.now.heard.size()             # a new talk is a step forward where somebody has to be asked: the hint waits anew
	if _heard >= 0 and many > _heard and game.play.beats.now().get("do", "") == "ask":
		game.play.beats.moves_on()
	_heard = many


func begins() -> void:
	hints = 0


## Who or what the beat waits for: {"x", "who"}. "goal" of its row: an x, a thing of the room, or "job" for whoever the open job asks for, the nearest first.
func aim(row: Dictionary) -> Dictionary:
	var what: Variant = row.get("goal")
	if what is float or what is int:
		return {"x": float(what), "who": ""}
	if what == null or game.room == null:
		return {}
	var best := {}
	for t in game.room.things:
		var wanted: bool = t.what == what
		if what == "job":
			wanted = t.kind == "person" and game.tale.quests.markers().any(func(m: Dictionary) -> bool: return m.kind == "aim" and "%s.%s" % [m.room, m.letter] == t.id)
		if wanted and (best.is_empty() or absf(t.position.x - _x()) < absf(best.x - _x())):
			best = {"x": t.position.x, "who": t.what if t.kind == "person" else ""}
	return best


func goal(row: Dictionary) -> float:
	return aim(row).get("x", INF)


func _x() -> float:
	return game.stage.remi.position.x


## The words of a hint: with ".left" and ".right" behind its name if there are two of them.
func words(row: Dictionary) -> String:
	var to := aim(row)
	var id: String = "hint." + row.hint
	if not to.is_empty() and game.tale.book.words.has(id + ".left"):
		id += ".left" if to.x < _x() else ".right"
	return game.tale.book.t(id, {"who": game.tale.book.t("person." + to.who) if to.get("who", "") != "" else ""})


func hint(row: Dictionary) -> void:
	hints += 1
	game.whisper.says("mote" if "mote" in game.tale.now.flags else "remi", "calm", words(row))


## Not here, not now: said once and then not again for a while. Then the arrow is there at once.
func refuses(id: String) -> bool:
	if _t - int(_said.get(id, -AGAIN)) < AGAIN:
		return false
	_said[id] = _t
	hints = maxi(hints, ARROW_FROM)
	game.whisper.says("remi", "calm", game.tale.book.t(id))
	return true


## What the edge of the picture shows.
func arrow() -> Dictionary:
	var beats := game.play.beats
	if hints < ARROW_FROM or not beats.begun or game.play.is_fighting():
		return {}
	var to := aim(beats.now())
	if to.is_empty():
		return {}
	var far: float = to.x - (ActWorld.camera.exact.x + 960.0)
	return {"way": int(signf(far)), "who": to.who} if absf(far) > ASIDE else {}
