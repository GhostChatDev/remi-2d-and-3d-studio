class_name GameFoe
extends ActFoe
## The foe: numbers in GameData.FOE, rules in kit/action/act_foe.gd (st: sleep, move, warn, attack, recover, stun, fly, down, dead). Here its picture and sounds.

## What the body does in each state: [width, height (1 is normal), px the top leans ahead, hand x, y (seen from the middle, facing right, down is plus)]
const POSES: Dictionary = {
	"move": [1.0, 1.0, 1.0, 9, 2], "warn": [1.14, 0.8, -7.0, -14, -15], "attack": [1.2, 0.9, 8.0, 21, 1], "recover": [1.05, 0.94, 6.0, 19, 8],
	"stun": [0.84, 1.16, -9.0, 8, -9], "fly": [0.88, 1.14, -5.0, 9, -11], "down": [1.4, 0.5, 0.0, 14, 5], "dizzy": [1.0, 0.95, -3.0, 10, 7],
}

var _pose: Array = POSES.move


static func make_at(place: Vector2) -> GameFoe:
	var f := GameFoe.new()
	f.setup(GameData.FOE.kind, (KINDS[GameData.FOE.kind] as Dictionary).merged(GameData.FOE, true))
	f.position = place
	f.warned.connect(func(_type: String) -> void: SndBox.play("growl", f.position))
	f.attacked.connect(func(_type: String) -> void: SndBox.play("whoosh", f.position))
	f.died.connect(func(_foe: ActFoe) -> void:
		SndBox.play("blast", f.position)
		ActStep.freeze(10)
		ActJuice.shake(0.5)
		ActJuice.burst(f.middle(), 24, GameData.COLOURS.foe))
	return f


func show_picture() -> void:
	var to: Array = POSES.get(st, POSES.fly if st == "dead" else POSES.move)
	_pose = range(5).map(func(i: int) -> float: return lerpf(_pose[i], to[i], 0.8 if st in ["attack", "stun"] else 0.3))
	super()


func _process(_delta: float) -> void:
	if not ActStep.running():
		queue_redraw()                    # trembles while a hit holds the world


## One lump with horns, one eye, and an arm that says what comes: far back in the warning, through in the blow.
func draw_shape() -> void:
	var col := GameData.COLOURS
	var w := size.x * 0.5
	var h := size.y * 0.5
	var lean: float = _pose[2]
	var bob := sin(steps * 0.25) if st == "move" else 0.0
	var hit: bool = state().flash
	var shift := 0.0 if ActStep.running() or not hit or ActJuice.calm else float(Engine.get_physics_frames() % 2 * 2 - 1)
	var fade: float = 1.0 - state().t if st == "dead" else 1.0
	draw_set_transform(Vector2(shift, -h * _pose[1]), t * 0.22 * signf(vel.x) if st in ["fly", "dead"] else 0.0, Vector2(_pose[0] * facing, _pose[1]) * fade)
	var body := PackedVector2Array([Vector2(-w, h), Vector2(-w - 1, 1), Vector2(-w * 0.6 + lean, -h * 0.8), Vector2(-w * 0.8 + lean, -h - 6), Vector2(lean, -h + bob), Vector2(w * 0.5 + lean, -h + bob),
		Vector2(w + lean, -h - 7), Vector2(w * 0.9 + lean, -h * 0.5), Vector2(w + 1, 2), Vector2(w, h)])
	draw_colored_polygon(body, Color.WHITE if hit else (col.warn if st == "warn" and t / 4 % 2 == 0 else col.foe))
	draw_polyline(body + PackedVector2Array([body[0]]), col.line, 1.5)
	for x: float in [-w * 0.6 + bob * 2.5, w * 0.3 - bob * 2.5]:
		draw_rect(Rect2(x, h - 3, 5, 3), col.foe_dark)
	for wide: float in [6.0, 3.5]:
		draw_line(Vector2(w * 0.3 + lean * 0.5, 0), Vector2(_pose[3], _pose[4]), col.line if wide > 5.0 else col.foe_dark, wide)
		draw_circle(Vector2(_pose[3], _pose[4]), wide * 0.75, col.line if wide > 5.0 else (Color.WHITE if hit else col.foe_dark))
	var eye := Vector2(w * 0.45 + lean * 0.8, -h * 0.36)
	draw_circle(eye, 3.6, col.line)
	if st in ["move", "sleep", "warn", "attack", "recover"]:
		draw_circle(eye, 2.8, Color.WHITE)
		draw_circle(eye + Vector2(1, 0), 1.3, col.line)
	draw_set_transform(Vector2.ZERO)
