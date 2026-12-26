class_name MapFoe
extends CmbFoe
## The foes of this game, on kit combo: nibblers run in, bite and hop back; the old one leads them; flitters dive in a bow. Numbers: data/foes.json.
##   MapFoeCrowd.lead(scene)                                       once, after CmbScene.make: the crowd with a leader, warnings, room for everybody
##   MapFoe.put(scene, "nibbler", Vector2(1200, 900))              one, painted
##   (scene.crowd as MapFoeCrowd).come(5, [left, right])           a wave of five in mixed sizes; signal beaten as in kit combo
## Others may ask:  brave (its leader stands), scared (steps it runs away), foe.roar()

signal roared(foe: MapFoe)
signal bit(foe: MapFoe, got_him: bool)

const LEAP_FROM: float = 0.22          # part of a bite after which the mouth can hit
const SHUT: float = 0.62               # and when it is shut
const TEETH: float = 0.86
const HIT_BY_BOW: Vector2 = Vector2(0.16, 0.86)      # part of the dive in which it hits
const NEARER: float = 0.11             # body heights between who stands nearest and who stands farthest
const LEAPS: float = 2.2              # so much farther it bites from when one of its friends is in its way: it leaps over that one
const FAR: float = 1.9                 # body heights to him from which it hops over what is in its way
const HOPS: float = 1.2                # so far
const PATIENT: int = 14                # steps it stands before a wall until it does
const ROTOR: float = 1.02              # body heights over his feet: there his whirligig turns, and that draws them
const DRAWN: float = 3.4               # from so far

static var _folder: String = ""
static var _manners: Dictionary = {}

var manner: Dictionary = {}
var brave: bool = false
var scared: int = 0
var stuck: bool = false                # its teeth are in the ground
var got_him: bool = false              # the bite that runs, or ran last, has hit
var slipped: bool = false              # he rolled through it
var bow: Array[Vector2] = []           # the way of a dive: from, bend, to
var nature: float = 0.0                # 0 to 1: its own, so that no two do the same in the same step
var lane: Vector2 = Vector2.INF          # somebody leads it there (MapRide): then it does nothing else
var lane_fast: float = 4.0               # px a step
var _roars: int = 0
var _blocked: int = 0
var _sight: float = 0.0
var _long: float = 1.0                 # how much farther than usual this leap goes
var _half: bool = false


## The folder of the game, wherever it lies in a project.
static func at_home(what: String = "") -> String:
	if _folder == "":
		_folder = (MapFoe as Script).resource_path.get_base_dir().get_base_dir()
	return _folder.path_join(what) if what != "" else _folder


static func file() -> String:
	return at_home("data/foes.json")


## "manners", "crowd", "mix" of the file.
static func book() -> Dictionary:
	if _manners.is_empty():
		_manners = JSON.parse_string(FileAccess.get_file_as_string(file()))
		ActPattern.extra["bite"] = MapFoe.bites
		ActPattern.extra["curve"] = MapFoe.dives
	return _manners


static func called(which: String, hero_tall: float = 240.0, over_: Dictionary = {}, from: String = "") -> CmbFoe:
	var words := book()
	var path := from if from != "" and from != CmbFoe.KINDS_FILE else file()
	var known := kinds(path)
	if not known.has(which):
		push_warning("MapFoe: there is no foe \"%s\", only %s" % [which, ", ".join(known.keys())])
		which = "nibbler"
	var foe := MapFoe.new()
	foe.kind_name = which
	foe.hero_px = hero_tall
	foe.setup("walker", in_px((known[which] as Dictionary).merged(over_, true), hero_tall))
	foe.data.dead_steps = 52
	foe.tall = hero_tall / 26.0
	foe.slot = foe.data.keeps
	foe.manner = words.manners.get(which, words.manners.nibbler)
	return foe


## Into the world, dressed and on the ground there.
static func put(scene: CmbScene, which: String, at: Vector2, over_: Dictionary = {}) -> MapFoe:
	var foe := MapFoe.called(which, scene.tall, over_) as MapFoe
	foe.nature = scene.crowd.dice.randf()
	scene.world.add_child(foe)
	foe.place(at)
	foe.z_index = 1 if foe.depth() > 0.0 else 0
	if MapPaper.KINDS.has(str(foe.data.looks)):
		MapImpact.on(foe, MapPaper.dress(foe))
	else:
		var dressed := MapFoeSkin.dress(foe)
		if dressed != null:
			MapImpact.on(foe, dressed.skin)
	return foe


## In the picture some stand nearer to us than others, so a crowd is no row. The rules know nothing of it.
func depth() -> float:
	return 0.0 if flies() or leads() else hero_px * NEARER * (fposmod(nature * 7.31, 1.0) - 0.4)


func drawn_at() -> Vector2:
	return super() + Vector2(0, depth())


func show_picture() -> void:
	super()
	if skin is Node2D and is_instance_valid(ActWorld.camera) and ActWorld.camera.smooth:
		(skin as Node2D).position = Vector2.ZERO      # this node is drawn at drawn_at() already


func leads() -> bool:
	return manner.get("leads", false)


# --- what it does by itself ------------------------------------------------------------------------------------------------------------------------

func _think() -> void:
	scared = maxi(scared - 1, 0)
	if st == "roar":
		waited += 1
		_wear_marks()
		vel.x = 0.0
		fall_and_move()
		if t >= int(manner.get("roars", 60)):
			rest_left = 24
			go("move")
		return
	super()
	if st == "move" and leads() and on_floor and target() != null:
		var near: bool = absf(target_feet().x - position.x) < bodies(5.0) and on_picture()
		if near and _roars == 0 or hp * 2 <= int(data.hp) and not _half:
			_half = hp * 2 <= int(data.hp)
			roar()


## It rears up and calls the others.
func roar() -> void:
	_roars += 1
	turn = false
	face_target()
	go("roar")
	tell("roar", {"weight": 4})
	MapSounds.play("growl", position, 0.08)
	roared.emit(self)
	ActJuice.shake(0.35)


## Its courage is gone for so many steps.
func scare(steps_: int) -> void:
	if st == "dead" or leads():
		return
	scared = steps_
	brave = false
	turn = false
	rest_left = maxi(rest_left, steps_)
	if st == "warn":
		go("move")


func _ready_to_attack() -> bool:
	return scared <= 0 and super()


## As in the kit; one that waits also jumps forward now and then, and one that is scared goes far away.
func _circle() -> void:
	var usual := slot
	var speed: float = data.speed
	if turn and CmbCrowd.current is MapFoeCrowd:
		data.sight = usual_sight() * (LEAPS if not leads() and (CmbCrowd.current as MapFoeCrowd).is_behind(self) else 1.0)
	if scared > 0:
		slot = float(book().crowd.flees_to) + nature
		data.speed = speed * 1.5
	elif not turn:
		var often := 150.0 + 90.0 * nature
		slot = maxf(slot - float(manner.get("feints", 0.0)) * pow(maxf(sin(TAU * (steps / often + nature)), 0.0), 8.0), 0.75)
	super()
	slot = usual
	data.speed = speed
	_climbs()


## A step in the ground or an edge does not hold it back: when he is far and it can't go on, it hops.
func _climbs() -> void:
	var way := target_feet().x - position.x
	var to := signi(roundi(signf(way)))
	var held_back := on_floor and vel.x == 0.0 and (wall_near(to, 3) or not ground_ahead(to, px(3)))
	_blocked = _blocked + 1 if held_back and absf(way) > bodies(FAR) and scared <= 0 else 0
	if _blocked < PATIENT:
		return
	_blocked = 0
	var goal := position.x + to * bodies(HOPS)
	var top := int(position.y - bodies(1.05))
	if ActWorld.solid(Rect2i(int(goal) - size.x / 2, top - size.y, size.x, size.y)) or not ActWorld.solid(Rect2i(int(goal), top, 1, int(bodies(3.2)))):
		return
	_hop = Vector2(to * bodies(HOPS) / HOP_STEPS, -0.5 * float(data.pull) * HOP_STEPS)
	go("hop")


## Over him, each at its own height, carried by the wind. When his rotor turns near it, it can't help it and comes.
func _hover() -> void:
	var way := target_feet().x - position.x
	_turn_to(signi(roundi(way)))
	if lane != Vector2.INF:
		var bob := Vector2(sin(steps / 43.0 + nature * TAU) * 34.0, sin(steps / 24.0 + nature * 9.0) * 16.0) if lane_fast < 9.0 else Vector2.ZERO
		vel = vel.lerp(((lane + bob - position) * 0.12).limit_length(lane_fast) if lane_fast < 9.0 else (lane - position).limit_length(lane_fast), 0.12 if lane_fast < 9.0 else 0.5)
		return move(vel)
	var side := -signf(way) if way != 0.0 else 1.0
	var h := hero_px
	home = target_feet() + Vector2(side * bodies(slot + (1.6 if scared > 0 else 0.0)), -bodies(float(data.over) + 0.30 * sin(TAU * nature)))
	var most: float = data.speed
	if target() != null and target().get("st") == "whirligig" and absf(way) < bodies(DRAWN):
		home = target_feet() + Vector2(side * 0.1, -ROTOR) * h
		most *= 1.3
	var wind := float(manner.get("sways", 0.2))
	var goal := home + Vector2(sin(steps / 43.0 + nature * TAU) * wind, sin(steps / 19.0 + nature * 9.0) * 0.07) * h
	vel = vel.lerp(((goal - position) * 0.05).limit_length(most), 0.10)
	if CmbCrowd.current is MapFoeCrowd:
		vel += (CmbCrowd.current as MapFoeCrowd).air_for(self)
	move(vel)


## px from which it strikes when nobody is in its way.
func usual_sight() -> float:
	if _sight <= 0.0:
		_sight = float(data.sight)
	return _sight


# --- the bite --------------------------------------------------------------------------------------------------------------------------------------

## A leap with a snapping mouth. It leaps as far as he stands away, not through him.
static func bites(a: ActFoe, p: Dictionary, step: int) -> bool:
	var me := a as MapFoe
	var many := maxi(int(p.get("active", 14)), 6)
	if step == 0:
		me.got_him = false
		me.slipped = false
		me.stuck = false
		me._long = 1.0
	var u := float(step) / many
	var left := (me.target_feet().x - me.position.x) * me.facing - me.size.x * 0.4
	if step == 0:
		me._long = clampf(left / (float(p.get("lunge", 10.0)) * many * 0.62), 1.0, 3.4) if not me.leads() else 1.0
		me.vel.y = -4.0 * float(p.get("high", 40.0)) * me._rise() / many
		me.on_floor = false
	var fast := float(p.get("lunge", 10.0)) * me._long * (1.0 if u < SHUT else 0.35)
	if not me.leads():
		fast = clampf(fast, 0.0, maxf(left, 0.0) * 0.30)
	me.vel.x = me.facing * fast if me._floor_there(me.facing) else 0.0
	me.vel.y += 8.0 * float(p.get("high", 40.0)) * me._rise() / (many * many)
	me.move(me.vel)
	me.paced += absf(me.vel.x)
	if u >= LEAP_FROM and u <= TEETH:
		me._hits_him(ActAttack.turned(p.box, me.position, me.facing), p)
	if step < many - 1:
		return false
	me.vel.x = 0.0
	me.stuck = me.manner.has("stuck") and not me.got_him
	me.bit.emit(me, me.got_him)
	me.tell("snap", {"got": me.got_him, "weight": 4 if me.leads() else 2})
	if me.stuck:
		ActJuice.shake(0.5)
		me.tell("stuck")
	return true


## A long leap is also a higher one.
func _rise() -> float:
	return 1.0 + 0.75 * (_long - 1.0)


## Once in an attack. Who rolls through it has got away from all of it, not only from this step.
func _hits_him(r: Rect2i, p: Dictionary) -> void:
	if got_him or slipped:
		return
	var w := ActWeight.of(p.get("weight", "mid"))
	ActBox.strike(hurt.team, r, {"name": p.type, "damage": p.get("damage", data.damage), "dir": facing, "kind": "blow", "from": self, "weight": w, "freeze": p.get("freeze", ActWeight.freeze(w)),
		"pierces_guard": p.get("pierces_guard", false)}, mem.done)
	got_him = not (mem.done as Dictionary).is_empty()
	var he := target()
	slipped = not got_him and he != null and he.get("st") == "roll" and Rect2i(he.box()).intersects(r)


## After its bite: it chews, then hops back out of his reach. The old one pulls at his teeth.
func _return_home() -> void:
	var from := int(manner.get("back_from", 0))
	var long := int(manner.get("back_steps", 0))
	if st != "recover" or flies() or long <= 0:
		super()
		return
	if t == from:
		vel.y = -4.0 * bodies(float(manner.back_high)) / long
		on_floor = false
		tell("hop_back")
	if t >= from and t < from + long:
		var free := not wall_near(-facing, 3) and _floor_there(-facing) and (not CmbCrowd.current is MapFoeCrowd or (CmbCrowd.current as MapFoeCrowd).has_room(self, -facing))
		vel.x = -facing * bodies(float(manner.back)) / long if free else 0.0
		vel.y += 8.0 * bodies(float(manner.back_high)) / (long * long)
		move(vel)
		return
	fall_and_move()


## Is there a floor under its next step, though it is in the air now?
func _floor_there(side: int) -> bool:
	var b := box()
	var x := b.end.x + px(5) if side > 0 else b.position.x - px(5)
	return ActWorld.solid(Rect2i(x, b.end.y, 1, int(bodies(0.7)))) or ActWorld.one_way(b.end.y, x, x + 1)


## 0 to 1 while it hops back, else -1.
func hops_back() -> float:
	var from := int(manner.get("back_from", 0))
	var long := int(manner.get("back_steps", 0))
	return float(t - from) / long if st == "recover" and long > 0 and t >= from and t <= from + long else -1.0


# --- the dive --------------------------------------------------------------------------------------------------------------------------------------

## Down to him in a bow, and up on his other side. Where it goes is fixed when it begins, so that who moves is not hit.
static func dives(a: ActFoe, p: Dictionary, step: int) -> bool:
	var me := a as MapFoe
	var many := maxi(int(p.get("steps", 44)), 12)
	if step == 0:
		me.got_him = false
		me.slipped = false
		var from := me.position
		var low := me.target_middle() + Vector2(0, me.size.y * 0.5)
		var far := maxf(absf(low.x - from.x), me.bodies(0.7))
		var to := Vector2(low.x + me.facing * far * 0.85, from.y - me.bodies(0.12))
		me.bow = [from, low * 2.0 - (from + to) * 0.5, to]
	var u := smoothstep(-0.12, 1.06, float(step + 1) / many)
	u = clampf((u - smoothstep(-0.12, 1.06, 0.0)) / (smoothstep(-0.12, 1.06, 1.0) - smoothstep(-0.12, 1.06, 0.0)), 0.0, 1.0)
	me.vel = me.on_bow(u) - me.position
	me.move(me.vel)
	var part := float(step) / many
	if part >= HIT_BY_BOW.x and part <= HIT_BY_BOW.y:
		me._hits_him(me.hurt.rect(), p)
	if step < many - 1 and me.wall == 0:
		return false
	me.vel *= 0.4
	me.bit.emit(me, me.got_him)
	return true


func on_bow(u: float) -> Vector2:
	return bow[0].lerp(bow[1], u).lerp(bow[1].lerp(bow[2], u), u)
