class_name MapScraps
extends RefCounted
## The shavings of the map that the shears let fall: one hangs in each room of the meadow, up where one has to leap for it. Whoever touches it has it; none of them is needed to go on.
##   scraps = MapScraps.of(game); scraps.step()             MapScraps.has(tale) -> [0, 2]           rooms.json, "scrap": [which, x, px over the ground]

const NEAR: Vector2 = Vector2(90.0, 125.0)              # px from the middle of him
const SEES: float = 620.0                 # px from which he says that something hangs there
const FLIES: int = 34
const COUNT: int = 4

var game: MapGame
var at: Vector2 = Vector2.INF
var which: int = -1
var things: MapThings = null
var oar: Vector2 = Vector2.INF
var _t: int = 0
var _got: int = 0


static func of(g: MapGame) -> MapScraps:
	var s := MapScraps.new()
	s.game = g
	var row: Array = g.stage.row.get("scrap", [])
	if g.stage.row.has("oar"):
		s.oar = Vector2(g.stage.row.oar[0], g.stage.up(g.stage.row.oar[1]))
	s.things = MapThings.on(g.stage.place, -7)
	s._oar_only()
	if row.is_empty() or flag(int(row[0])) in g.tale.now.flags:
		return s
	s.which = int(row[0])
	s.at = Vector2(row[1], g.stage.floor_at(float(row[1])).y - float(row[2])) if row.size() < 4 else Vector2(row[1], g.stage.up(float(row[2])))
	return s


## What carries it stays when it is gone.
func _oar_only() -> void:
	if oar != Vector2.INF:
		things.show_at("oar", oar, -PI * 0.5 + 0.05, 1.5)


static func flag(n: int) -> String:
	return "scrap_%d" % n


static func has(tale: TalGame) -> Array:
	return range(COUNT).filter(func(n: int) -> bool: return flag(n) in tale.now.flags)


func step() -> void:
	if which < 0:
		return
	_t += 1
	things.clear()
	if oar != Vector2.INF:
		things.show_at("oar", oar, -PI * 0.5 + 0.05, 1.5)
	var remi := game.stage.remi
	var middle := remi.position - Vector2(0, MapStage.TALL * 0.5)
	if _got > 0:
		_got += 1
		var u := smoothstep(0.0, 1.0, float(_got) / FLIES)
		things.show_at("scrap_%d" % which, at.lerp(middle, u) - Vector2(0, 130.0 * sin(PI * u)), 0.2 + 5.0 * u, 1.25 - 0.7 * u, false, 1.0 - smoothstep(0.75, 1.0, u))
		if _got >= FLIES:
			which = -1
			things.clear()
			_oar_only()
		return
	var wind := 0.0 if ActJuice.calm else 1.0
	things.show_at("scrap_%d" % which, at + Vector2(3.0 * sin(_t * 0.05) * wind, 0), (0.20 * sin(_t * 0.043) + 0.09 * sin(_t * 0.13)) * wind, 1.25)
	var far := (middle - at).abs()
	var book := game.tale.book
	if far.x < NEAR.x and far.y < NEAR.y:
		return _takes()
	if far.x < SEES and remi.on_floor and not game.is_fighting() and _t % 60 == 0 and game.whisper.is_silent() and not "scrap_seen" in game.tale.now.flags:
		game.tale.set_flag("scrap_seen", true)
		game.whisper.says("remi", "surprised", book.t("scrap.sees"))


func _takes() -> void:
	_got = 1
	MapSounds.play("scrap", at)
	var tale := game.tale
	tale.set_flag(flag(which), true)
	tale.do(["start scraps", "give map_scrap"])
	var n := has(tale).size()
	if n < COUNT:
		game.whisper.says("mote" if "mote" in tale.now.flags and n > 2 else "remi", "glad", tale.book.t("scrap.%d" % n))
	game.keep()
