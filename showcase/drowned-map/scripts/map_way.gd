class_name MapWay
extends RefCounted
## How he comes into a room and how he leaves it. Behind a door he walks in by himself, and the key that led there counts only after it was let go once:
## whoever holds it down is not thrown to and fro between two rooms. Also the bars across a way (MapBar), and what he says at an end that is shut.
##   way.comes_in("L")           way.buttons(bits) -> bits           way.step() every step of play, not in a fight

const INSIDE: float = 450.0              # px from the end of the room: so far he walks in by himself
const MOST: int = 90                     # steps this takes at most
const KEEPS_OFF: float = 58.0            # px he stays before a bar
const KEYS: int = ActInput.LEFT | ActInput.RIGHT

var game: MapGame
var stage: MapStage
var bars: Array[MapBar] = []
var walks: int = 0                       # the button he walks in with; 0: he is in
var _t: int = 0
var _waits_for: int = 0                  # this key was held on the way in


static func of(g: MapGame) -> MapWay:
	var w := MapWay.new()
	w.game = g
	w.stage = g.stage
	for row: Array in g.stage.row.get("bars", []):
		if row.size() > 3 and row[3] in g.tale.now.flags:       # it was opened long ago
			continue
		w.bars.append(MapBar.put(g, row[1], float(row[0]), row[2] if row.size() > 2 else ""))
	return w


func comes_in(letter: String) -> void:
	if letter in ["L", "R"]:
		walks = ActInput.RIGHT if letter == "L" else ActInput.LEFT
		_waits_for = KEYS & ~walks
		_t = 0


## His buttons, as far as they count here.
func buttons(bits: int) -> int:
	_waits_for &= bits
	if walks == 0:
		return bits & ~_waits_for
	_t += 1
	var x := stage.remi.position.x
	if _t > MOST or (x >= INSIDE if walks == ActInput.RIGHT else x <= stage.wide() - INSIDE):
		walks = 0
		return bits & ~_waits_for
	return walks


## A bar across the way is there from the beginning of its beat; it opens when the beat is over.
func bar(row: Array) -> void:
	for b in bars:
		if b.position.x == float(row[0]):
			return
	bars.append(MapBar.put(game, row[1], float(row[0]), row[2] if row.size() > 2 else ""))


func opens() -> void:
	for b in bars:
		if b.kind != "rope":
			b.opens()
	bars = bars.filter(func(b: MapBar) -> bool: return b.kind == "rope")


## Is there a bar between these two?
func is_barred(from: float, to: float) -> bool:
	return bars.any(func(b: MapBar) -> bool: return (b.position.x - from) * (b.position.x - to) < 0.0)


## He stops before a bar, and leaves the room at its ends.
func step() -> void:
	var remi := stage.remi
	for b in bars:
		var over := remi.position.x - (b.position.x - KEEPS_OFF)
		if over > 0.0 and over < 900.0:
			remi.pushed(Vector2i(-ceili(over), 0))
			remi.vel.x = minf(remi.vel.x, 0.0)
			if remi.on_floor:
				game.play.guide.refuses(b.says())
	var side := stage.leaves(remi.position)
	if side == "":
		return
	var letter := "L" if side == "left" else "R"
	var doors: Dictionary = game.tale.book.rooms[stage.room].get("doors", {})
	var to: Dictionary = game.tale.map.door(stage.room, letter) if doors.has(letter) else {}
	var back: String = stage.row.get("no_way_back", "")            # until this has happened he does not turn round
	var turns: bool = side == "left" and back != "" and not back in game.tale.now.flags
	if to.has("to") and not turns:
		return game.goes(to.to, to.letter)
	remi.place(Vector2(MapStage.FAR_OUT + 6.0 if side == "left" else stage.wide() - MapStage.FAR_OUT - 6.0, remi.position.y))
	remi.vel.x = 0.0
	if turns:
		game.play.guide.refuses("map_ui.shut_back")
	elif to.has("no"):
		var why := "map_ui.shut" if stage.room == "landing" else "map_ui.lamp_first" if stage.room == "ditch" and "ditch" in game.tale.now.cleared else "map_ui.shut_foes"
		game.play.guide.refuses(game.play.beats.now().get("shut", why))
	elif side == "right" and stage.room != "landing":
		game.play.guide.refuses("map_ui.not_drawn")
