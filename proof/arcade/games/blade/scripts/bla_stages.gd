class_name BlaStages
extends RefCounted
## What differs between the stages: names, music, par time, fights behind closed gates, ways of moving platforms, warden.
## The ground itself is in data/<stage>.txt. Letters there, besides those of ActMap:
##   w husk  g marksman  s gatekeeper  r ram  f moth  j springer      c lamp post (starts again here)  h heart  H hidden lamp  T talk
##   K middle of a fight behind gates    D door of the warden's hall   Q the warden                    p press   R L belts
##   U air that rises   E W wind along the ground (comes and goes)      A B bridges of light, only one kind is there   o flower: a blow swaps them

const FOES: Dictionary = {"w": "husk", "g": "marksman", "s": "gatekeeper", "r": "ram", "f": "moth", "j": "springer"}
const ORDER: Array[String] = ["foundry", "spires", "garden"]
const ALL: Dictionary = {
	"foundry": {"name": "THE ROLLING FOUNDRY", "line": "PRESSES FALL. BELTS CARRY.", "boss": "brasko", "music": "bla_foundry", "par": 210, "needs": "gale",
		"fights": [[["husk", "husk"], ["marksman", "husk", "springer"]], [["gatekeeper", "marksman"], ["ram"], ["husk", "husk", "moth"]]],
		"ways": [{"by": Vector2i(0, -80), "steps": 90}, {"by": Vector2i(96, 0), "steps": 100}]},
	"spires": {"name": "THE HIGH SPIRES", "line": "THE WIND LIFTS. THE WIND SHOVES.", "boss": "ilvane", "music": "blade", "par": 210, "needs": "anvil",
		"fights": [[["moth", "moth"], ["husk", "moth", "moth"]], [["marksman", "gatekeeper"], ["springer", "springer", "moth"], ["ram", "moth"]]],
		"ways": [{"by": Vector2i(48, 0), "steps": 80}, {"by": Vector2i(0, 48), "steps": 80}, {"by": Vector2i(80, 0), "steps": 90}]},
	"garden": {"name": "THE GLASS GARDEN", "line": "STRIKE A FLOWER. THE BRIDGES CHANGE.", "boss": "mirelle", "music": "bla_garden", "par": 220, "needs": "rush",
		"fights": [[["springer", "springer", "springer"], ["marksman", "husk"]], [["gatekeeper", "gatekeeper"], ["marksman", "moth", "moth"], ["ram", "springer"]]],
		"ways": [{"by": Vector2i(112, 0), "steps": 110}, {"by": Vector2i(0, -32), "steps": 60}]},
	"dusk": {"name": "THE TOWER OF DUSK", "line": "ALL THREE ROADS AT ONCE.", "boss": "vesper", "music": "run_gun", "par": 200, "needs": "",
		"fights": [[["husk", "gatekeeper", "moth"], ["ram", "marksman"], ["husk", "husk", "marksman", "moth"]]],
		"ways": [{"by": Vector2i(48, 0), "steps": 70}, {"by": Vector2i(96, 0), "steps": 100}]},
}


static func lines(stage: String) -> PackedStringArray:
	return FileAccess.get_file_as_string("res://games/blade/data/%s.txt" % stage).strip_edges(false, true).split("\n")


## What is wrong with a stage, in plain words.
static func problems(stage: String) -> Array[String]:
	var text := lines(stage)
	var out := ActMap.problems(Array(text))
	var count: Dictionary = {}
	for line in text:
		for c in line:
			count[c] = count.get(c, 0) + 1
	for need: Array in [["Q", 1], ["D", 1], ["H", 1 if ALL[stage].needs != "" else 0], ["K", (ALL[stage].fights as Array).size()]]:
		if count.get(need[0], 0) != need[1]:
			out.append("%s: %s is there %d times, wanted %d" % [stage, need[0], count.get(need[0], 0), need[1]])
	if count.get("c", 0) < 2:
		out.append("%s: fewer than 2 lamp posts" % stage)
	return out
