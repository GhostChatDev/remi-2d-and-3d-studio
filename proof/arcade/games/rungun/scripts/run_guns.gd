class_name RunGuns
extends RefCounted
## The guns as data, and where each one's fire leaves the barrel (px from the feet, looking right; measured by tools/bake_people.gd).
## Each is an instrument: h snare (heavy, fast), s squeezebox (wide), f horn (fire), r trombone (rockets), l piccolo (a thin beam).
## every: steps between shots. hold: the same while the button is only held. ammo 0: never empty.
## The rest goes to RunShots: speed px a step, damage, size px, life steps, spread degrees, boom = radius of a blast in px.

const ALL: Dictionary = {
	"pea": {"name": "PEA GUN", "ammo": 0, "every": 6, "hold": 13, "sheet": "p", "sound": "run_pea", "flash": "flash_s", "shell": 1,
		"shot": {"speed": 7.0, "damage": 1, "size": 5, "art": "pea"}},
	"h": {"name": "SNARE GUN", "ammo": 200, "every": 4, "hold": 4, "sheet": "g", "sound": "run_heavy", "flash": "flash_g", "shell": 1, "sweep": true, "jitter": 3.0, "kick": 0.6,
		"shot": {"speed": 8.0, "damage": 1, "size": 6, "art": "bullet"}},
	"s": {"name": "SQUEEZEBOX", "ammo": 30, "every": 26, "hold": 26, "sheet": "g", "sound": "run_scatter", "flash": "flash_w", "shell": 2, "kick": 3.0, "shake": 0.45, "count": 7, "spread": 46.0,
		"shot": {"speed": 7.5, "damage": 2, "size": 9, "life": 11, "art": "pellet", "pierce": true, "knock": 3.4, "launch": 3.4}},
	"f": {"name": "HOT HORN", "ammo": 120, "every": 4, "hold": 4, "sheet": "g", "sound": "run_flame", "flash": "", "shell": 0, "sweep": true, "jitter": 6.0,
		"shot": {"speed": 3.6, "damage": 1, "size": 8, "life": 27, "art": "flame", "pierce": true, "grow": 0.55, "slow": 0.955, "pull": -0.035, "kind": "fire"}},
	"r": {"name": "SLIDE TROMBONE", "ammo": 24, "every": 22, "hold": 22, "sheet": "g", "sound": "run_rocket", "flash": "flash_s", "shell": 0, "kick": 2.0,
		"shot": {"speed": 1.6, "damage": 3, "size": 8, "art": "rocket", "faster": 0.22, "most": 7.0, "turn": 2.2, "boom": 30, "boom_damage": 6, "trail": true}},
	"l": {"name": "PICCOLO", "ammo": 160, "every": 3, "hold": 3, "sheet": "g", "sound": "run_laser", "flash": "", "shell": 0, "sweep": true, "beam": true, "damage": 1}}

const MUZZLE: Dictionary = {
	"p": {90: Vector2(1, -46), 45: Vector2(13, -40), 0: Vector2(19, -25), -45: Vector2(15, -9), -90: Vector2(2, -3), "crouch": Vector2(18, -18)},
	"g": {90: Vector2(1, -41), 45: Vector2(12, -37), 0: Vector2(18, -21), -45: Vector2(13, -5), -90: Vector2(1, 0), "crouch": Vector2(17, -15)}}


static func shots_of(gun: String) -> Dictionary:
	return ALL[gun].get("shot", {})


## Between two measured ways the muzzle lies between them, so a sweep is smooth. deg: 90 up, 0 ahead, -90 down.
static func muzzle(sheet: String, deg: float, crouch: bool) -> Vector2:
	var table: Dictionary = MUZZLE[sheet]
	if crouch:
		return table["crouch"]
	var low := clampi(floori(deg / 45.0) * 45, -90, 45)
	return (table[low] as Vector2).lerp(table[low + 45], clampf((deg - low) / 45.0, 0.0, 1.0))


## The name of the baked arms that are nearest to an angle.
static func arms(deg: float) -> String:
	return ["d90", "d45", "f", "u45", "u90"][clampi(roundi(deg / 45.0) + 2, 0, 4)]


static func problems() -> Array[String]:
	var out: Array[String] = []
	for id: String in ALL:
		var gun: Dictionary = ALL[id]
		if not gun.get("beam", false) and not RunArt.has(gun.shot.art):
			out.append("%s: there is no picture %s" % [id, gun.shot.art])
		if gun.flash != "" and not RunArt.has(gun.flash):
			out.append("%s: there is no picture %s" % [id, gun.flash])
		if gun.every < 3 or gun.hold < gun.every:
			out.append("%s: too fast to see" % id)
	return out
