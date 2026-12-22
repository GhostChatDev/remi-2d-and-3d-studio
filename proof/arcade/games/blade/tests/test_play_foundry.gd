extends BlaRun
## From the title through the first talk and the whole foundry, without any skill.


func run() -> void:
	await open("foundry")
	check(game.mode == BlaGame.Mode.TITLE, "the game starts with its title")
	await frames(12)
	await press(ActInput.JUMP)
	check(await play_until(BlaGame.Mode.TALK, 60), "a first talk")
	check(await play_until(BlaGame.Mode.MAP, 900), "and then the map")
	await frames(12)
	await stage("foundry", 24000)
	check(await play_until(BlaGame.Mode.MAP, 600), "back on the map")
