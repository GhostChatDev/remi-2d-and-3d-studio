class_name BlaRun
extends TestKit
## Base of the tests that play a whole stage: the real scene, the real buttons, no help with health.

var game: BlaGame
var bot: BlaBot
var tries: int = 1
var seen: Dictionary = {}            # modes of the game that were reached


func open(who: String, before: Dictionary = {}) -> void:
	BlaSave.path = "user://blade_test_%s.json" % who
	var fresh := BlaSave.new()
	fresh.data.merge(before, true)
	fresh.write()
	game = (load("res://games/blade/main.tscn") as PackedScene).instantiate() as BlaGame
	root.add_child(game)
	await frames(3)
	game.view.world.visible = false     # nobody looks: the rules run without painting
	game.hud.visible = false
	bot = BlaBot.new(game)


func press(bit: int) -> void:
	bot.send(bit)
	await frames(3)
	bot.send(0)
	await frames(3)


## Plays until the game is in that mode; a lost stage is tried again.
func play_until(wanted: BlaGame.Mode, limit: int) -> bool:
	var last: BlaStage = null
	for i in limit:
		if is_instance_valid(game.stage) and game.stage != last:
			tries += int(last != null)
			last = game.stage
			bot.start(last)
		if not is_instance_valid(last):
			last = null
		seen[game.mode] = true
		if game.mode == wanted:
			bot.send(0)
			await frames(2)
			return true
		bot.send(bot.think())
		await physics_frame
	print("stopped in mode %d at point %d, falls %s" % [game.mode, bot.at, bot.falls])
	if is_instance_valid(game.stage):
		print("  she stands at %s (%s), foes near: %s" % [game.stage.hero.position / 16.0, game.stage.hero.st, ActWorld.actors.filter(func(a: ActBody) -> bool: return a is ActFoe and absf(a.position.x - game.stage.hero.position.x) < 200.0).map(func(a: ActBody) -> String: return "%s %s %s hp %d" % [a.get("kind"), a.position / 16.0, a.get("st"), a.get("hp")])])
	return false


## Plays one stage from the map to its result and checks what must be true then.
func stage(id: String, limit: int) -> void:
	var t0 := Time.get_ticks_msec()
	var i: int = (BlaStages.ORDER + ["dusk"]).find(id)
	check(game.mode == BlaGame.Mode.MAP, "the map of the stages is open")
	while game.pick != i:
		await press(ActInput.RIGHT)
	await press(ActInput.JUMP)
	check(await play_until(BlaGame.Mode.RESULT, limit), "%s is played to its result with the buttons alone" % id)
	var r := game.result
	print("%s: %.0f s of play, letter %s, %d of 100, damage %d, foes %d of %d, best row of hits %d, stage tried %d times, %d falls, %d s of machine" %
			[id, r.get("seconds", 0), r.get("letter", "?"), r.get("all", 0), r.get("hurt", 0), r.get("down", 0), r.get("foes_all", 0), r.get("hits", 0), tries, bot.falls.size(), (Time.get_ticks_msec() - t0) / 1000])
	print("  hurt by ", bot.hurts, " falls ", bot.falls)
	check(id in game.save.data.wardens, "the warden is written down as beaten")
	check(game.stage.posts.filter(func(p: Dictionary) -> bool: return p.lit).size() >= 1, "lamp posts were lit on the way")
	check(game.stage.fights.all(func(f: Dictionary) -> bool: return f.done), "every closed fight was won")
	check(tries <= 3, "the bot needed %d tries, not more than 3" % tries)
	var skill: String = BlaBoss.ALL[BlaStages.ALL[id].boss].skill
	if skill != "":
		check(skill in game.save.skills() and seen.has(BlaGame.Mode.CARD), "the skill '%s' is won and shown" % skill)
	check(BlaSave.open().data.best.has(id), "the best result is on the disk")
