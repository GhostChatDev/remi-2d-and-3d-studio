extends BlaRun
## The tower of dusk with all skills, Vesper, and the ending.


func run() -> void:
	await open("dusk", {"seen": ["start"], "wardens": ["foundry", "garden", "spires"], "skills": ["anvil", "rush", "gale"], "lamps": ["foundry"]})
	await frames(12)
	await press(ActInput.JUMP)
	await play_until(BlaGame.Mode.MAP, 200)
	await frames(12)
	check(game.pick == 3, "the map points at the open tower")
	await stage("dusk", 26000)
	check(await play_until(BlaGame.Mode.ENDING, 1500), "the ending is reached")
	check(game.save.data.won and BlaSave.open().data.won, "and the game knows it is won")
	await frames(130)
	await press(ActInput.JUMP)
	check(await play_until(BlaGame.Mode.TITLE, 200), "the ending leads back to the title")
