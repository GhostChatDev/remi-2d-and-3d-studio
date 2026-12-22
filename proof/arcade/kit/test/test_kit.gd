class_name TestKit
extends SceneTree
## Base for every headless test. Extend it, override run(), use check() and frames().
##   godot --headless --fixed-fps 60 -s games/x/tests/test_x.gd
## The last line is "RESULT: PASS (n checks)" or "RESULT: FAIL (n failed)"; the exit code is 0 or 1.

const LIMIT_FRAMES: int = 60 * 60 * 10   # a stuck test fails, it never hangs

var checks: int = 0
var failures: int = 0
var _done: bool = false


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	_watch()
	await run()
	finish()


func run() -> void:
	check(false, "this test has no run()")


func check(ok: bool, what: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1


func near(value: float, wanted: float, slack: float, what: String) -> void:
	check(absf(value - wanted) <= slack, "%s: %.3f (wanted %.3f, give or take %.3f)" % [what, value, wanted, slack])


func frames(n: int) -> void:
	for i in n:
		await physics_frame


## Presses an action for n physics steps, then lets go.
func tap(action: String, n: int = 2) -> void:
	Input.action_press(action)
	await frames(n)
	Input.action_release(action)


func finish() -> void:
	if _done:
		return
	_done = true
	if checks == 0:
		failures += 1
	print("RESULT: PASS (%d checks)" % checks if failures == 0 else "RESULT: FAIL (%d failed)" % failures)
	quit(1 if failures > 0 else 0)


func _watch() -> void:
	await frames(LIMIT_FRAMES)
	check(false, "the test ran longer than %d steps" % LIMIT_FRAMES)
	finish()
