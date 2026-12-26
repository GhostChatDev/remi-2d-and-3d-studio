class_name MapMoments
extends Node
## The quiet scenes, counted in steps, so they go the same way every time: the lamps go out, Odo rows out, Mote comes along, the first lamp burns.
##   moments.play("dark")        moments.over.connect(...)       runs != "" while one is on; the pause button ends it early, and everything is as it should be after it

signal over(which: String)

const LAST: Dictionary = {"dark": 1010, "rows": 880, "joins": MapJoins.LAST, "lit": 540, "end": 780, "end_two": 780}      # steps
const STEPS: float = 6800.0              # x of the ferry steps, there the dark comes from
const OUT: float = 9.6                    # seconds in which the lamps go out
const EVENING: float = 20.0              # the hour in which the lamps are seen best before they go out
const DARKER: float = 0.36                 # so much darker than the evening itself, until the eyes are used to it
const BESIDE: float = 180.0              # px from the lamp to where he stands and lights it
const GLIDE: int = 560                    # steps the picture goes with the dark

var game: MapGame
var runs: String = ""
var t: int = 0
var way: int = 0                         # the button he goes with by himself (ActInput)
var boat: MapBoat = null
var _from: Vector2
var _steps: int = 0
var _flies: MapFlies = null
var _joining: MapJoins = null
var _end: MapEnd = null


static func of(g: MapGame) -> MapMoments:
	var m := MapMoments.new()
	m.game = g
	return m


func play(which: String) -> void:
	runs = which
	t = 0
	var camera := ActWorld.camera
	_from = camera.exact
	game.stage.remi.vel.x = 0.0
	game.hud.shows = 0.0
	game.screens.toasts.visible = false
	game.whisper.hush()
	match which:
		"dark":
			game.tune("none")
			MapSounds.play("hush")


func _physics_process(_delta: float) -> void:
	if runs == "" or game.screens.top != null:
		return
	t += 1
	call("_end_" if runs == "end" else "_" + runs)
	if t >= LAST[runs] or t > 30 and Input.is_action_just_pressed("act_pause"):
		_ends()


func _ends() -> void:
	var was := runs
	runs = ""
	var stage := game.stage
	_one_swarm()
	match was:
		"end", "end_two":
			if is_instance_valid(_end):
				_end.queue_free()
			_end = null
		"dark":
			game.layer.dims(0.0)
			stage.place.lamps_on(false, 0.0)
			stage.place.hour = maxf(stage.place.hour, 20.4)
		"rows":
			if boat != null:
				boat.queue_free()
				boat = null
		"joins":
			if _joining != null:
				_joining.ends()
				_joining = null
		"lit": stage.place.lamps_near(game.lamp_at(), 700.0, true, 0.0)
	game.hud.shows = 1.0
	game.screens.toasts.visible = true
	var camera := ActWorld.camera
	if camera.target == null:
		camera.follow(stage.remi)
	camera.let_go(40)
	over.emit(was)


func _glide(to: Vector2, u: float) -> void:
	ActWorld.camera._stand(_from.lerp(to, smoothstep(0.0, 1.0, clampf(u, 0.0, 1.0))))


# --- the great moment ------------------------------------------------------------------------------------------------------------------------------

## From the ferry steps on they go out, one after the other, house after house, up to the lamp tower. The picture goes with the dark; nobody says a word.
func _dark() -> void:
	var stage := game.stage
	if t == 25 and stage.place.hour < EVENING:        # who was quick waits here until the sun is down
		stage.place.hour += 0.012
		t -= 1
	var camera := ActWorld.camera
	if t == 24:
		stage.skin.mood = "surprised"
	if t == 50:
		stage.place.lamps_on(false, OUT, STEPS)
	if t == 90:
		camera.target = null
		_from = camera.exact
	var tower := Vector2(2560.0, _from.y)
	if t > 90 and t <= 90 + GLIDE:
		_glide(tower, float(t - 90) / GLIDE)
	if t == 740:                                     # it is dark. Long enough to hear the water
		_from = camera.exact
		stage.skin.mood = "frightened"
	var back := Vector2(clampf(stage.remi.position.x - 960.0, 0.0, stage.wide() - 1920.0), _from.y)
	if t > 740 and t <= 960:
		_glide(back, float(t - 740) / 220.0)
	if t == 962:
		camera.follow(stage.remi)
	if t > 90:
		stage.place.hour = minf(stage.place.hour + 0.0006, 20.4)
	game.layer.dims(DARKER * smoothstep(120.0, 660.0, t) * (1.0 - smoothstep(850.0, 1000.0, t)))


## One lamp that he can hear go out: MapGame is told by the place.
func lamp_went(at: Vector2) -> void:
	if runs == "dark":
		MapSounds.play("lamp_out", at, 0.10)


# --- Odo -------------------------------------------------------------------------------------------------------------------------------------------

## He rows out of the picture and grows small; what is left of him is a light on the water.
func _rows() -> void:
	var stage := game.stage
	if t == 1:
		boat = MapBoat.on(stage, Vector2(6900.0, stage.water_at(6900.0) - 2.0))
		ActWorld.camera.compose(Vector2(6880.0, stage.remi.position.y), Vector2(0.62, 0.72), 90)
	if t == 60:
		stage.skin.mood = "worried"
	if t == 130 and stage.skin.moves.acts().has("small"):
		stage.skin.play("small")
	if t % 74 == 30 and t < 700:
		MapSounds.play("oar", boat.position)
	if t == 640:
		stage.skin.mood = ""


# --- Mote ------------------------------------------------------------------------------------------------------------------------------------------

func _joins() -> void:
	if _joining == null:
		_joining = MapJoins.of(game.stage)
	_joining.step(t)


# --- the first lamp ----------------------------------------------------------------------------------------------------------------------------------

func _lit() -> void:
	var stage := game.stage
	var lamp := game.lamp_at()
	if t == 1:                                       # he steps beside it: nobody should stand before this light
		var aside := absf(lamp.x - stage.remi.position.x) < BESIDE and _steps < 60
		way = ActInput.LEFT if aside else 0
		if aside or _steps > 0 and absf(stage.remi.vel.x) > 0.5:
			_steps += 1
			t -= 1
			return
		_steps = 0
		stage.remi.facing = 1 if lamp.x > stage.remi.position.x else -1
		stage.skin.play("light_lamp")
		ActWorld.camera.compose(lamp, Vector2(0.5, 0.40), 100)
		MapSounds.play("match", lamp)
	if t == 84:
		stage.place.lamps_near(lamp, 700.0, true, 0.6)
		MapSounds.play("lamp_on", lamp)
	if t == 120:
		stage.skin.mood = "proud"
		_flies = MapFlies.rise(stage, lamp)
		MapSounds.play("glow", lamp)
	if t in [270, 360, 450]:
		MapSounds.play("bell")
	if t == 300:
		MapMote.of(stage.mote_skin).feels("glad", 220)
		stage.skin.play("cheer" if stage.skin.moves.acts().has("cheer") else "win")


# --- the end of a story --------------------------------------------------------------------------------------------------------------------------------

## Up from the feast to the lamp tower with its light, and the words over it.
func _end_() -> void:
	var stage := game.stage
	if t == 1:
		_from = ActWorld.camera.exact
		stage.skin.play("cheer" if stage.skin.moves.acts().has("cheer") else "win")
		MapSounds.play("bell")
	if t == 40:
		ActWorld.camera.target = null
		_from = ActWorld.camera.exact
	if t > 40 and t <= 420:
		_glide(Vector2(2560.0, _from.y - 60.0), float(t - 40) / 380.0)
	if t == 90:
		_end = MapEnd.over(game)
	if t in [120, 300, 480]:
		MapSounds.play("bell")
		_flies = MapFlies.rise(stage, stage.floor_at(3480.0) + Vector2(randf_range(-300, 300), -420))


## A bell that rang more than once woke more than one swarm, each hundreds of lights: when the scene is over one of them stays.
func _one_swarm() -> void:
	var swarms := game.stage.place.get_children().filter(func(c: Node) -> bool: return c is MapFlies)
	for i in swarms.size() - 1:
		(swarms[i] as Node).queue_free()


## On the roof: the snow stops falling so fast, everything that was pulled up shines, and the words stand over it.
func _end_two() -> void:
	var stage := game.stage
	if t == 1:
		_from = ActWorld.camera.exact
		stage.skin.play("cheer" if stage.skin.moves.acts().has("cheer") else "win")
		MapSounds.play("bell")
	if t == 40:
		ActWorld.camera.target = null
		_from = ActWorld.camera.exact
	if t > 40 and t <= 420:
		_glide(_from + Vector2(0.0, -150.0), float(t - 40) / 380.0)
	if t == 90:
		_end = MapEnd.over(game, 2)
	if t in [60, 180, 300, 420, 540]:
		MapSounds.play("bell")
		_flies = MapFlies.rise(stage, stage.floor_at(stage.remi.position.x + randf_range(-500, 500)) + Vector2(0, -60))
