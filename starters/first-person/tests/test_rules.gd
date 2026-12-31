extends TestKit
## What must stay true however the numbers of GameData change.

var game: GameMain
var a: GameSoldier                         # the player's, a raider
var b: GameSoldier                         # a warden


func run() -> void:
	GameMain.comfort_file = "user://test_rules.cfg"
	DirAccess.remove_absolute(GameMain.comfort_file)
	_town_says()
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	game.start("raider")
	game.player.control = func() -> Dictionary: return {}
	game.minds.clear()                       # nobody thinks: only what this test wants happens
	a = GameMain.you
	b = GameMain.all.filter(func(s: GameSoldier) -> bool: return s.side == "warden")[0]
	var away := 0
	for s in GameMain.all:                   # the six others stand far off, where they are in nobody's way
		if s != a and s != b:
			s.position = GameTown.middle(GameMain.town.cells.b[away]) + Vector3(0, 0.02, 0)
			away += 2
	await _buying()
	await _shots()
	await _moving()
	await _charge()
	await _screen()
	game.queue_free()
	await frames(3)


func _town_says() -> void:
	var wide: int = GameData.TOWN[0].length()
	check(GameData.TOWN.all(func(r: String) -> bool: return r.length() == wide), "every row of the town is as long")
	check(GameData.TOWN[0].count("#") == wide and GameData.TOWN[-1].count("#") == wide and GameData.TOWN.all(func(r: String) -> bool: return r[0] == "#" and r[-1] == "#"), "a wall goes all round it")
	var many := {}
	for r in GameData.TOWN:
		for c in r:
			many[c] = many.get(c, 0) + 1
	check(many.get("a", 0) > 6 and many.get("b", 0) > 6 and many.get("R", 0) >= GameData.MATCH.side and many.get("W", 0) >= GameData.MATCH.side, "two places, and room for both sides")
	var see := 0
	for z in GameData.TOWN.size():
		for x in wide:
			if GameTown.at(x, z) == "R":
				for z2 in GameData.TOWN.size():
					for x2 in wide:
						if GameTown.at(x2, z2) == "W":
							see += int(_open(Vector2(x + 0.5, z + 0.5), Vector2(x2 + 0.5, z2 + 0.5)))
	check(see == 0, "no side sees the other from where it begins (%d ways)" % see)


func _open(from: Vector2, to: Vector2) -> bool:
	for i in 300:
		var p := from.lerp(to, i / 300.0)
		if GameTown.height(int(p.x), int(p.y)) > GameData.BODY.eye:
			return false
	return true


func _buying() -> void:
	check(game.mode == "buy" and a.held, "first comes the time to buy, and nobody can go")
	var was := a.money
	a.want.way = Vector2(0, -1)
	var place := a.global_position
	await frames(20)
	check(a.global_position.distance_to(place) < 0.3, "who tries it stays")
	a.want.way = Vector2.ZERO
	check(not GameMain.buy(a, GameData.SHOP.find("heron")) and a.money == was, "what costs too much is not sold")
	check(GameMain.buy(a, GameData.SHOP.find("armour")) and a.armour == 100 and a.money == was - GameData.ARMOUR_PRICE, "armour is, and the money goes")
	check(not GameMain.buy(a, GameData.SHOP.find("armour")), "but not twice")
	a.money = 9000
	check(GameMain.buy(a, GameData.SHOP.find("kestrel")) and a.gun() == "kestrel" and a.ammo.kestrel == [GameData.GUNS.kestrel.mag, GameData.GUNS.kestrel.bag], "a rifle comes loaded into his hands")
	game.left = 0.0
	await frames(2)
	check(game.mode == "round" and not a.held and not GameMain.buy(a, 0), "then the round begins, and the shop is shut")


## Two stand opposite each other on open ground.
func _face(far: float) -> void:
	var c: Vector2i = GameMain.town.cells.R[8]
	a.position = GameTown.middle(c) + Vector3(-far * 0.5, 0.02, 0)
	b.position = GameTown.middle(c) + Vector3(far * 0.5, 0.02, 0)
	for s in [a, b]:
		s.velocity = Vector3.ZERO
		s.kick = Vector2.ZERO
		s.loose = 0.0
		s.run_of = 0
		s.want.merge({"way": Vector2.ZERO, "fire": false, "aim": false, "load": false, "crouch": false, "use": false}, true)
	a.yaw = -PI / 2.0
	a.pitch = 0.0
	b.yaw = PI / 2.0
	b.health = 100
	b.armour = 0
	b._shape.disabled = false
	b.body.stand()
	await frames(30)


func _once() -> void:
	a.want.fire = true
	await frames(1)
	a.want.fire = false
	await frames(2)


func _shots() -> void:
	var g: Dictionary = GameData.GUNS.kestrel
	await _face(5.0)
	a.pitch = deg_to_rad(-4.0)
	await _once()
	var lost := 100 - b.health
	check(absi(lost - roundi(g.harm * pow(g.far, 0.5))) <= 1, "a shot in the chest takes what the list says (%d)" % lost)
	check(a.ammo.kestrel[0] == g.mag - 1, "and one shot out of the magazine")
	await _face(5.0)
	b.armour = 100
	a.pitch = deg_to_rad(-4.0)
	await _once()
	check(100 - b.health < lost and b.armour < 100, "armour keeps a part of it (%d)" % (100 - b.health))
	await _face(5.0)
	a.pitch = deg_to_rad(1.0)
	await _once()
	check(not b.alive() and a.kills == 1 and a.money > 6000, "one in the head is enough, and is paid")
	check(b.velocity.length() < 1.0 and b._shape.disabled, "he lies, and nobody runs into him")
	await _face(5.0)
	var still := a.spread()
	a.want.way = Vector2(0, 1)
	await frames(25)
	var runs := a.spread()
	a.want.way = Vector2.ZERO
	await frames(25)
	check(runs > still + 1.0 and a.spread() < still + 0.1, "running makes him miss, standing again does not (%.1f, %.1f)" % [still, runs])
	a.want.fire = true
	await frames(60)
	check(a.kick.y > 3.0, "a long burst climbs (%.1f degrees)" % a.kick.y)
	a.want.fire = false
	await frames(50)
	check(a.kick.length() < 0.2, "and comes back when he lets go")
	a.want.load = true
	await frames(2)
	a.want.load = false
	check(a.loading > 0.0, "he loads")
	await frames(int(g.load * 60.0) + 4)
	check(a.ammo.kestrel[0] == g.mag and a.ammo.kestrel[1] < g.bag, "and the bag gets lighter")
	a.take(2)
	await _face(1.1)
	a.pitch = 0.0
	await _once()
	check(b.health < 100, "the knife reaches who stands before him")
	await _face(4.0)
	await _once()
	check(b.health == 100, "and nobody farther away")
	var mate: GameSoldier = GameMain.all[1]
	a.take(1)
	b.position.y = 30.0
	mate.position = a.position + Vector3(2.0, 0, 0)
	await frames(25)
	await _once()
	check(mate.health == 100, "a mate is not hurt")


func _moving() -> void:
	await _face(5.0)
	b.position.y = 30.0
	var from := a.global_position
	a.take(1)
	a.want.way = Vector2(0, 1)
	await frames(40)
	var run := a.velocity.length()
	a.want.walk = true
	await frames(30)
	check(run > 3.0 and a.velocity.length() < run * 0.7, "he runs, and walks slower (%.1f, %.1f)" % [run, a.velocity.length()])
	a.want.walk = false
	a.want.way = Vector2.ZERO
	a.want.jump = true
	var most := 0.0
	for i in 40:
		await physics_frame
		most = maxf(most, a.global_position.y - from.y)
	a.want.jump = false
	check(absf(most - GameData.BODY.high) < 0.12, "a jump is as high as the list says (%.2f)" % most)
	a.want.crouch = true
	await frames(20)
	check(a.eye().y - a.global_position.y < GameData.BODY.eye - 0.3, "crouched his eyes are low")
	a.want.crouch = false
	await frames(20)


func _charge() -> void:
	var c := GameMain.charge
	if c.carrier != null:
		c.carrier.charge = false
	c.carried_by(a)
	var spot: Vector2i = GameMain.town.cells.a[3]
	a.position = GameTown.middle(spot) + Vector3(0, 0.02, 0)
	b.position = GameTown.middle(spot) + Vector3(1.2, 0.02, 0)
	b.health = 100
	await frames(20)
	a.want.use = true
	await frames(int(GameData.MATCH.plant * 60.0) - 20)
	check(c.state == "carried" and a.busy > 0.0, "setting the charge takes its time")
	await frames(30)
	check(c.state == "set" and not a.charge, "then it is set")
	a.want.use = false
	b.want.use = true
	await frames(int(GameData.MATCH.defuse * 30.0))
	b.want.use = false
	await frames(2)
	b.want.use = true
	await frames(int(GameData.MATCH.defuse * 40.0))
	check(c.state == "set", "who lets go begins again")
	await frames(int(GameData.MATCH.defuse * 30.0))
	check(c.state == "stopped" and game.mode == "over" and game.last_winner == "warden" and game.wins.warden == 1, "stopped: the round is won")
	b.want.use = false
	var poor := a.money
	game.left = 0.0
	await frames(3)
	check(game.mode == "buy" and game.number == 2 and a.money == poor and a.guns[0] == "kestrel", "the next round; who lived keeps his rifle")
	game.left = 0.0
	await frames(3)
	GameMain.charge.set_down()
	GameMain.charge.left = 0.02
	await frames(4)
	check(game.last_winner == "raider" and game.last_why == "blast", "time is up: it goes off")


## Words and shop fit on a phone held upright and on its side.
func _screen() -> void:
	for view: Vector2 in [Vector2(1280, 2770), Vector2(1560, 720), Vector2(1280, 720)]:
		var k := GameHud.scale_of(view)
		check(k * 214.0 + k * 236.0 < view.x and (GameData.SHOP.size() + 1.5) * 52.0 * k < view.y * 0.7, "health, time and shop fit in %s" % view)
