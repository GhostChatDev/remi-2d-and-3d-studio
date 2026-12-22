class_name NdRival
extends RefCounted
## A computer player at the far end of a made line. It has its own rules, its own wrong guesses and its own rollbacks:
## what you feel against it is what you would feel against a person at that distance.
##   var pair := NdRival.make(setup, level, ping, jitter, loss, delay)      pair.tick(my_buttons)      pair.mine is the match to show

## The tour: four stations, each farther away, each at a place of its own (NdScene) and with a way to fight of his own (rivals.json).
const STATIONS: Array[Dictionary] = [
	{"name": "NEXT DOOR", "who": "PORTER", "ping": 30, "jitter": 3, "loss": 0.0, "level": 2, "look": "pip_arlo", "line": "A short copper line. You will not feel it."},
	{"name": "ACROSS THE LAND", "who": "LARK", "ping": 80, "jitter": 10, "loss": 0.02, "level": 3, "look": "isolde_vane", "line": "Eighty milliseconds there and back."},
	{"name": "UNDER THE SEA", "who": "MARROW", "ping": 140, "jitter": 20, "loss": 0.05, "level": 4, "look": "oda_ferrin", "line": "One packet in twenty is lost in the dark."},
	{"name": "THE LAST STATION", "who": "THE STATIC", "ping": 200, "jitter": 35, "loss": 0.12, "level": 5, "look": "the_harrow", "line": "Nobody has come back from here with a clean record."}]

const FILE: String = "res://games/net_duel/rivals.json"

static var _data: Dictionary = {}

var mine: NetMatch
var theirs: NetMatch
var wire: NetLoop.Wire
var cpu: FightCpu


## How the one at this station fights under these rules: {"base": fighter of the kit, "more": his own numbers and moves}.
static func fighter(station: int, rules: String) -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _data[STATIONS[station].who][rules]


static func make(setup: Dictionary, level: int, ping: float, jitter: float, loss: float, delay: int = -1) -> NdRival:
	var r := NdRival.new()
	var lines := NetLoop.pair(int(setup.seed) + 1, ping / 2.0, jitter, loss)
	var with_delay := setup.duplicate()
	with_delay.delay = delay if delay >= 0 else NetRollback.good_delay(ping)
	r.wire = lines[0].wire
	r.mine = NetMatch.online(with_delay, lines[0], 0)
	r.theirs = NetMatch.online(with_delay, lines[1], 1)
	r.cpu = FightCpu.new(level, int(setup.seed) + 7)
	return r


func tick(bits: int) -> void:
	wire.tick(1000.0 / 60.0)
	mine.tick(bits)
	theirs.tick(cpu.think(theirs.sim, 1))
