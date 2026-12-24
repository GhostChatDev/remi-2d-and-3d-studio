extends TestKit
## Every sound of the duel is there, and the right one is played: the clack climbs with the chain, the block is another sound, each warning has its own.
## What is not proven here: whether they please an ear.

func run() -> void:
	var home := (get_script() as Script).resource_path.get_base_dir().get_base_dir()
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(home + "/data/duel_sounds.json"))
	for id: String in book.noises:
		check(ResourceLoader.exists("%s/sounds_duel/%s.ogg" % [home, id]), "%s is made" % id)
	var scene := CmbScene.make(root, CmbScene.yard(48), {"feel": false, "camera": false, "hero": RemiHero.new(), "list": CmbList.open(home + "/data/hero.json")})
	var hero := scene.hero
	RemiDuelSounds.listen(hero)
	var foe := scene.duelist("toll_keeper", hero.position + Vector2(300, 0))
	SndBox.forget_counts()
	for i in 8:
		hero.repelled.emit({}, i + 1, Vector2.ZERO)
	for i in 5:
		check(SndBox.count("duel_repel_%d" % (i + 1)) == 1, "repel %d has its own step of the ladder" % (i + 1))
	check(SndBox.count("duel_repel_6") == 3, "above the sixth it stays up there")
	hero.repelled.emit({"last": true}, 3, Vector2.ZERO)
	check(SndBox.count("duel_repel_last") == 1, "the last of a row rings wide")
	hero.guarded.emit({})
	check(SndBox.count("duel_block") == 1, "a block is another sound")
	for what: String in ["thrust", "sweep", "grab"]:
		foe.danger_shown.emit(foe, what, 44)
		check(SndBox.count("duel_warn_" + what) == 1, "a foe who came later is heard too: %s" % what)
	for bright: bool in [false, true]:
		foe.warded.emit(foe, 1, bright, Vector2.ZERO)
	check(SndBox.count("duel_ward") == 1 and SndBox.count("duel_ward_bright") == 1, "two sounds for its wards")
	foe.opened.emit(foe)
	hero.guard_broke.emit()
	hero.final_stroke.emit(foe)
	for id: String in ["foe_breaks", "guard_breaks", "final"]:
		check(SndBox.count("duel_" + id) == 1, "%s is heard" % id)
	await physics_frame
	scene.clear()
