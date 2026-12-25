extends TestKit
## Run and shoot for somebody who plays for the first time: he sees everything a third of a second late, points only straight on or straight up, ducks late,
## jumps on a guess and holds the button for a big shot only now and then. In a beginning he plays six games (the other two beginnings: test_slow_yard.gd, test_slow_chimney.gd). He has to come to the big one nearly always,
## and to beat it in some of them, begun again at its door at most twice. Run by tests/godot.js.

const Choices := preload("res://remi/choices.gd")
const GAMES: int = 6

var game: RemiBridge
var limits := Choices.new()
var id: String = "roofs"


func run() -> void:
	game = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames(30)
	game.studio = false
	var starts: Dictionary = limits.all.games["run-shoot"].starts
	game.hear(JSON.stringify({"do": "choose", "choices": limits.clean((starts[id].game as Dictionary).merged({"kind": "run-shoot"}))}))
	await frames(6)
	var there := 0
	var at_once := 0
	var won := 0
	var told := PackedStringArray()
	for n in GAMES:
		var how := await _play(n)
		there += int(how.boss)
		at_once += int(how.won and how.tries == 1)
		won += int(how.won)
		told.append("%s%s, %.0f s, %d tries, %d of 12 left at its door" % ["won" if how.won else "lost", "" if how.boss else " at x %d" % how.x, how.time, how.tries, how.health])
	print("    %s: %s" % [id, " | ".join(told)])
	check(there >= GAMES - 1, "%s: a slow player comes to the big one in %d of %d games" % [id, there, GAMES])
	check(won >= GAMES / 3, "%s: and beats it in %d of them, in %d without beginning again" % [id, won, at_once])
	game.queue_free()


func _play(n: int) -> Dictionary:
	GameRoof.again = []
	var out := {"boss": false, "won": false, "tries": 0, "time": 0.0, "health": 0, "x": 0}
	for go in 3:
		game.hear(JSON.stringify({"do": "again"}))
		await frames(3)
		var hand := SlowHand.new(game.room, n * 10 + go)
		game.room.hero.control = hand.think
		out.tries += 1
		for i in 60 * 70:
			await physics_frame
			var boss := (game.room as GameRoof).boss
			if not out.boss and is_instance_valid(boss) and boss.awake():
				out.boss = true
				out.health = game.room.hero.hp
			if game.mode != GameMain.Mode.PLAY:
				break
		out.time += hand.steps / 60.0
		out.won = game.mode == GameMain.Mode.WON
		out.x = int(game.room.hero.position.x)
		if out.won or not out.boss:
			break
	return out


class SlowHand extends RefCounted:
	var room: GameRoof
	var steps: int = 0
	var _late: int                             # steps until he has seen something
	var _dice := RandomNumberGenerator.new()
	var _saw: Array[Dictionary] = []           # what there was, step by step
	var _duck: int = 0
	var _jump: int = 0
	var _back: int = 0
	var _hold: int = 0
	var _stuck: int = 0
	var _over: bool = false                    # he jumps over something: then he goes on until he stands again
	var _x: float = 0.0

	func _init(of: GameRoof, seed_: int) -> void:
		room = of
		_dice.seed = 100 + seed_
		_late = _dice.randi_range(17, 24)

	func _look() -> Dictionary:
		var foes: Array = []
		for f: Variant in room.foes + [room.boss]:
			if is_instance_valid(f) and f.st != "dead" and f.on_picture():
				foes.append({"at": f.position, "high": f.size.y, "boss": f is ActBoss, "st": f.st, "does": f.pattern.get("type", ""), "goal": f.mem.get("goal", f.position), "flies": f.flies()})
		return {"foes": foes, "shots": ActShots.current.list.filter(func(s: Dictionary) -> bool: return s.team == ActBox.FOE).map(func(s: Dictionary) -> Dictionary: return {"at": s.at, "v": s.v, "wave": s.clip == "wave"})}

	func _spikes(hero: ActBody) -> bool:
		return ActWorld.spikes(Rect2i(int(hero.position.x) + 14, int(hero.position.y) - 10, 34, 10))

	func think() -> int:
		steps += 1
		var hero := room.hero
		_saw.append(_look())
		if _saw.size() <= _late:
			return 0
		var seen: Dictionary = _saw.pop_front()
		_duck -= 1
		_jump -= 1
		_back -= 1
		var me := hero.position
		# something comes: low along the ground or a stove, he jumps; higher, he ducks. From above he only walks on.
		for s: Dictionary in seen.shots:
			var way: float = s.at.x - me.x
			if absf(way) < 150.0 and signf(s.v.x) == -signf(way) and absf(s.at.y - me.y + 40.0) < 70.0 and _duck <= 0 and _jump <= -20:
				if s.wave:
					_jump = 16
				elif _dice.randf() < 0.8:
					_duck = 34
		var near: Dictionary = {}
		var above := false
		for f: Dictionary in seen.foes:
			var way: float = f.at.x - me.x
			if f.does == "charge" and f.st == "attack" and absf(way) < 190.0 and _jump <= -20:
				_jump = 18
			if f.boss and f.does == "leap" and f.st in ["warn", "attack"] and absf(f.goal.x - me.x) < 130.0 and _back <= 0:
				_back = 40
			if f.flies and absf(way) < 34.0 and f.at.y < me.y - 60.0:
				above = true
			if way > -60.0 and way < (260.0 if f.boss else 210.0) and absf(f.at.y - me.y) < 60.0 and (near.is_empty() or way < near.at.x - me.x):
				near = f
		var bits := 0
		if _duck > 0:
			bits |= ActInput.DOWN
		elif _back > 0:
			bits |= ActInput.LEFT if me.x - room.arena.position.x > 130.0 else ActInput.RIGHT
		elif above:
			bits |= ActInput.UP
		elif near.is_empty():
			bits |= ActInput.RIGHT
			_stuck = _stuck + 1 if absf(me.x - _x) < 1.0 else 0
			_x = me.x
			if hero.on_floor and _jump <= -10 and (hero.wall_near(1, 20) or not hero.ground_ahead(1, _dice.randi_range(8, 26)) or _spikes(hero) or _stuck > 90):
				_jump = 24
				_stuck = 0
				_over = true
		elif near.boss and near.at.x - me.x < 110.0:
			bits |= ActInput.LEFT
		if _over and _jump < 20 and hero.on_floor:
			_over = false
		if _over:
			bits = ActInput.RIGHT
		if _jump > 0:
			bits |= ActInput.JUMP | (ActInput.RIGHT if near.is_empty() or near.does == "charge" else 0)
		if not near.is_empty() or above:
			if _hold <= 0 and _dice.randf() < 0.012:
				_hold = 46
			_hold -= 1
			if _hold > 0 or steps % 11 < 4:
				bits |= ActInput.ATTACK
			if not near.is_empty() and hero.facing < 0 and _duck <= 0 and _back <= 0 and near.at.x > me.x and steps % 11 == 9:
				bits |= ActInput.RIGHT
		return bits
