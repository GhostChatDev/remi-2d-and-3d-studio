extends Node2D
## Terce and a porter in a plain room, for the motion viewer:  kit/look/film.sh final stage=games/held_moon        (moves: names of MOVES)

const L: int = ActInput.LEFT
const R: int = ActInput.RIGHT
const U: int = ActInput.UP
const J: int = ActInput.JUMP
const A: int = ActInput.ATTACK
const MOVES: Dictionary = {"slash": [[A, 0, 3]], "combo": [[A, 0, 3], [A, 14, 3], [A, 32, 3]], "lift": [[U | A, 0, 3]], "chase": [[U | A, 0, 3], [J, 14, 16], [A, 26, 3], [A, 40, 3], [A, 54, 3]],
	"final": [[A, 0, 3]], "run": [[R, 0, 50]], "turn": [[R, 0, 26], [L, 26, 24]], "jump": [[J, 0, 16]], "dash": [[ActInput.DASH, 0, 3]]}

var foe: HmPorter
var alone: bool = false
var hero: HmHero


class Hands extends LookPlayer:
	var hero: HmHero

	func look_body() -> CanvasItem:
		return hero.look_body()

	func look_smear() -> CanvasItem:
		return FxFeel.of(hero).trail

	func look_points() -> Dictionary:
		return hero.look_points()

	func look_phase() -> String:
		return hero.state().phase if hero.st == "attack" else "loop"

	func look_busy() -> bool:
		return super() or hero.st != "stand" or hero.land_t > 0

	func look_play(move: String) -> void:
		hero.armed = "final" if move == "final" else ""
		super(move)


## With a porter before her, and without where she needs the room.
func look_for(move: String) -> void:
	alone = move in ["run", "turn", "jump", "dash"]


func _ready() -> void:
	var view := ActPixelView.new(Vector2i(480, 270))
	add_child(view)
	var hands := Hands.new()
	hands.moves = MOVES
	hero = HmHero.make()
	hero.remove_from_group("look")
	hero.control = hands.bits
	hands.hero = hero
	add_child(hands)
	var camera := ActCamera.new()
	camera.limits = Rect2i(0, 0, 1600, 270)
	var floor_ := ActSolid.make(Rect2i(-200, 230, 2000, 80))
	floor_.colour = Color("#14122e")
	foe = HmPorter.out_of(null, -1, 980, 0)
	for n: Node in [floor_, ActJuice.new(), foe, hero, camera]:
		view.world.add_child(n)
	RenderingServer.set_default_clear_color(Color("#25586c"))
	hero.place(Vector2(900, 230))         # where a porter may stand: HmPorter.REACH
	foe.place(Vector2(980, 230))
	foe.visible = true
	foe.hurt.on = true
	camera.follow(hero)
	if alone:
		foe.queue_free()
