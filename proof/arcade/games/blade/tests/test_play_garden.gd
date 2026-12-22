extends BlaRun
## The glass garden with the skill of the foundry.


func run() -> void:
	await open("garden", {"seen": ["start"], "wardens": ["foundry"], "skills": ["anvil"]})
	await frames(12)
	await press(ActInput.JUMP)
	await play_until(BlaGame.Mode.MAP, 200)
	await frames(12)
	await stage("garden", 24000)
