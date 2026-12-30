class_name TduStage
extends Node
## One duel: a painted place, two of the five, the rules in every step, and what one sees and hears of them.
##   var stage := TduStage.of({"left": "remi", "right": "toll_keeper", "stage": "toll", "level": 2})      add_child(stage)
##   stage.control = [func() -> int: ..., func() -> int: ...]        buttons of the rules for each; not valid: the computer fights for him (TduMind)
## Events of the rules become light, sound and a moment of stillness in _happened(). Nothing here can change who wins.

signal over(winner: int)               # 0 left, 1 right, -1 nobody

const NEAR: float = 1.42               ## how much closer than the painted place the picture is
const FEET: float = 0.86               ## part of the picture above their feet
const SLOW_DODGE: float = 0.85         ## the world after a dodge at the last moment: only a little slower
const RINGS: Array[String] = ["on_metal_2 +1 x1.5 | on_metal_1 -4 x2.2 @3", "on_metal_2 +1 x1.68 | on_metal_1 -4 x2.0 @3", "on_metal_2 +1 x1.33 | on_metal_1 -4 x2.4 @3", "on_metal_2 +1 x2.0 | on_metal_1 -4 x1.8 @3"]

var how: Dictionary = {}
var sim: TduFight
var minds: Array = [null, null]
var control: Array[Callable] = [Callable(), Callable()]
var fighters: Array[TduFighter] = []
var view: ActPixelView
var place: WldPlace
var signs: WldSigns
var camera: ActCamera
var fx: TduFx
var hud: TduHud
var counted: Dictionary = {}           ## "0 repel": how often who did what
var shows_bars: bool = true
var runs: bool = true                  ## false: the menu lies over it
var _zoom: float = NEAR
var _done: bool = false
var _swings: Array[bool] = [false, false]


static func of(what: Dictionary) -> TduStage:
	var s := TduStage.new()
	s.how = what
	return s


func _ready() -> void:
	view = ActPixelView.new(Vector2i(1920, 1080))
	add_child(view)
	var where: Dictionary = TduBook.STAGES[how.get("stage", "toll")]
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
	place = WldPlace.open(view.world, where.path, {"lamps": true, "level": level_})
	if where.has("hour"):
		place.hour = where.hour
	signs = WldSigns.over(place, {"numbers": false, "counter": false, "health": false, "tall": TduBook.REMI})
	view.world.add_child(ActJuice.new())
	var level := int(how.get("level", 2))
	sim = TduBook.sim(how.left, how.right, level, int(how.get("number", randi() % 100000 + 1)), how.get("stage", "toll"))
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
	hud = TduHud.new()
	hud.stage = self
	hud.visible = shows_bars
	add_child(hud)
	for f in fighters:
		f.follow()
	_look(true)


func _exit_tree() -> void:
	ActStep.reset()


func _physics_process(_delta: float) -> void:
	if runs and (ActStep.running() or sim.fighters.any(func(b: FightBody) -> bool: return b.pause > 0)):
		_step()
	fx.step(ActStep.running())
	_look(false)


func _step() -> void:
	var held: Array[int] = [0, 0]
	for i in 2:
		held[i] = int(control[i].call()) if control[i].is_valid() else (minds[i] as TduMind).think(sim, i)
	sim.step(held[0], held[1])
	for e in sim.events:                                 # first who met whom, so that the picture of this step is the right one
		if e.id == "repel":
			var d := fighters[1 - e.who]
			d.repels += 1
			d.met = true
			d._met_t = -1
			d.met_side = TduFighter.SIDES[mini(sim.fighters[e.who].data.get_move(e.move).level, 4)]
			d.ends_row = not e.get("shot", false) and sim.fighters[e.who].data.get_move(e.move).weight >= 3
	for f in fighters:
		f.follow()
	for e in sim.events:
		_happened(e)
	_finish()
	if sim.phase_id == FightSim.OVER and not _done:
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
			to.strikes_with(1)
			ActStep.freeze(e.stop)
			SndLayers.play("ring", {}, where, {"ring": RINGS[to.repels % RINGS.size()]})
			fx.clash(where, 1.25 if e.level > 2 else 0.95)
			ActJuice.push(Vector2(-way.x * 7.0, -2.0))
			ActJuice.shake(0.16)
			by.tell("hit", {"move": e.move, "weight": mini(e.level + 1, 4), "at": where, "push": way, "result": "parry", "other": to, "combo": 1})
			hud.call_out("SENT BACK" if e.get("shot", false) else "DEFLECT", to.body.who, 26)
			if e.level > 2:
				ActStep.slow(12, 0.6)
		"sway":
			var f := fighters[e.who]
			f.skin_.body.leave(Vector2(0.12 * -f.facing, 0.0))
			f.strikes_with(2)
			ActStep.slow(26, SLOW_DODGE)
			SndLayers.play("dash", {}, where)
			signs.bits.puff(f.position, Vector2(-f.facing * 4.0, -0.6), 0.7, "wood")
			hud.call_out("DODGE", e.who, 26)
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
			if sim.finish_by < 0:
				ActStep.slow(50, 0.4)
			ActJuice.shake(0.7)
			hud.ko()


## A skill leaves its matter on whom it hits.
func _matter(by: TduFighter, move: String, where: Vector2, push: Vector2) -> void:
	if not TduBook.entry(move).has("fx"):
		return
	if move in ["nerin_lance", "nerin_great"]:
		fx.shards(where, push * 11.0, 24)
	else:
		fx.drops(where, push * 12.0, 26, fx.matter_of(by)[0])


## The finish: he winds up in silence, passes through, and only then the blow is seen.
func _finish() -> void:
	if sim.finish_by < 0:
		return
	var by := fighters[sim.finish_by]
	var to := fighters[1 - sim.finish_by]
	var chest := to.position + Vector2(0, -to.size.y * 0.55)
	var way := Vector2(sim.finish_way, 0)
	match by.body.t:
		28:
			ActStep.freeze(14)
			fx._line(chest + Vector2(-430 * way.x, 34), chest + Vector2(520 * way.x, -40), 74.0, fx.matter_of(by)[0], 46, 3)
			fx._line(chest + Vector2(-400 * way.x, 30), chest + Vector2(480 * way.x, -34), 26.0, Color.WHITE, 38, 3, true)
			SndLayers.play("hit", {"weight": 4, "material": "metal"}, chest)
			ActJuice.shake(0.4)
		52:
			to.flash = 4
			to.struck_by(4, way.x)
			ActStep.freeze(8)
			ActStep.slow(34, 0.5)
			signs.bits.strike(chest, way, 4)
			fx.splat(chest, way, 4, by)
			hud.hurts(to.body.who, 4)
			fx.drops(chest, way * 13.0, 40, fx.matter_of(by)[0])
			SndLayers.play("hit", {"weight": 4, "material": "cloth"}, chest)
			ActJuice.shake(0.5)


## Both stay in the picture. The place wants a camera as large as its painting, so the nearer picture is a part of that: zoom and offset.
func _look(at_once: bool) -> void:
	var middle := (fighters[0].position + fighters[1].position) * 0.5
	var gap := absf(fighters[0].position.x - fighters[1].position.x)
	var near := clampf(1920.0 / maxf(gap + 620.0, 1000.0), 1.24, 1.66)
	if sim.finish_by >= 0:
		near = 1.72
	var high := 0.0
	for b in sim.fighters:                     # where a jump will end, not where it is: the picture is there first
		high = maxf(high, (b.y + (b.vy * b.vy / (2.0 * sim.rules.gravity) if b.vy > 0 and b.state != FightBody.State.HELD else 0.0)) * TduBook.PX)
	near = clampf(near, 1.0, maxf(1080.0 * FEET / (high + 500.0), 1.0))       # whoever stands on a board stays in the picture
	_zoom = near if at_once else lerpf(_zoom, near, 0.12 if sim.finish_by >= 0 or near < _zoom else 0.05)
	var seen := Vector2(1920, 1080) / _zoom
	var whole := Vector2(middle.x - 960.0, fighters[0].floor_y - 1080.0 * 0.80)
	var goal := whole if at_once else camera.exact.lerp(whole, 0.14)
	goal.y = whole.y
	camera.exact = goal
	camera.corner = Vector2i(goal.floor())
	camera.zoom = Vector2.ONE * _zoom
	camera.offset = Vector2((1920.0 - seen.x) * 0.5, 1080.0 * 0.80 - seen.y * FEET)
	camera.force_update_scroll()
