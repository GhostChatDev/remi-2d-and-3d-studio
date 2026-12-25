extends TestKit
## The air of a blow belongs to the pencil: in each stroke its newest end lies at the end that strikes, it begins while he swings and not after he has hit, and it is gone soon after.

const NEAR: float = 26.0                   # px from the end of the pencil to the nearest corner of the newest paint
const A := ActInput.ATTACK
const J := ActInput.JUMP
const R := ActInput.RIGHT
const D := ActInput.DOWN
const U := ActInput.UP
const L := ActInput.LEFT
const MOVES: Dictionary = {
	"four strokes": [[A, 2], [0, 14], [A, 2], [0, 14], [A, 2], [0, 14], [A, 2], [0, 60]],
	"upstroke": [[U | A, 2], [0, 45]], "underline": [[D | A, 2], [0, 45]],
	"dart": [[R, 3], [0, 2], [R, 3], [0, 2], [A, 2], [0, 45]], "cartwheel": [[D, 3], [0, 2], [R, 3], [0, 2], [A, 2], [0, 60]],
	"fountain": [[D, 3], [0, 2], [U, 3], [0, 2], [A, 2], [0, 60]], "great round": [[L, 3], [0, 2], [R, 3], [0, 2], [A, 2], [0, 60]],
	"air row": [[J, 14], [A, 2], [0, 14], [A, 2], [0, 14], [A, 2], [0, 60]], "air dart": [[J, 14], [R, 3], [0, 2], [R, 3], [0, 2], [A, 2], [0, 50]]}

var stage: MapStage
var bits: int = 0


func run() -> void:
	ActInput.setup()
	var view := ActPixelView.new(Vector2i(1920, 1080))
	root.add_child(view)
	stage = MapStage.make(view.world, "field", {"hour": 14.0})
	stage.remi.control = func() -> int: return bits
	for what: String in MOVES:
		await _look(what, MOVES[what])


func _look(what: String, presses: Array) -> void:
	var remi := stage.remi
	remi.place(stage.stands(1500.0))
	remi.facing = 1
	remi.go("stand")
	bits = 0
	await frames(30)
	var skin := stage.skin
	var painted := 0
	var off := 0.0
	var where := ""
	var blows := {}
	var early := {}
	for one: Array in presses:
		bits = one[0]
		for i in int(one[1]):
			await physics_frame
			var m := skin.moves as PntFrogMoves
			if remi.st != "attack" or m.blow == "" or m.ring >= 0.0:
				continue
			if m._phase == "active":
				blows[m.blow] = true
			if skin._mine.is_empty():
				continue
			painted += 1
			if m._phase == "startup" or m._phase == "active":
				early[m.blow] = true
			var tip: Vector2 = skin._place_now(m).tip - remi.position - skin.position
			var best := INF
			for on: PntSmear in skin._mine:
				for quad: PackedVector2Array in skin._mine[on].poly.slice(-8):
					for p in quad:
						best = minf(best, p.distance_to(tip))
			if m._phase == "active" and best > off:
				off = best
				where = "%s %d" % [m.blow, remi.t]
	bits = 0
	check(painted > 2, "%s: the air is seen, %d steps" % [what, painted])
	check(off <= NEAR, "%s: it hangs on the end of the pencil, %.0f px at most: %s" % [what, off, where])
	check(blows.keys().all(func(b: String) -> bool: return early.has(b)), "%s: in each blow it begins before the end: %s of %s" % [what, early.keys(), blows.keys()])
	await frames(40)
	check(skin.over.strokes.is_empty() and skin.under.strokes.is_empty(), what + ": and is gone soon")
