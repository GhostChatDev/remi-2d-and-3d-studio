class_name DuelEye
extends Node
## The camera of a duel: both of them in the picture, a little nearer than usual; a small press towards the final stroke, and slowly back.
##   DuelEye.watch(hero);  eye.foe = foe (null: the usual picture)

const NEARER: float = 1.42                 # while they duel
const PRESS: float = 1.60                  # the final stroke
const PUSH: float = 0.022                  # of a repel, gone in some steps
const FROM: float = 3.2                    # body heights between them in which it is a duel
const SPARE: Vector2 = Vector2(150, 150)   # px that a place paints beyond the picture (WldPlace.EDGE)
const FEET: float = 0.74                   # how far down the picture they stand

var hero: CmbHero
var foe: CmbFoe = null
var calm: bool = false                     # no press and no push, only both in the picture
var zoom: float = 1.0
var _at: Vector2 = Vector2.INF
var _press: int = 0
var _pushed: float = 0.0


static func watch(who: CmbHero) -> DuelEye:
	var e := DuelEye.new()
	e.hero = who
	e.process_physics_priority = 102           # after the camera (100) and the place that follows it (101)
	who.camera_wish.connect(func(what: String, _where: Vector2, steps: int) -> void:
		if what == "final_stroke":
			e._press = steps + 14)
	who.repelled.connect(func(_h: Dictionary, chain: int, _a: Vector2) -> void: e._pushed = 1.0 + 0.2 * mini(chain, 4))
	return e


func is_duel() -> bool:
	return is_instance_valid(foe) and absf(foe.position.x - hero.position.x) < FROM * hero.feel.size.y and (foe.st != "dead" or _press > 0 or foe.t < 160)


func _physics_process(_delta: float) -> void:
	var c := ActWorld.camera as ActCamera
	if c == null or not is_instance_valid(hero):
		return
	var on := is_duel()
	var goal := 1.0
	if on:
		goal = PRESS if _press > 0 and not calm else NEARER
	_press = maxi(_press - 1, 0)
	zoom = lerpf(zoom, goal, 0.16 if _press > 0 and not calm else 0.045)
	_pushed *= 0.82
	var all := zoom + (0.0 if calm else PUSH * _pushed)
	var usual := c.position + Vector2(c.size) * 0.5
	var mid := usual
	if on:
		mid = Vector2((hero.position.x + foe.position.x) * 0.5, maxf(hero.position.y, foe.position.y) - (FEET - 0.5) * c.size.y / all)
		if hero.position.y < foe.position.y - 40.0:
			mid.y -= (foe.position.y - hero.position.y) * 0.25
	if _at == Vector2.INF:
		_at = usual
	_at = _at.lerp(mid, 0.10 if on else 0.14)
	if zoom < 1.004 and not on and _at.distance_to(usual) < 3.0:
		c.zoom = Vector2.ONE
		_at = usual
		return
	c.zoom = Vector2.ONE * all
	var half := Vector2(c.size) * 0.5 / all
	var shake := c.position - c.exact
	_at = _at.clamp(c.position + half - SPARE, c.position + Vector2(c.size) - half + SPARE)      # never beyond the picture that the place has painted for this step
	c.position = _at - half + shake
	c.force_update_scroll()
