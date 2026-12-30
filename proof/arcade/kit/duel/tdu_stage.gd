class_name TduStage
extends Node
## One duel: a painted place, two people of the book, the rules in every step, and what one sees and hears of them.
##   var stage := TduStage.of({"left": "remi", "right": "toll_keeper", "stage": "toll", "level": 2})      add_child(stage)
##   stage.control = [func() -> int: ..., func() -> int: ...]        buttons of the rules for each; not valid: the computer fights for him (TduMind)
## Events of the rules become light, sound and a moment of stillness in _happened(). Nothing here can change who wins.

signal over(winner: int)               # 0 left, 1 right, -1 nobody
signal happened(e: Dictionary)         # an event of the rules, after it was shown

const NEAR: float = 1.42               ## how much closer than the painted place the picture is
const FEET: float = 0.86               ## part of the picture above their feet
const SLOW_DODGE: float = 0.85         ## the world after a dodge at the last moment: only a little slower
const RINGS: Array[String] = ["on_metal_2 +1 x1.5 | on_metal_1 -4 x2.2 @3", "on_metal_2 +1 x1.68 | on_metal_1 -4 x2.0 @3", "on_metal_2 +1 x1.33 | on_metal_1 -4 x2.4 @3", "on_metal_2 +1 x2.0 | on_metal_1 -4 x1.8 @3"]

var how: Dictionary = {}
var sim: TduFight
var minds: Array = [null, null]
var control: Array[Callable] = [Callable(), Callable()]
var waits: Array[Callable] = []         # called in every step in which the rules stand still, so that no tap is lost
var fighters: Array[TduFighter] = []
var view: ActPixelView
var pace: ActPace                      # keeps it at its speed on a phone
var place: WldPlace
var signs: WldSigns
var camera: ActCamera
var fx: TduFx
var hud: TduHud
var counted: Dictionary = {}           ## "0 repel": how often who did what
var shows_bars: bool = true
var thuds: int = 0                     # how often somebody was knocked flat
var _shown: int = 0                    # steps of the end of a match in which the winner is looked at
var _drop: float = 0.0                 # the picture jumps with whoever comes down, 1 to 0
var aside: float = 0.0                 ## px of 1920 that everything is seen further right: room for a menu
var runs: bool = true                  ## false: the menu lies over it
var _zoom: float = NEAR
var _done: bool = false
var _swings: Array[bool] = [false, false]


static func of(what: Dictionary) -> TduStage:
	var s := TduStage.new()
	s.how = what
	return s


## Which of the book.
func stage() -> String:
	return how.get("stage", TduBook.STAGES.keys()[0])


func _ready() -> void:
	PntSkin.thrifty = true                               # several steps for one picture: he is laid once, for the one that is seen
	ActStep.sparing = true
	PntSkin.weak(ActPace.now() >= 2)
	WldPlace.still_sky = ActPace.now() >= 1
	view = ActPixelView.new(Vector2i(1920, 1080))
	view.widest = WIDEST
	add_child(view)
	var where: Dictionary = TduBook.STAGES[stage()]
	var level_ := WldLevel.open(where.path + "/level.txt")
	level_.ledges.clear()
	var floor_y := INF
	var ground := WldGround.of(level_)
	for x in range(-int(where.half * TduBook.PX), int(where.half * TduBook.PX) + 1, 40):
		floor_y = minf(floor_y, ground.way(where.x + x))
	ground.free()
	for one: Array in where.boards:                       # planks over their heads: the place paints them, the rules carry them
		var y := roundf(floor_y - one[2] * TduBook.PX)
		level_.ledges.append({"from": where.x + (one[0] - one[1]) * TduBook.PX, "to": where.x + (one[0] + one[1]) * TduBook.PX, "y": y, "y2": y, "wears": "wood"})
	place = WldPlace.open(view.world, where.path, {"lamps": true, "level": level_, "beside": (WIDEST - 1920) * 0.5})
	if where.has("hour"):
		place.hour = where.hour
	signs = WldSigns.over(place, {"numbers": false, "counter": false, "health": false, "tall": TduBook.REMI})
	view.world.add_child(ActJuice.new())
	var level := int(how.get("level", 2))
	sim = TduBook.sim(how.left, how.right, level, int(how.get("number", randi() % 100000 + 1)), stage())
	if how.get("two", false):                            # two people: the same for both
		sim.fighters[1].data = TduBook.fighter(how.right)
		sim.window = PackedInt32Array([7, 7])
	minds = [TduMind.new(int(how.get("left_level", 3)), sim.rng + 7), TduMind.new(level, sim.rng)]
	for i in 2:
		var f := TduFighter.enter([how.left, how.right][i], sim, i)
		f.stage_x = where.x
		f.floor_y = floor_y
		view.world.add_child(f)
		f.dress(1.5 if RenderingServer.get_rendering_device() == null else 1.6)
		f.moved.connect(_told.bind(f))
		fighters.append(f)
	fx = TduFx.new()
	fx.fighters = fighters
	fx.sim = sim
	view.world.add_child(fx)
	camera = ActCamera.new()
	view.world.add_child(camera)
	process_physics_priority = 104                       # after the camera, the place and the signs
	pace = ActPace.on(view, _paces)
	hud = TduHud.new()
	hud.stage = self
	hud.visible = shows_bars
	add_child(hud)
	for f in fighters:
		if how.get("comes", false):
			f.comes = TduComes.new(f)
		f.follow()
	_look(true)


## 0: everything. From 1 on the sky stands still for a moment at a time (from the next room on). From 2 on smaller figures, laid in every second step. 3: no weather, no haze.
func _paces(level: int) -> void:
	if (level >= 2) != PntBody.weak:
		PntSkin.weak(level >= 2)
	if place.spares != (level >= 3):
		place.spares = level >= 3


func _exit_tree() -> void:
	PntSkin.thrifty = false                              # other games of the arcade ask for themselves
	ActStep.sparing = false
	WldPlace.still_sky = false
	PntSkin.weak(false)
	PntSkin.by_itself = true
	ActStep.reset()


func _physics_process(_delta: float) -> void:
	if runs and coming():
		if ActStep.running():
			_come()
	elif runs and (ActStep.running() or sim.fighters.any(func(b: FightBody) -> bool: return b.pause > 0)):
		_step()
	elif runs:
		for one in waits:
			one.call()
	fx.step(ActStep.running())
	place.visible = fx.blaze == 0              # one colour of paint, the two, and nothing else
	_look(false)


## Before the first round, if `how.comes`: each comes in his own way (tdu_comes.gd). Whoever is in a hurry presses anything: arrive().
func coming() -> bool:
	return fighters[0].comes != null


func arrive() -> void:
	for f in fighters:
		if f.comes != null:
			f.comes.ends()
			f.comes = null
			f.follow()


func _come() -> void:
	for f in fighters:
		f.comes.step()
		f.follow()
		f.comes.shows(self)
	if fighters[0].comes.over():
		arrive()


func _step() -> void:
	var held: Array[int] = [0, 0]
	for i in 2:
		held[i] = int(control[i].call()) if control[i].is_valid() else (minds[i] as TduMind).think(sim, i)
	sim.step(held[0], held[1])
	for e in sim.events:                                 # first who met whom, so that the picture of this step is the right one
		if e.id == "repel":
			var d := fighters[1 - e.who]
			d.repels += 1
			d.counts_row()
			d.met = true
			d._met_t = -1
			d.met_side = TduFighter.SIDES[mini(sim.fighters[e.who].data.get_move(e.move).level, 4)]
			d.ends_row = not e.get("shot", false) and sim.fighters[e.who].data.get_move(e.move).weight >= 3
	for f in fighters:
		f.follow()
	for f in fighters:
		if f.doll != null:
			_doll(f)
	for f in fighters:
		_thuds(f)
		_wins(f, fighters[1 - f.body.who])
	for e in sim.events:
		_happened(e)
		happened.emit(e)
	_finish()
	if sim.phase_id == FightSim.OVER and not _done:
		_shown += 1
		if sim.winner >= 0 and _shown < SHOWS:         # first everybody looks at who has won
			return
		_done = true
		over.emit(sim.winner)


## What a fighter tells: skills begin their picture in the step in which they land.
func _told(what: String, tale: Dictionary, f: TduFighter) -> void:
	if what == "swing":
		var entry := TduBook.entry(tale.move)
		if entry.has("fx"):
			fx.skill(f, entry)
			signs.bits.puff(f.position, Vector2(-f.facing * 3.0, -0.8), 0.7, "wood")
		else:
			fx.swing(f, tale.weight)
	elif what in ["dash", "jump", "land"]:
		signs.bits.puff(f.position, Vector2(-f.facing * (3.0 if what == "dash" else 0.5), -0.7), 0.6, "wood")


## Knocked off his feet, and now flat on the floor: a smaller thud than that of the end.
func _thuds(f: TduFighter) -> void:
	if f.body.state != FightBody.State.DOWN or f.body.t != FLAT or f.doll != null or sim.finish_by >= 0:
		return
	thuds += 1
	fx.slam(f.position, 0.6)
	ActJuice.shake(0.42)
	f.jolted()
	SndLayers.play("land", {"weight": 4, "speed": 11.0}, f.position)
	SndLayers.play("hit", {"weight": 2, "material": "wood"}, f.position)


func _happened(e: Dictionary) -> void:
	counted["%d %s" % [e.who, e.id]] = counted.get("%d %s" % [e.who, e.id], 0) + 1
	var by := fighters[e.who]
	var to := fighters[1 - e.who]
	var where := by.at(e.x, e.y)
	var way := Vector2(signf(to.position.x - by.position.x), 0.0)
	match e.id:
		"hit", "counter", "block" when sim.finish_by < 0:
			var hit: bool = e.id != "block"
			var push := (way + Vector2(0, -0.4 if e.level > 2 else -0.1)).normalized()
			if by.body.state == FightBody.State.ATTACK and by.body.move().id == e.move:
				by.is_in_it()                      # blade and stroke are where they hit, and stay there while the world stands still
				fx.reaches(by)
			if hit:
				to.flash = 4
				to.row = 0
				to.struck_by(e.level, way.x)
				fx.splat(where, push, e.level, by)
				hud.hurts(to.body.who, e.level)
			ActStep.freeze(sim.rules.pause_steps[e.level] if hit else mini(sim.rules.pause_steps[e.level], 7))
			by.tell("hit", {"move": e.move, "weight": e.level, "at": where, "push": push, "result": "hit" if hit else "block", "other": to, "combo": e.get("combo", 1)})
			if hit:
				by.strikes_with(e.level)
				ActJuice.push(push * (2.0 + e.level * 2.4))
				ActJuice.shake(0.09 * e.level)
				signs.bits.strike(where, push, e.level)
				to.tell("hurt", {"weight": e.level, "at": where, "push": push, "damage": e.get("damage", 1)})
				_matter(by, e.move, where, push)
			else:
				signs.bits.bow(where, -way.x, WldSigns.COLD, Color("2e3148"))
				signs.bits.chips(where, Vector2(way.x, -0.5), 2, "metal")
		"armor":
			ActStep.freeze(5)
			fx.clash(where, 0.5)
			SndLayers.play("hit", {"result": "block", "weight": 2}, where)
		"repel":                               # `who` struck; the other one sends it back
			where = by.at(e.x, e.y) if e.get("shot", false) else Vector2((by.position.x + to.position.x) * 0.5, minf(where.y, to.position.y - TduBook.REMI * 0.45))
			to.met_at = where
			by.struck_by(e.level, -way.x)
			fx.breaks(by, -way)
			to.strikes_with(1)
			ActStep.freeze(e.stop)
			SndLayers.play("ring", {}, where, {"ring": RINGS[to.repels % RINGS.size()]})
			fx.clash(where, 1.25 if e.level > 2 else 0.95)
			ActJuice.push(Vector2(-way.x * 7.0, -2.0))
			ActJuice.shake(0.16)
			by.tell("hit", {"move": e.move, "weight": mini(e.level + 1, 4), "at": where, "push": way, "result": "parry", "other": to, "combo": 1})
			hud.call_out("SENT BACK" if e.get("shot", false) else "DEFLECT" if to.row < 2 else "DEFLECT x%d" % to.row, to.body.who, 30)
			if e.level > 2:
				ActStep.slow(12, 0.6)
		"sway":
			var f := fighters[e.who]
			f.skin_.body.leave(Vector2(0.12 * -f.facing, 0.0))
			f.strikes_with(2)
			ActStep.slow(26, SLOW_DODGE)
			SndLayers.play("dash", {}, where)
			signs.bits.puff(f.position, Vector2(-f.facing * 4.0, -0.6), 0.7, "wood")
			hud.call_out("DODGE", e.who, 30)
		"last":
			hud.last(e.who)
			ActStep.slow(30, 0.4)
		"finish":
			hud.scene(e.who, TduBook.end_of(by.id).name)
		"broken":
			hud.call_out("OPEN!", e.who, 50)
			ActStep.freeze(TduBook.POSTURE.break_stop)
			ActJuice.shake(0.55)
			fx.clash(where, 1.7)
			SndLayers.play("hit", {"result": "parry", "weight": 4}, where)
		"jump2":
			fx.puff_ring(by.position)
			by.tell("jump", {"kind": "air"})
		"shot":
			SndLayers.play("dash", {}, where)
		"clash":
			fx.clash(where, 1.3)
			ActStep.freeze(6)
			SndLayers.play("hit", {"result": "parry", "weight": 3}, where)
		"super":
			hud.great(e.who, TduBook.entry(e.move).name)
			SndLayers.play("hit", {"result": "parry", "weight": 2}, where)
		"throw", "tech":
			SndLayers.play("dash", {}, where)
		"round":
			signs.bits.puff(by.position, Vector2(-by.facing * 2.0, -0.5), 0.8, "wood")      # the last stroke of FIGHT! falls now (tdu_hud.gd): both start from the ground
			signs.bits.puff(to.position, Vector2(-to.facing * 2.0, -0.5), 0.8, "wood")
		"ko":                                  # here `who` is the one who fell
			if by.doll == null:                    # the last blow of a finishing move has already sent him off
				by.doll = TduDoll.new(by, -signf(to.position.x - by.position.x), sim.last[e.who] == 3)
				if sim.last[e.who] != 3:           # the last blow holds longer than any other, and then he is gone
					ActStep.freeze(LAST)
					ActJuice.shake(0.95)
					fx.splat(where if e.y > 0 else by.position + Vector2(0, -by.skin_.tall * 0.55), Vector2(-signf(to.position.x - by.position.x), -0.2), 4, to)
			hud.ko()


## The other one lies still: whoever stands shows that he has won, in his own colour.
func _wins(f: TduFighter, beaten: TduFighter) -> void:
	if f.win == null:
		if beaten.doll == null or beaten.doll.lies < 14 or f.doll != null or sim.finish_by >= 0 or sim.flies(f.body):
			return
		f.win = TduWins.new(f)
	if not f.win.step():
		return
	var c := fx.matter_of(f)
	var top := f.position + Vector2(f.facing * 0.15, -1.05) * f.skin_.tall
	ActJuice.shake(0.2)
	SndLayers.play("hit", {"result": "parry", "weight": 2}, f.position)
	match str(f.one.matter):
		"water":                                  # ice grows round her feet
			for k in 7:
				var way := -1.0 if k % 2 == 0 else 1.0
				fx.spikes.append({"at": f.position + Vector2(way * (62.0 + 26.0 * (k >> 1)), 6.0), "high": 150.0 - 24.0 * (k >> 1), "lean": way * (0.12 + 0.13 * (k >> 1)), "age": -(k >> 1) * 2, "lives": 700, "far": k % 3 != 0})
			fx.shards(top, Vector2(0, -7), 12)
		"flame", "bait":                       # their lamps answer
			fx.clash(f.tip(), 0.9)
			fx.drops(f.tip(), Vector2(0, -7), 26, c[0])
			fx.drops(f.tip(), Vector2(0, -5), 14, c[1])
			signs.bits.puff(f.position, Vector2(0, -0.8), 1.2, "wood")
		"coin":
			fx.drops(top, Vector2(0, -6), 14, c[0])
			SndBox.play("coin", f.position, 0.0)
		_:
			fx.drops(top, Vector2(0, -10), 34, c[0])
			fx.drops(top, Vector2(0, -8), 16, c[2])


## What the rag doll meets.
func _doll(f: TduFighter) -> void:
	for one in f.doll.said:
		match one.what:
			"slam":                            # one weight, one thud
				ActStep.freeze(SLAM)
				ActJuice.shake(0.95)
				_drop = 0.0 if ActJuice.calm else 1.0
				fx.slam(one.at)
				fighters[1 - f.body.who].jolted()
				for side: float in [-1.0, 1.0]:
					signs.bits.puff(one.at + Vector2(side * 105, 0), Vector2(side * 11.0, -1.4), 1.7, "wood")
				SndLayers.play("hit", {"weight": 4, "material": "wood"}, one.at)
				SndLayers.play("land", {"weight": 4, "speed": 14.0}, one.at)
			"bump":
				SndLayers.play("land", {"weight": 1, "speed": 5.0}, one.at)
			"knees":
				ActJuice.shake(0.15)
				signs.bits.puff(one.at, Vector2(0, -0.6), 0.6, "wood")
				SndLayers.play("land", {"weight": 2, "speed": 7.0}, one.at)


## A skill leaves its matter on whom it hits.
func _matter(by: TduFighter, move: String, where: Vector2, push: Vector2) -> void:
	if not TduBook.entry(move).has("fx"):
		return
	if move in ["nerin_lance", "nerin_great"]:
		fx.shards(where, push * 11.0, 24)
	else:
		fx.drops(where, push * 12.0, 26, fx.matter_of(by)[0])


## The finishing move of whoever won: tdu_ends.gd.
func _finish() -> void:
	if sim.finish_by >= 0:
		TduEnds.play(self, fighters[sim.finish_by], fighters[1 - sim.finish_by], fighters[sim.finish_by].body.t)


## Both stay in the picture. The place wants a camera as large as its painting, so the nearer picture is a part of that: zoom and offset.
const FLAT: int = 5                        ## steps from the end of a fall until all of him lies on the floor
const SHOWS: int = 80                      ## steps for the winner alone, when the match is decided
const LAST: int = 20                       ## steps everything stands still at the blow that ends a round
const SLAM: int = 9                        ## and when he comes down
const WIDEST: int = 2600                   ## px the picture grows to on a wide phone; who is seen how big stays the same
const DROP: float = 26.0                   ## px the picture drops with him
const LYING: float = 1.62                 ## how near the picture goes to whoever is beaten
const WINNER: float = 1.8                  ## and how near to whoever has won the match
const HEAD_ROOM: float = 290.0           ## px from the middle of whoever lies there to the edge of the picture: his head


func _look(at_once: bool) -> void:
	var middle := (fighters[0].position + fighters[1].position) * 0.5
	var gap := absf(fighters[0].position.x - fighters[1].position.x)
	if coming():                               # wide while they come, and then nearer
		middle = (fighters[0].at(sim.fighters[0].x, 0) + fighters[1].at(sim.fighters[1].x, 0)) * 0.5
		gap = 2000.0 if fighters[0].comes.clock < 46 else 600.0
	var near := clampf(1920.0 / maxf(gap + 620.0, 1000.0), 1.24, 1.66)
	if sim.finish_by >= 0:
		near = 1.72
	for f in fighters:                         # nearer to whoever lies there, but the winner stays to be seen
		if f.doll != null and f.doll.lies >= 0 and sim.finish_by < 0:
			var other := fighters[1 - f.body.who].position.x - f.position.x
			near = clampf(1920.0 / (absf(other) + HEAD_ROOM + 170.0), 1.0, LYING)
			var half := 960.0 / near
			middle.x = f.position.x + signf(other) * clampf(absf(other) + 170.0 - half, 60.0, half - HEAD_ROOM)
	if sim.phase_id == FightSim.OVER and sim.winner >= 0:       # the match is decided: only the winner now
		near = WINNER
		middle.x = fighters[sim.winner].position.x
	var high := 0.0
	for b in sim.fighters:                     # where a jump will end, not where it is: the picture is there first
		high = maxf(high, (b.y + (b.vy * b.vy / (2.0 * sim.rules.gravity) if b.vy > 0 and b.state != FightBody.State.HELD else 0.0)) * TduBook.PX)
	for f in fighters:                         # and where the rag doll flies
		if f.doll != null and f.doll.lies < 0:
			high = maxf(high, f.doll.peak * 0.55)
	if sim.finish_by >= 0:                     # as near as the highest moment of the scene allows, from its first step on
		near = minf(near, 1080.0 * FEET / (TduEnds.highest(fighters[sim.finish_by].id) * TduBook.PX + 430.0))
	near = clampf(near, 1.0, maxf(1080.0 * FEET / (high + 500.0), 1.0))       # whoever stands on a board stays in the picture
	_zoom = near if at_once else lerpf(_zoom, near, 0.12 if sim.finish_by >= 0 or near < _zoom else 0.08 if sim.phase_id == FightSim.OVER else 0.05)
	var seen := Vector2(view.size) / _zoom
	var whole := Vector2(middle.x - 960.0, fighters[0].floor_y - 1080.0 * 0.80)
	var goal := whole if at_once else camera.exact.lerp(whole, 0.14)
	goal.y = whole.y
	camera.exact = goal
	camera.corner = Vector2i(goal.floor())
	camera.zoom = Vector2.ONE * _zoom
	_drop *= -0.62 if absf(_drop) > 0.02 else 0.0
	camera.offset = Vector2((1920.0 - seen.x) * 0.5 - aside / _zoom, 1080.0 * 0.80 - seen.y * FEET - _drop * DROP)
	camera.force_update_scroll()
