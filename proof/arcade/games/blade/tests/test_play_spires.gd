extends BlaRun
## The high spires with the skill of the garden.


func run() -> void:
	await open("spires", {"seen": ["start"], "wardens": ["foundry", "garden"], "skills": ["anvil", "rush"]})
	await frames(12)
	await press(ActInput.JUMP)
	await play_until(BlaGame.Mode.MAP, 200)
	await frames(12)
	await stage("spires", 24000)
