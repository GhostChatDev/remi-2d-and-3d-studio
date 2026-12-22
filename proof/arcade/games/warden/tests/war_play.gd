class_name WarPlay
extends TestKit
## Starts the real main scene and gives the controls to the bot. The three play tests build on it.

var g: WarGame
var bot: WarBot
var route: WarRoute

## What is done at the start of each part. A part must end with what the next one starts with, so the three make one whole run.
const DONE: Array[Dictionary] = [
	{"hearth": "", "lit": [], "embers": [], "opened": []},
	{"hearth": "hall", "lit": ["ferry", "hall"], "embers": ["sail"], "opened": ["tide"]},
	{"hearth": "crown", "lit": ["ferry", "hall", "crown"], "embers": ["sail", "draught"], "opened": ["tide", "west"]},
]


func open(part: int) -> void:
	WarSave.path = "user://war_test_play_%d.json" % part
	_wipe()
	if part > 0:
		var s := WarSave.new()
		for k: String in DONE[part]:
			s.set(k, (DONE[part][k] as Array).duplicate() if DONE[part][k] is Array else DONE[part][k])
		s.steps = 1000
		s.fallen = [13] if part == 2 else []
		s.store()
	var from: int = Time.get_ticks_msec()
	g = (load("res://games/warden/main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	while g.mode == WarGame.Mode.LOADING:
		await physics_frame
	print("ready in %d ms" % (Time.get_ticks_msec() - from))
	bot = WarBot.new(self, g)
	route = WarRoute.new(bot)
	check(g.mode == WarGame.Mode.TITLE and g.menu.items()[0] == ("menu_new" if part == 0 else "menu_continue"), "the title offers to %s" % ("begin" if part == 0 else "go on"))
	await frames(10)
	bot.tap("war_ok")
	await bot.wait(20)
	check(g.mode == WarGame.Mode.PLAY, "one press and she stands on the island")


## The numbers of a part: and that it ended with what the next one starts with.
func report(part: int, ok: bool) -> void:
	check(ok, "the way of part %d can be played to its end" % (part + 1))
	if part < 2:
		for k: String in ["hearth", "lit", "embers", "opened"]:
			check(g.save.get(k) == DONE[part + 1][k], "%s: %s" % [k, g.save.get(k)])
	var c: Dictionary = g.hero.counts
	print("part %d: %.1f min of play, %d deaths, %s" % [part + 1, bot.steps / 3600.0, g.save.deaths, c])
	check(bot.worst_buried * 7 < bot.steps * 0.01, "the camera stood in a wall for %.2f %% of the time" % (700.0 * bot.worst_buried / bot.steps))
	seen()
	check(g.fight.most_seen <= WarData.TOKENS, "never more than %d attack together" % WarData.TOKENS)


## The camera may lose her behind a crate or a pillar for a moment, not for longer.
func seen() -> void:
	print("she was hidden for %d of %d steps, at most %d in a row" % [bot.hidden, bot.steps, bot.hidden_most])
	check(bot.hidden_most <= 15, "never hidden for more than a quarter of a second (%d steps)" % bot.hidden_most)


func close() -> void:
	g.queue_free()
	await frames(3)
	_wipe()


func _wipe() -> void:
	for f: String in [WarSave.path, WarSave.path + ".old"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
