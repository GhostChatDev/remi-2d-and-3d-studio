extends BlaRun
## All ten trials are solved with real keys, one after another, and the gold times can be reached.

const R: int = ActInput.RIGHT
const J: int = ActInput.JUMP
const A: int = ActInput.ATTACK
const D: int = ActInput.DASH


func run() -> void:
	await open("trials")
	await frames(12)
	await press(ActInput.DOWN)
	await press(J)
	check(await _mode(BlaGame.Mode.TRIALS), "the title leads to the trials")
	await frames(12)
	await press(J)
	var golds := 0
	for i in BlaTrials.ALL.size():
		if not await _ready_for(i):
			check(false, "trial %d opens" % (i + 1))
			return
		var t := game.trial
		await frames(20)
		var done := false
		for n in 60 * 25:
			if t.done:
				done = true
				break
			if game.trial != t:
				t = game.trial if game.trial != null else t
			bot.send(_answer(t, n))
			await physics_frame
		bot.send(0)
		golds += int(done and t.gold())
		check(done, "%s: done in %.1f s, gold is %.0f" % [t.data.name, t.seconds(), t.data.gold])
	check(golds >= 8, "%d of 10 in gold" % golds)
	check(await _mode(BlaGame.Mode.TRIALS), "after the last one the list is back")
	check(BlaSave.open().data.trials.size() == 10, "ten times are on the disk")
	await press(ActInput.UP)


func _mode(m: BlaGame.Mode) -> bool:
	for i in 300:
		if game.mode == m and game.wipe == 0:
			return true
		await physics_frame
	return false


func _ready_for(i: int) -> bool:
	for n in 400:
		if game.trial != null and game.trial.i == i and game.wipe == 0 and not game.trial.done:
			return true
		await physics_frame
	return false


## Two steps down, two up.
func _beat(b: int, n: int, every: int = 4) -> int:
	return b if n % every < every / 2 else 0


func _answer(t: BlaTrial, n: int) -> int:
	var h := t.stage.hero
	var foe: BlaFoe = null
	for a in ActWorld.actors:
		if a is BlaFoe and (foe == null or absf(a.position.x - h.position.x) < absf(foe.position.x - h.position.x)):
			foe = a
	var gap := foe.position.x - h.position.x if foe != null else 0.0
	match t.data.id:
		"three": return R if gap > 32.0 else _beat(A, n)
		"lift":
			if foe.st != "fly" and h.on_floor:
				return (R if gap > 24.0 else ActInput.UP | _beat(A, n))
			if h.on_floor or h.st == "attack" and h.attack.name == "rise":
				return R | _beat(J, n)
			return (R if gap > 14.0 else 0) | J | _beat(A, n)
		"great": return (R if gap > 26.0 else 0) | (A if h.power < BlaFeel.POWER else 0)
		"speed":
			if h.on_floor:
				var edge := not ActWorld.solid(Rect2i(h.box().end.x + 26, h.box().end.y, 1, 1))
				return R | (D | (J if h.st == "dash" else 0) if edge else 0)
			return R | J | (D if h.st == "dash" or h.vel.y > 0.5 or h.vel.y < -4.0 else 0)
		"shaft":
			if h.on_floor:
				return R | (_beat(J, n) if h.wall_near(1, 3) else 0)
			return R | (J if h.st != "wall" or n % 4 < 2 else 0)
		"rain":
			var close := t.stage.shots.list.any(func(s: Dictionary) -> bool: return s.team == ActBox.FOE and s.at.x - h.position.x < 46.0 and s.at.x > h.position.x)
			return _beat(A, n) if close else 0
		"anvil":
			var over: float = [8.5 * 16.0, 11.5 * 16.0, 16.5 * 16.0][0 if h.position.y < 100.0 else (1 if h.position.y < 180.0 else 2)] - h.position.x
			if absf(over) > 5.0:
				return bot._way(over)
			return _beat(J, n, 20) if h.on_floor else ActInput.DOWN | _beat(A, n)
		"gale":
			if not t.has_meta("up") and h.on_floor and h.position.y <= 160.0:
				t.set_meta("up", true)
			var goal: float = 264.0 if t.has_meta("up") else 176.0
			var side := bot._way(goal - h.position.x) if absf(goal - h.position.x) > 4.0 else 0
			if h.on_floor:
				return side | (_beat(J, n) if absf(goal - h.position.x) < 66.0 else 0)
			if h.vel.y > -0.6 and h.gale_left and h.st == "air":
				return ActInput.UP | _beat(A, n) | side
			return J | side
		"rush":
			var thorn := ActWorld.spikes(Rect2i(h.box().end.x, h.box().position.y, 8, 20))
			return R | (ActInput.SPECIAL if thorn and h.rush_rest <= 0 and n % 4 < 2 else 0)
		"storm":
			if absf(gap) > 30.0 and h.st != "attack":
				return bot._way(gap)
			return _beat(A, n) | (bot._way(gap) if absf(gap) > 16.0 else 0)
	return 0
