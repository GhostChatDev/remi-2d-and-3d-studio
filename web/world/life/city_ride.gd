class_name CityRide
extends Node3D
## Something that passes now and then along a line: a train on a bridge, a ferry, a tram. Put the shape below it as a child.
##   var r := CityRide.new(); add_child(r); r.add_child(train)
##   r.from = Vector3(-90, 0, 0); r.to = Vector3(90, 0, 0)      # moved from here to there, in metres
##   r.speed = 14.0; r.rest = Vector2(18, 40)                   # between two rides 18 to 40 seconds
##   r.halt = 0.5; r.halt_s = 25.0                              # stops half way for 25 seconds (a ferry at its pier); below 0 = drives through
##   r.sway = 0.06                                              # metres it bobs, for boats

const PULL: float = 0.7                ## metres a second faster in every second
const BRAKE: float = 0.5

var from := Vector3(-60, 0, 0)
var to := Vector3(60, 0, 0)
var speed: float = 12.0
var rest := Vector2(20, 45)
var halt: float = -1.0
var halt_s: float = 20.0
var sway: float = 0.0
var back: bool = false                 ## every second ride goes the other way
var first_s: float = 4.0               ## seconds until the first ride
var share: float = 0.0                 ## how much of the way is done, 0 to 1
var now_speed: float = 0.0
var riding: bool = false
var clock: float = 0.0

var _wait: float = -1.0
var _stands: float = 0.0
var _halted: bool = false
var _turned: bool = false
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	run(0.0)


func _process(dt: float) -> void:
	run(minf(dt, 0.1))


## Begin at once, so far along the way.
func go(at: float = 0.0) -> void:
	riding = true
	share = at
	now_speed = speed if at > 0.0 or halt < 0.0 else speed
	_halted = halt >= 0.0 and at >= halt
	_wait = 0.0


func run(dt: float) -> void:
	clock += dt
	if not riding:
		if _wait < 0.0:
			_wait = first_s
		_wait -= dt
		if _wait <= 0.0:
			go()
	var long := maxf(0.01, from.distance_to(to))
	if riding:
		if _stands > 0.0:
			_stands -= dt
		else:
			var want := speed
			if halt >= 0.0 and not _halted:
				var left := (halt - share) * long
				want = minf(speed, sqrt(maxf(0.0, 2.0 * BRAKE * left)) + 0.01)
				if left < 0.001:
					_halted = true
					_stands = halt_s
					now_speed = 0.0
					want = 0.0
			now_speed = move_toward(now_speed, want, dt * (PULL if want > now_speed else 4.0))
			share += now_speed * dt / long
		if share >= 1.0:
			riding = false
			share = 0.0
			_halted = false
			_wait = _dice.randf_range(rest.x, rest.y)
			_turned = not _turned if back else false
	visible = riding
	var s := 1.0 - share if _turned else share
	position = from.lerp(to, s) + Vector3.UP * sin(clock * 0.9) * sway
	rotation = Vector3(sin(clock * 0.7 + 1.0) * sway * 0.12, 0, sin(clock * 0.53) * sway * 0.16)
