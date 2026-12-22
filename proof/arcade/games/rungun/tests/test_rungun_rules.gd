extends TestKit
## The rules of Brass and Boots, each in a small stage: guns, knife, bombs, people, machines, musicians, walker, camera, score.

const FLAT: Array = ["....................", "....................", "....................", "....................", "....................", "....................", "....................", "....................", "....................", "...P................", "####################", "####################"]

var world: Node2D
var hero: RunHero
var bits: int = 0


func _room() -> void:
	if is_instance_valid(world):
		world.free()
	ActStep.reset()
	bits = 0
	world = Node2D.new()
	root.add_child(world)
	var map := ActMap.make(FLAT)
	hero = RunHero.make(0, func() -> int: return bits)
	for n: Node in [map, RunShots.new(), RunFx.new(), hero]:
		world.add_child(n)
	hero.place(map.spawn("P"))
	await frames(3)


func _man(kind: String, x: float, over: Dictionary = {}) -> RunFoe:
	var f: RunFoe = RunMachine.machine(kind, over) if RunMachine.MACHINES.has(kind) else RunFoe.person(kind, over)
	world.add_child(f)
	f.place(Vector2(x, 160))
	f.go("move")
	return f


func run() -> void:
	RunScore.path = "user://test_brass.json"
	RunGame._load_sounds()
	_data()
	await _guns()
	await _knife()
	await _bombs()
	await _people()
	await _machines()
	await _band_and_walker()
	await _bosses()
	await _stage()
	await _ladder()
	await _in_sight()
	_score()
	world.free()


func _data() -> void:
	check(RunParts.problems().is_empty(), "the five parts are in order %s" % [RunParts.problems()])
	check(RunGuns.problems().is_empty(), "the guns are in order %s" % [RunGuns.problems()])
	check(RunFoe.PEOPLE.size() + RunMachine.MACHINES.size() == 11 and RunParts.captives() >= 12, "11 kinds of foes, %d musicians" % RunParts.captives())
	var used := {}
	for part in RunParts.ALL:
		for thing: Array in part.things:
			used[thing[1]] = true
		for gate: Dictionary in part.gates:
			for f: Array in gate.foes:
				used[f[1]] = true
	var missing := (RunFoe.PEOPLE.keys() + RunMachine.MACHINES.keys()).filter(func(k: String) -> bool: return not used.has(k))
	check(missing.is_empty(), "every kind is met on the way %s" % [missing])
	var silent: Array = []
	var seen := RegEx.create_from_string("\"(run_[a-z_]+)\"")
	for file in DirAccess.get_files_at("res://games/rungun/scripts"):
		if file.ends_with(".gd"):
			for m in seen.search_all(FileAccess.get_file_as_string("res://games/rungun/scripts/" + file)):
				var id := m.get_string(1)
				if not SndBox.has(id) and id not in RunPad.MENU and id not in ["run_gun", "run_band_"]:
					silent.append(id)
	check(silent.is_empty(), "every sound that is asked for is there %s" % [silent])
	var roof: Dictionary = RunParts.ALL[1]
	check(not RunParts._stands(roof, [262, "soldier", {}]) and RunParts._stands(roof, [240, "soldier", {}]), "the check knows who would hang beside a wagon")
	check(not RunParts._stands(roof, [1760, "soldier", {"act": "climb", "side": 1}]), "and that nobody climbs in the middle of a roof")
	var signs := RunPickup.GUNS + ["g"]
	check(signs.all(func(id: String) -> bool: return RunArt.count("sign_" + id) == 4), "every gun has its own sign, an instrument")


## Damage against a wall of flesh in 120 steps with the button held, and how far each gun reaches.
func _guns() -> void:
	var done := {}
	for gun: String in RunGuns.ALL:
		await _room()
		var foe := _man("tank", 120.0, {"hp": 1000, "rest": 100000, "speed": 0.0})
		if gun != "pea":
			hero.pick(gun, hero.position)
		bits = ActInput.SHOOT
		await frames(120)
		done[gun] = 1000 - foe.hp
	print("damage in 2 seconds at 60 px: ", done)
	check(done.h > done.pea * 2 and done.s > done.pea and done.f > done.pea * 2 and done.r > done.pea * 2 and done.l > done.pea * 2, "each found gun is much stronger than the pea gun")
	await _room()
	hero.pick("s", hero.position)
	var before := hero.ammo
	hero.ammo = 2
	bits = ActInput.SHOOT
	await frames(60)
	check(before == 30 and hero.gun_id == "pea", "two shots left: then the pea gun again")
	await _room()                                 # the sweep
	hero.pick("h", hero.position)
	bits = ActInput.SHOOT
	await frames(10)
	bits = ActInput.SHOOT | ActInput.UP
	await frames(8)
	var ways := {}
	for s in RunShots.here().list:
		ways[roundi(rad_to_deg(-s.v.angle()) / 20.0)] = true
	check(ways.size() >= 3, "the heavy gun sweeps: shots in %d ways between ahead and up" % ways.size())
	await _room()
	bits = ActInput.SHOOT | ActInput.UP | ActInput.RIGHT
	await frames(3)
	var v: Vector2 = RunShots.here().list[0].v
	check(absf(v.angle() + PI / 4.0) < 0.01, "up and right fires slanted")
	bits = ActInput.JUMP
	await frames(12)
	bits = ActInput.DOWN
	await frames(12)
	check(hero.st == "air" and hero.aim_way().is_equal_approx(Vector2.DOWN), "in the air down fires down")


func _knife() -> void:
	await _room()
	var foe := _man("soldier", hero.position.x + 24, {"rest": 100000, "post": true})
	bits = ActInput.SHOOT
	await frames(8)
	check(RunShots.here().list.is_empty() and foe.st == "dead", "close by the knife comes out by itself")
	await _room()
	hero.take({"damage": 1, "dir": 1})
	check(hero.st == "dead", "one hit and the hero falls")
	hero.fly_in(Vector2(60, 20))
	hero.take({"damage": 1, "dir": 1})
	await frames(60)
	check(hero.st != "dead" and hero.position.y < 150 and hero.chute, "he comes back slowly under a balloon and can not be hit there")


func _bombs() -> void:
	await _room()
	var foe := _man("guard", 170.0, {"rest": 100000, "post": true})
	hero.pick("h", hero.position)
	bits = ActInput.SHOOT
	await frames(24)
	bits = 0
	check(foe.shield < 9 and foe.hp == 2, "the shield takes the shots, not the man")
	await frames(60)
	hero.throw_bomb()
	await frames(80)
	check(not is_instance_valid(foe) or foe.shield == 0, "a bomb gets behind the shield")
	for i in 3:
		hero.throw_bomb()
	check(RunBomb.count_of(hero) == 2 and hero.bombs == 7, "two own bombs in the air, no more")
	await _room()
	var a := RunBox.put(world, "barrel", Vector2(150, 160))
	var b := RunBox.put(world, "barrel", Vector2(180, 160))
	var man := _man("soldier", 205.0, {"rest": 100000, "post": true})
	a.strike(3)
	await frames(45)
	check(not is_instance_valid(a) and not is_instance_valid(b) and man.st == "dead", "one barrel takes the next one along, and the man behind it")
	var shot := RunBomb.arc(Vector2(100, 60), Vector2(200, 100), 40)
	var at := Vector2(100, 60)
	for i in 40:
		shot.y += RunBomb.PULL
		at += shot
	check(at.distance_to(Vector2(200, 100)) < 2.0, "an arc lands where it should (%.1f px off)" % at.distance_to(Vector2(200, 100)))


func _people() -> void:
	await _room()
	var chat := _man("soldier", 250.0, {"act": "talk"})
	chat.go("busy")
	await frames(30)
	var calm := chat.st == "busy"
	hero.position.x = 160
	await frames(3)
	check(calm and chat.st == "fright", "who chats goes on until you are near, then he jumps")
	await _room()
	var foe := _man("soldier", 190.0, {"post": true})
	foe.take({"damage": 1, "kind": "fire", "dir": 1, "from": hero})
	check(foe.st == "burn", "fire: he runs about first")
	await frames(70)
	check(not is_instance_valid(foe) or foe.st == "dead", "and then he falls")
	await _room()
	var men := [_man("soldier", 200.0), _man("soldier", 230.0)]
	var boss := _man("officer", 260.0)
	boss.friends = men
	boss.take({"damage": 9, "dir": 1, "from": hero})
	check(men.all(func(m: RunFoe) -> bool: return m.st == "panic"), "without their officer the men run")
	var from: float = men[0].position.x
	await frames(40)
	check(men[0].position.x > from + 40, "away from you")
	await _room()
	var gun := _man("soldier", 180.0, {"post": true})
	gun.rest_left = 0
	var warn := 0
	var fast := 0.0
	for i in 120:
		await physics_frame
		warn += int(gun.st == "warn")
		for s in RunShots.here().list:
			fast = maxf(fast, s.v.length())
	check(warn >= 28 and fast > 0.0 and fast <= 2.05, "he warns %d steps, and his shot is slow (%.1f px a step, the hero runs %.2f)" % [warn, fast, hero.feel.run_speed])


func _machines() -> void:
	await _room()
	var tank := _man("tank", 230.0, {"hp": 6, "gift": "r"})
	tank.take({"damage": 6, "dir": 1, "from": hero})
	await frames(60)
	var gifts := ActWorld.actors.filter(func(a: ActBody) -> bool: return a is RunPickup)
	var men := ActWorld.actors.filter(func(a: ActBody) -> bool: return a is RunFoe and a.st == "panic")
	check(not is_instance_valid(tank) and gifts.size() == 1 and men.size() == 1, "a tank ends in pieces, leaves its gift, and its driver runs")
	check(RunFx.current.pieces.size() >= 20 and RunFx.current.pieces.size() <= RunFx.PIECES_MAX, "%d pieces fly" % RunFx.current.pieces.size())
	for i in 30:
		RunFx.scrap(Vector2(100, 100), ["bit_steel"], 20)
	check(RunFx.current.pieces.size() == RunFx.PIECES_MAX, "and never more than %d" % RunFx.PIECES_MAX)


func _band_and_walker() -> void:
	await _room()
	var c := RunCaptive.tie(world, "tuba", Vector2(150, 160), "l")
	var got: Array = []
	c.freed.connect(func(who: RunCaptive) -> void: got.append(who.kind))
	c.take({"damage": 1, "from": null})
	check(got.is_empty(), "a shot of the Hush frees nobody")
	bits = ActInput.SHOOT
	await frames(20)
	bits = 0
	await frames(90)
	check(got == ["tuba"], "a shot of the hero frees the musician, once")
	await _room()
	var w := RunWalker.put(world, Vector2(hero.position.x, 160))
	hero.position.y = 90
	hero.vel = Vector2.ZERO
	hero.go("air")
	await frames(30)
	check(hero.st == "ride" and w.rider == hero, "who falls onto the walker rides it")
	var x := w.position.x
	bits = ActInput.RIGHT | ActInput.SHOOT
	await frames(30)
	check(w.position.x > x + 50 and RunShots.here().count_of(w) > 2, "it walks and fires")
	for i in RunWalker.HP:
		w.hurt.safe = 0
		ActBox.strike(ActBox.FOE, w.box(), {"damage": 1, "dir": 1}, {})
	await frames(4)
	check(not is_instance_valid(w) and hero.st == "air" and hero.hp == 1 and hero.hurt.safe > 60, "it takes %d hits for you, then it throws you out alive" % RunWalker.HP)


func _bosses() -> void:
	await _room()
	var crab := RunCrab.put(world, Vector2(230, 160))
	crab.start()
	crab.position = crab.home
	crab.go("move")
	crab._take({"damage": 999, "from": hero}, "claw")
	check(not crab.has("claw") and crab.has("body"), "the claw breaks off alone")
	var next: Array = []
	for i in 8:
		next.append(crab._choose())
	check(not "snip" in next and "stomp" in next, "without a claw it does not snip")
	crab.free()
	var hush := RunHush.put(world, Vector2(196, 88), 160.0)
	hush.start()
	hush.position = hush.home
	hush.go("move")
	await frames(2)
	check(not hush.parts.heart.box.on and hush.parts.muff_l.box.on, "with its muffs on the heart is shut")
	hush._take({"damage": 999, "from": hero}, "muff_l")
	hush._take({"damage": 999, "from": hero}, "muff_r")
	check(hush.mad and hush.st == "change", "without muffs it hears the band and goes mad")
	hush.go("attack")
	hush.now = "coals"
	await frames(3)
	check(hush.parts.heart.box.on, "the open jaw shows the heart")
	var ends: Array = []
	hush.died.connect(func(_b: RunBoss) -> void: ends.append(1))
	hush._take({"damage": 999, "from": hero}, "heart")
	await frames(240)
	check(ends.size() == 1 and not is_instance_valid(hush), "and that is its end")


func _stage() -> void:
	world.free()
	world = Node2D.new()
	root.add_child(world)
	ActStep.reset()
	bits = 0
	var s := RunStage.build(1, [func() -> int: return bits])
	world.add_child(s)
	s.gate_i = s.part.gates.size()
	s._next_gate()
	s._todo = []
	var h := s.heroes[0]
	await frames(20)
	h.position.x = 400
	await frames(120)
	var far := s.camera.corner.x
	h.position.x = far + 20
	await frames(30)
	check(far > 100 and s.camera.corner.x == far, "the picture goes on and never back")
	bits = ActInput.LEFT
	await frames(60)
	check(h.position.x >= far + RunHero.EDGE, "and nobody leaves it")
	for low: bool in [true, false]:
		bits = 0
		h.fly_in(Vector2(s.camera.corner.x + 150, 140))
		await frames(20)
		h.hurt.safe = 0
		bits = ActInput.DOWN if low else 0
		s.bridge = 20
		await frames(90)
		check((h.st == "dead") != low, "a low bridge: %s" % ("who ducks is safe" if low else "who stands is hit"))


## A man of the train comes up between two cars, never aims from the ladder, and stands on the roof in the end.
func _ladder() -> void:
	world.free()
	world = Node2D.new()
	root.add_child(world)
	ActStep.reset()
	var s := RunStage.build(1, [func() -> int: return 0])
	world.add_child(s)
	await frames(2)
	var man: RunFoe = null
	for a in ActWorld.actors:
		if a is RunFoe and (a as RunFoe).act == "climb":
			man = a
	check(man != null and man.position.y > 185.0, "he starts low between the cars")
	var clips := {}
	var floating := 0
	for i in 150:
		await physics_frame
		if not is_instance_valid(man) or man.st == "dead":
			break
		if not man.on_floor:
			clips[man.look()[0]] = true
			floating += int(man.st not in ["climb", "hop"])
	check(is_instance_valid(man) and man.on_floor and man.position.y == 160.0 and man.position.x > 288.0, "he climbs up and hops onto the roof")
	check(floating == 0 and clips.keys() == ["climb", "hang"], "he never stands or aims in the air %s" % [clips.keys()])


## Who can shoot you is drawn in front of what could hide him, and all lives can be read.
func _in_sight() -> void:
	await _room()
	var w := RunWalker.put(world, Vector2(150, 160))
	var tank := _man("tank", 190.0)
	var crate := RunBox.put(world, "crate", Vector2(220, 160))
	var kinds := RunFoe.PEOPLE.keys().filter(func(k: String) -> bool: return _man(k, 260.0).z_index <= maxi(w.z_index, maxi(tank.z_index, crate.z_index)))
	check(kinds.is_empty() and w.z_index > tank.z_index, "nobody hides behind walker, tank or crate %s" % [kinds])
	check(RunHud.life_look(5) == [5, ""] and RunHud.life_look(6) == [1, "X 6"] and RunHud.life_look(99) == [1, "X 99"] and RunHud.life_look(-1) == [0, ""], "more than five lives are a number")


func _score() -> void:
	if FileAccess.file_exists(RunScore.path):
		DirAccess.remove_absolute(RunScore.path)
	var s := RunScore.new()
	check(not s.add(0, RunScore.EXTRA_LIFE - 1) and s.add(0, 1) and s.lives[0] == RunScore.LIVES, "%d points bring a life" % RunScore.EXTRA_LIFE)
	check(s.lose(1) and s.lose(1) and not s.lose(1), "three lives, then it is over")
	s.set_free("tuba")
	s.go_on()
	check(s.total() == 0 and s.band() == 1, "going on: no points, but the band stays free")
	s.add(0, 500)
	check(s.save() and not s.save() and int(RunScore.best().points) == 500, "only a better result is kept")
	var f := FileAccess.open(RunScore.path, FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	check(RunScore.best().is_empty(), "a broken file counts as none")
	DirAccess.remove_absolute(RunScore.path)
