class_name CasPlay
extends RefCounted
## What both ways through the house have in common: a hero, a stage that is built anew for each room, and the buttons.

const DEATH_STEPS: int = 100

var game: CasGame
var stage: CasStage
var hero: CasHero
var dead_t: int = 0


func setup(g: CasGame, which: String) -> void:
	game = g
	hero = CasHero.new()
	hero.learn(which)
	hero.control = _buttons
	hero.threw.connect(_threw)
	hero.skill.connect(_skill)
	hero.low_wax.connect(func() -> void: SndBox.play("block"))
	hero.jumped.connect(func(_k: String) -> void: SndBox.play("jump", hero.position, 0.1))
	hero.landed.connect(func(v: float) -> void:
		if v > 3.0:
			SndBox.play("step", hero.position))
	hero.dashed.connect(func(k: String) -> void: SndBox.play("whoosh" if k == "rise" else "dash", hero.position))
	hero.attacked.connect(func(n: String) -> void:
		if n != "throw":
			SndBox.play("slash" if CasArms.of_attack(n) != "maul" else "whoosh", hero.position, 0.12))
	hero.was_hurt.connect(func(_d: int) -> void:
		SndBox.play("hurt", hero.position)
		ActJuice.shake(0.35))
	hero.healed.connect(func(_n: int) -> void: SndBox.play("heal", hero.position))
	hero.parried.connect(func(_f: Node) -> void: SndBox.play("catch", hero.position))
	hero.died.connect(func() -> void:
		SndBox.play("ko", hero.position)
		SndBox.stop_music(1.0)
		ActStep.slow(50, 0.33)
		dead_t = 1)


## A bot can hold the buttons instead (CasGame.bot).
func _buttons() -> int:
	return game.bot.call() if game.bot.is_valid() else ActInput.read()


## Leaves the old room and makes the new one around the hero.
func new_stage(r: CasRooms.Room, zone: String, broken: Array, foes: Array, things: Array[Dictionary], power: Vector2) -> void:
	if hero.get_parent() != null:
		hero.get_parent().remove_child(hero)
	if is_instance_valid(stage):
		stage.free()
	ActStep.reset()
	stage = CasStage.new()
	stage.harm_out = harm_out
	stage.harm_in = harm_in
	stage.things = things
	game.view.world.add_child(stage)
	stage.build(r, zone, hero, broken, foes, power)
	stage.exit.connect(leave)
	stage.beaten.connect(beaten)
	stage.candle_out.connect(candle_out)
	stage.took.connect(took)
	stage.picked.connect(picked)
	stage.wall_broke.connect(wall_broke)
	stage.lord_met.connect(lord_met)


func throw_it(id: String) -> bool:
	if id == "guard":
		if hero.on_floor and hero.can("attack"):
			hero.go("parry")
			return true
		return false
	return hero.throw(id)


func end() -> void:
	if is_instance_valid(hero) and hero.get_parent() != null:
		hero.get_parent().remove_child(hero)
	hero.free()
	if is_instance_valid(stage):
		stage.free()


## One step of play. The modes add to it.
func step() -> void:
	if dead_t > 0:
		dead_t += 1
		if dead_t == DEATH_STEPS:
			lost()
		return
	var up := hero.held & ActInput.UP != 0
	if up and not _up_before and hero.st == "stand":
		var spot := stage.near_spot()
		if not spot.is_empty():
			use(spot)
	_up_before = up


var _up_before: bool = true


## Where to go for the goal, see CasRoute.next. Searched again only when the room, the goal or the skills change.
func way() -> Dictionary:
	var to := goal()
	if to.get("room", "") == "":
		return {}
	var key := "%d %s %d" % [stage.get_instance_id(), to.room, _skills()]
	if key != _way_of:
		_way_of = key
		_way = route(to)
	return _way


var came: String = ""                        # the door or place by which the hero came into this room
var _way: Dictionary = {}
var _way_of: String = ""


# ---- what the modes do

func _skills() -> int: return 0

func harm_out(_foe: ActFoe, _hit: Dictionary) -> void: pass
func harm_in(damage: int) -> int: return damage
func leave(_side: int, _k: int) -> void: pass
func beaten(_foe: ActFoe) -> void: pass
func candle_out(_at: Vector2) -> void: pass
func took(_thing: Dictionary) -> void: pass
func picked(_drop: Dictionary) -> void: pass
func wall_broke(_cell: Vector2i) -> void: pass
func lord_met(_boss: ActBoss) -> void: pass
func use(_spot: Dictionary) -> void: pass
func lost() -> void: pass
func flask() -> void: pass
func pause_rows() -> Array: return []
func goal() -> Dictionary: return {}         # {"text", "room"}
func route(_to: Dictionary) -> Dictionary: return {}
func draw_hud(_on: CanvasItem) -> void: pass
func draw_map(_on: CanvasItem) -> void: pass
func _threw(_id: String) -> void: pass
func _skill(_i: int) -> void: pass
