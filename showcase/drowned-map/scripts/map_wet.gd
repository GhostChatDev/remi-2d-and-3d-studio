class_name MapWet
extends RefCounted
## Water costs a little and puts him back where he stood last; in a quiet room it costs nothing. Who falls into the same water again and again is carried over it.

const COSTS: int = 6
const STEPS: int = 26
const TIRED: int = 4                      # so often in the same water, and somebody carries him over
const DAMP: float = 30.0                   # px of water in which he still stands dry enough
const INLAND: float = 250.0               # px from the edge, when there is no other side

var play: MapPlay
var stage: MapStage
var left: int = 0                         # steps he is still under
var falls: int = 0                        # in a row
var all: int = 0


static func of(p: MapPlay) -> MapWet:
	var w := MapWet.new()
	w.play = p
	w.stage = p.stage
	return w


func step() -> void:
	var remi := stage.remi
	if left > 0:
		left -= 1
		remi.vel = Vector2(0, minf(remi.vel.y, 2.0))
		if left == 0:
			_back()
		return
	if stage.is_under(remi.position) and remi.st != "dead":
		left = STEPS
		all += 1
		var at := Vector2(remi.position.x, stage.water_at(remi.position.x))
		stage.place.life.splash(at, 1.4)
		stage.feel.splash(at, 1.6)
		MapSounds.play("splash", remi.position)
		return
	if remi.on_floor and remi.st in ["stand", "crouch"] and is_safe(remi.position):
		play.safe = remi.position


func is_safe(at: Vector2) -> bool:
	return at.y < stage.water_at(at.x) + DAMP and [-70.0, 70.0].all(func(d: float) -> bool: return absf(stage.stands_from(at.x + d, at.y - 60.0) - at.y) < 60.0)


func _back() -> void:
	var remi := stage.remi
	var whisper := play.game.whisper
	var book := play.tale.book
	falls += 1
	var says := func(words: String) -> void:
		if not play.game.is_quiet():
			whisper.line(words)
	var to := play.safe if play.safe != Vector2.INF else stage.stands(float(stage.row.begins))
	if falls >= TIRED and not play.waves.fights:
		falls = 0
		to = over_there(remi.position.x)
		says.call(book.t("wet.4"))
	elif falls % 2 == 1:
		says.call(book.t("wet.%d" % (1 + falls % 3)) if "mote" in play.tale.now.flags else book.t("wet.1"))
	if play.waves.fights:
		to = stage.stands(clampf(to.x, play.waves.lock.x + MapWaves.EDGE, play.waves.lock.y - MapWaves.EDGE))
	if not stage.row.get("quiet", false):
		remi.hp = maxi(remi.hp - COSTS, 1)
	remi.go("stand")
	remi.vel = Vector2.ZERO
	remi.place(to)
	remi.hurt.safe = 60
	MapSounds.play("wet_out", to)


## The other side of the water he fell into, seen from where he came. Where the room ends with it: well back from the edge, and he looks inland.
func over_there(x: float) -> Vector2:
	var from := play.safe.x if play.safe != Vector2.INF else float(stage.row.begins)
	for w: Dictionary in stage.place.level.waters:
		if x > w.from - 60.0 and x < w.to + 60.0:
			var to: float = w.to + 90.0 if from < x else w.from - 90.0
			var way := signf(x - from) if from != x else 1.0
			for k in range(0, int(absf(to - x)), 20):       # planks over it are nearer than its far shore
				var dry := x + way * k
				if [-80.0, 0.0, 80.0].all(func(d: float) -> bool: return not stage.is_wet(dry + d)):
					to = dry
					break
			if to > 100.0 and to < stage.wide() - 100.0 and not play.way.is_barred(from, to):
				return stage.stands(to)
			stage.remi.facing = -1 if from < x else 1
			return stage.stands(from + INLAND * stage.remi.facing)
	return stage.stands(x)
