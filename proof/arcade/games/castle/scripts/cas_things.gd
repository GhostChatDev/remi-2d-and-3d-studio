class_name CasThings
extends RefCounted
## What can be found or borrowed in the House, besides arms: clothes, charms, lasting gifts, abilities.

const GEAR: Dictionary = {
	"oilskin": {"title": "Oilskin", "slot": "coat", "line": "A keeper's rain coat. Turns 2 of every blow.", "guard": 2},
	"vestment": {"title": "Quiet Vestment", "slot": "coat", "line": "Turns 3. Candles give one more drop of wax.", "guard": 3, "drops": 1},
	"brigandine": {"title": "Brigandine", "slot": "coat", "line": "Iron leaves on linen. Turns 5.", "guard": 5},
	"hourglass": {"title": "Cracked Hourglass", "slot": "charm", "line": "You have twice as long to win health back.", "regain": 90},
	"brooch": {"title": "Moth Brooch", "slot": "charm", "line": "Wax comes back by itself, a drop every 4 seconds.", "wax": 240},
	"lens": {"title": "Reading Lens", "slot": "charm", "line": "Blows from behind do half as much again.", "behind": 0.5},
	"spoon": {"title": "Silver Spoon", "slot": "charm", "line": "A quarter more experience.", "exp": 0.25},
	"ribbon": {"title": "Red Ribbon", "slot": "charm", "line": "+20% to all blows.", "power": 0.2},
}
const GIFTS: Dictionary = {
	"heart": {"title": "Warm Heart", "line": "10 more health, for good."},
	"jar": {"title": "Wax Jar", "line": "Room for 6 more drops of wax."},
	"flask": {"title": "Second Flask", "line": "One more drink between two places of rest."},
}
const ABILITIES: Dictionary = {
	"air_jump": {"title": "Second Breath", "line": "Press JUMP again in the air."},
	"slide": {"title": "Low Bow", "line": "DOWN and JUMP: slide under what is low."},
	"rise": {"title": "Updraft", "line": "UP and DASH: rise to the ceiling."},
	"mist": {"title": "Candle Smoke", "line": "Hold SPECIAL: drift through gratings. It costs wax."},
}
## The shelf of Miss Quill. `due`: how many rooms you must walk into for the first time until it is yours.
const SHELF: Array[Dictionary] = [
	{"id": "spoon", "due": 3}, {"id": "brooch", "due": 4}, {"id": "ribbon", "due": 6}, {"id": "lens", "due": 5}, {"id": "brigandine", "due": 7}]
const NAMES: Array[String] = ["Aldous", "Merrin", "Vey"]


static func of(id: String) -> Dictionary:
	for table: Dictionary in [CasArms.ALL, GEAR, GIFTS, ABILITIES, CasArms.THROWN]:
		if table.has(id):
			return table[id]
	return {"title": id, "line": ""}
