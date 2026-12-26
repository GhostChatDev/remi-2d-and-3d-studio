extends TestKit
## What must stay true however the numbers in GameBout change: both fighters are whole and have a picture for all they do, a blade reaches as far as it looks,
## guard, low cut, throw and jump answer each other, no row of hits takes half a bar, no single blow is the whole game, the world stands still in the menu.
## A whole duel: test_play.gd.

const MOST: float = 0.5                ## part of a full bar that one row of hits may take, whatever happens
const ONE_TRICK: int = 3               ## of 6 duels that somebody may win against level 3 who knows only one blow, from wherever he strikes
const PLACES: Array[int] = [-80, 200, 500]      ## mm from the end of its reach at which he strikes
const SEEN: float = 14.0               ## px that the box of a blow may end beside the point of the blade in the picture

## True: his numbers come from the dials of Remi Studio, not from here. Then a duel that is too short, too long or unfair is told, not red.
const OWN_FEEL: bool = false

var game: GameMain
var ring: GameRing
var held: int = 0


func run() -> void:
	GameMain.settings_file = "user://test_rules.cfg"
	DirAccess.remove_absolute(GameMain.settings_file)
	_whole()
	_drawn()
	_place()
	_combos()
	_tricks()
	_beginner()
	_same()
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await _reaches()
	await _answers()
	await _picture()
	await _draws()
	await _hints()
	await _pause()
	DirAccess.remove_absolute(GameMain.settings_file)


## Fairness is red here, and only told where somebody turned the dials himself.
func _fair(good: bool, what: String) -> void:
	if good or not OWN_FEEL:
		check(good, what)
	else:
		print("NOT RED, for you chose it so: %s" % what)


func _again(gap: int = 0) -> void:
	held = 0
	GameRing.number = 1
	game.start()
	ring = game.room
	ring.hero.control = func() -> int: return held
	ring.mind = null                                   # the rival does what control_rival presses: nothing
	while ring.sim.phase_id != FightSim.FIGHT:
		await physics_frame
	if gap > 0:
		ring.sim.fighters[0].x = -gap / 2
		ring.sim.fighters[1].x = gap - gap / 2
	await frames(2)


func _whole() -> void:
	for who in 2:
		var f := GameBout.fighter(who)
		var wrong := f.problems().filter(func(p: String) -> bool: return not GameBout.WITHOUT.any(func(w: String) -> bool: return p.ends_with("has no " + w)))
		_fair(wrong.is_empty(), "%s: fair, whole and without an endless row of hits %s" % [f.id, wrong])
		for id: String in GameBout.PEOPLE[who].moves:
			check(GameBout.MOVES.has(id), "%s changes a move that exists: %s" % [f.id, id])
	var rules := GameBout.rules()
	for key: String in GameBout.RULES:
		check(key in rules, "the rules know the number '%s'" % key)
	var room := Vector2i(GameData.ROOM[0].length(), GameData.ROOM.size()) * GameData.TILE
	check(GameData.ROOM.all(func(line: String) -> bool: return line.length() == GameData.ROOM[0].length()), "all rows of ROOM are equally long")
	check(room.x >= GameData.PICTURE.x and room.y >= GameData.PICTURE.y, "ROOM (%s px) is at least as large as the PICTURE (%s)" % [room, GameData.PICTURE])
	check(rules.half_x * 2 * GameBout.PX <= room.x - 60 and rules.half_x * 2 > rules.start_gap, "the walls of the rules stand inside the room, and both have room to begin")
	check(rules.hop_vy < rules.jump_vy, "up only tapped is a lower jump than up held")


## Every picture that the rules can ask for lies in both sheets, and these are baked from the bodies as they are now.
func _drawn() -> void:
	var asked: Dictionary = {}
	for s: String in FightCheck.STUNS + ["guard_idle", "walk_f", "walk_b", "crouch", "block_high", "block_low", "fall", "win", "lie", "dash", "backdash", "jump", "land", "get_up", "throw"]:
		if not s in ["wall_splat"]:
			asked[GameBout.CLIPS.get(s, s)] = true
	for id: String in GameBout.MOVES:
		asked[GameBout.CLIPS.get(GameBout.MOVES[id].clip, GameBout.MOVES[id].clip)] = true
	for who: String in ["hero", "foe"]:
		var body := DrwBody.open("res://game/%s_body.gd" % who)
		var art := SprSheet.open("res://art/%s" % who)
		check(body.problems().is_empty() and art.problems.is_empty(), "%s_body.gd can be painted and art/%s opens %s %s" % [who, who, body.problems(), art.problems])
		check(art.made_from == body.mark(), "art/%s shows %s_body.gd and steps.gd as they are now (if not: bake it again, the first lines of that file say how)" % [who, who])
		var gone := asked.keys().filter(func(c: String) -> bool: return not art.has(c))
		check(gone.is_empty(), "%s: a picture for all that happens in a duel %s" % [who, gone])


func _place() -> void:
	var made := StgBake.bake(load("res://game/place.gd").place())
	check(made.problems.is_empty(), "place.gd can be painted %s" % [made.problems])
	var other: Array[String] = []
	for file in StgBake.save(made, "user://test_place/place"):
		var baked := "res://art/" + file.get_file()
		if not FileAccess.file_exists(baked) or (FileAccess.get_file_as_string(baked).replace("\r\n", "\n") != FileAccess.get_file_as_string(file) if file.ends_with(".json")
				else Image.load_from_file(ProjectSettings.globalize_path(baked)).get_data() != Image.load_from_file(ProjectSettings.globalize_path(file)).get_data()):
			other.append(file.get_file())
	check(other.is_empty(), "art/place shows place.gd and ROOM as they are now %s (if not, bake it again: the first lines of place.gd say how)" % [other])


## The kit looks for the worst row of hits: in the open, and with everything against you, at the wall, with a full bar, after a counter.
func _combos() -> void:
	for who in 2:
		for all: bool in [false, true]:
			var worst: Dictionary = FightLab.new(GameBout.fighter(who), GameBout.fighter(1 - who)).search({"width": 6, "wall": all, "counter": all, "meter": all})
			var part := float(worst.damage) / GameBout.fighter(1 - who).hp
			_fair(part <= MOST, "%s: the longest row of hits%s takes %d %% of a bar, at most %d: %s" % [GameBout.PEOPLE[who].id, " with everything" if all else "", int(part * 100), int(MOST * 100), worst.path])


## Somebody who knows one blow and walks up to do it again and again does not win against level 3, wherever he strikes from.
func _tricks() -> void:
	for id: String in GameBout.MOVES:
		var m := GameBout.fighter(0).get_move(id)
		if m.from == FightMove.From.AIR or m.meter_cost > 0 or m.motion != 0:
			continue
		for place: int in PLACES:
			var won := 0
			var came := 0
			for n in 6:
				var sim := GameBout.sim(n + 1)
				var mind := FightCpu.new(3, sim.rng)
				var wait := 0
				while sim.phase_id != FightSim.OVER and sim.step_no < 15000:
					var me := sim.fighters[0]
					var on := FightInput.RIGHT if me.looks_right else FightInput.LEFT
					var way: int = {2: FightInput.DOWN, 3: FightInput.DOWN | on, 6: on, 4: FightInput.LEFT + FightInput.RIGHT - on}.get(m.dir, 0)
					wait -= 1
					var near := sim.gap < m.reach(sim.rules.hurt_radius) + place
					if near and wait <= 0:
						wait = 8
					sim.step((m.buttons | way if wait > 5 else way) if near else on, mind.think(sim, 1))
					came += int(me.state == FightBody.State.ATTACK and me.move().id == id and me.t == 1)
				won += int(sim.winner == 0)
			check(came > 0, "'%s' comes when its buttons are pressed" % id)
			_fair(won <= ONE_TRICK, "only '%s', again and again from %d mm, wins %d of 6 duels, at most %d" % [id, m.reach(260) + place, won, ONE_TRICK])


## Somebody who knows two buttons, cut and great cut, and only walks towards the other one wins against level 1, and something happens at once. Level 5 is
## another matter.
func _beginner() -> void:
	var won: Array[int] = [0, 0]
	var first := 0
	for i in 2:
		for n in 8:
			var sim := GameBout.sim(n + 1)
			var mind := FightCpu.new([1, 5][i], sim.rng)
			var hit := 0
			while sim.phase_id != FightSim.OVER and sim.step_no < 15000:
				var held := ActInput.RIGHT if sim.fighters[0].looks_right else ActInput.LEFT
				if sim.gap < 1900 and sim.step_no % 24 < 3:
					held |= ActInput.ATTACK if (sim.step_no / 24) % 3 > 0 else ActInput.DASH
				sim.step(GameBout.bits(held, sim.fighters[0].meter), mind.think(sim, 1))
				if hit == 0 and sim.events.any(func(e: Dictionary) -> bool: return e.id in ["hit", "counter", "block"]):
					hit = sim.step_no
			won[i] += int(sim.winner == 0)
			first = maxi(first, hit)
	_fair(won[0] >= 6, "with two buttons one wins %d of 8 duels against level 1" % won[0])
	_fair(won[1] <= 2, "and %d of 8 against level 5" % won[1])
	_fair(first < 60 * 10, "the first blow falls within ten seconds, at the latest after %.1f" % (first / 60.0))


## The same number and the same buttons are the same duel, step by step.
func _same() -> void:
	var sums: Array[int] = []
	for twice in 2:
		var sim := GameBout.sim(5)
		var a := FightCpu.new(4, 1)
		var b := FightCpu.new(4, 2)
		for i in 1500:
			sim.step(a.think(sim, 0), b.think(sim, 1))
		sums.append(sim.checksum())
	check(sums[0] == sums[1], "the same number is the same duel")


## A blade hits where one sees it: the end of the box and the tip in the picture of the contact are not far from each other.
func _reaches() -> void:
	await _again()
	for who in 2:
		var art := SprSheet.open("res://art/" + ["hero", "foe"][who])
		for m in GameBout.fighter(who).moves:
			if m.shot_speed > 0 or m.level == FightMove.Level.THROW:
				continue
			var clip: String = GameBout.CLIPS.get(m.clip, m.clip)
			var far := 0.0
			for i in 5:
				far = maxf(far, (art.points(clip, "active", i / 4.0).get("tip", Vector2.ZERO) as Vector2).x)
			var box := (m.far + GameBout.rules().hurt_radius) * GameBout.PX        # so far away may the middle of the other one be
			check(absf(far - box) < SEEN, "%s, %s: it hits up to %d px, the blade is seen up to %d" % [GameBout.PEOPLE[who].id, m.id, int(box), int(far)])


## What answers what: away guards a cut, not a low one; down and away guards that; a throw takes whoever guards; a jump goes over a wave.
func _answers() -> void:
	var tries: Array[Array] = [["cut", ActInput.ATTACK, ActInput.RIGHT, 1200, "block"], ["low", ActInput.DOWN | ActInput.ATTACK, ActInput.RIGHT, 1200, "hit"], ["low", ActInput.DOWN | ActInput.ATTACK, ActInput.DOWN | ActInput.RIGHT, 1200, "block"],
		["throw", ActInput.SPECIAL, ActInput.RIGHT, 640, "throw"], ["great cut", ActInput.DASH, 0, 1300, "hit"]]
	for one: Array in tries:
		await _again(one[3])
		ring.control_rival = func() -> int: return one[2]
		await frames(3)
		held = one[1]
		await frames(3)
		held = 0
		await frames(50)
		check(ring.counted.get("0 " + one[4], 0) > 0, "%s against '%s': %s %s" % [one[0], {0: "nothing", ActInput.RIGHT: "away", ActInput.DOWN | ActInput.RIGHT: "down and away"}[one[2]], one[4], ring.counted])
	await _again(2600)
	ring.sim.fighters[0].meter = 1000
	held = ActInput.SHOOT
	await frames(3)
	held = 0
	await frames(16)
	check(ring.sim.shots.size() == 1, "a wave flies")
	check(ring.sim.fighters[0].meter < 1000, "and takes a part of the bar")
	ring.control_rival = func() -> int: return ActInput.JUMP if ring.sim.shots.any(func(s: FightShot) -> bool: return ring.sim.fighters[1].x - s.x < 1500) else 0
	await frames(70)
	check(ring.counted.get("0 hit", 0) == 0, "whoever jumps in time is not hit by it %s" % ring.counted)
	await _again(1500)
	ring.sim.fighters[0].meter = 1000
	held = ActInput.DOWN | ActInput.SHOOT
	await frames(4)
	held = 0
	await frames(60)
	check(ring.counted.get("0 super", 0) == 1 and ring.counted.get("0 hit", 0) > 0, "down and wave with a full bar: the great blow %s" % ring.counted)


## Both stay in the picture, wherever they stand.
func _picture() -> void:
	var end: int = GameBout.rules().half_x
	var gap: int = GameBout.rules().max_gap
	for x: Array in [[-end, gap - end], [end - gap, end], [-gap / 2, gap / 2], [end - 1400, end], [end, -end]]:
		await _again()
		ring.sim.fighters[0].x = x[0]
		ring.sim.fighters[1].x = x[1]
		await frames(4)
		var view := Rect2(ring.camera.view())
		for who: ActBody in [ring.hero, ring.rival]:
			check(view.grow(-2).encloses(Rect2(who.middle() - Vector2(16, 30), Vector2(32, 60))), "at %s both are seen whole: %s in %s" % [x, who.middle(), view])


## Both fall in the same step, twice: nobody has won, and it is said so. A wave without a bar is refused, and one hears it.
func _draws() -> void:
	await _again(1200)
	for i in 2:
		ring.sim.fighters[0].hp = 0
		ring.sim.fighters[1].hp = 0
		await frames(4)
		check(ring._say == "DRAW", "both down: it is called a draw: %s" % ring._say)
		for k in 600:
			await physics_frame
			if ring.sim.phase_id == FightSim.FIGHT or game.mode != GameMain.Mode.PLAY:
				break
	check(game.mode == GameMain.Mode.LOST and ring.says_end(false) == GameData.WORDS.draw, "and at the end it says so too")
	await _again(2600)
	SndBox.forget_counts()
	held = ActInput.SHOOT
	await frames(3)
	held = 0
	check(ring.sim.shots.is_empty() and SndBox.count("block") > 0, "a wave without a bar does not fly, and one hears why")


func _hints() -> void:
	await _again(1200)
	await frames(60)
	var hint: Array = ring.find_children("*", "ActHint", true, false)
	check(not hint.is_empty(), "whoever has done nothing yet sees which button to press")
	ring.control_rival = func() -> int: return ActInput.ATTACK
	await frames(6)
	check(GameData.HINTS.get(ring._shown, {}).get("until", "") == "block", "when a blow comes: guard")
	ring.control_rival = func() -> int: return 0
	await _again(2600)
	for what: int in [ActInput.ATTACK, ActInput.DASH]:
		held = what
		await frames(4)
		held = 0
		await frames(60)
	ring.sim.fighters[0].meter = 1000
	await frames(3)
	check(GameData.HINTS.get(ring._shown, {}).get("until", "") == "super", "with a full bar the great blow is shown")
	check(ring.learned.has("cut") and ring.learned.has("heavy") and not GameData.HINTS.get(ring._shown, {}).get("until", "") in ["cut", "heavy"], "what he has done is not shown any more %s" % [ring.learned.keys()])


## In the menu the duel stands still, with its clock, and goes on from there.
func _pause() -> void:
	await _again()
	await tap("game_pause")
	var step := ring.sim.step_no
	var left := ring.sim.timer
	await frames(30)
	check(game.mode == GameMain.Mode.PAUSE and ring.sim.step_no == step and ring.sim.timer == left, "in the menu the duel and its clock stand still")
	await tap("game_pause")
	await frames(10)
	check(game.mode == GameMain.Mode.PLAY and ring.sim.step_no > step, "and go on")
	await tap("game_pause")
	ring.hero.control = ActInput.read
	Input.action_press("act_jump")                     # GO ON, and the thumb stays on it
	await frames(12)
	check(game.mode == GameMain.Mode.PLAY and ring.sim.fighters[0].y == 0, "the button that closed the menu is no jump")
	Input.action_release("act_jump")
	await frames(3)
	Input.action_press("act_jump")
	await frames(10)
	check(ring.sim.fighters[0].y > 0, "the next press is one")
	Input.action_release("act_jump")
	GameRing.number = 0
