extends Node2D
## The courier and a straw foe in a plain room, for the motion viewer:  kit/look/film.sh slash_1 stage=games/blade
## Every move is played with the buttons.

const ROOM: Array[String] = [
	"####################################",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..............P...................#",
	"####################################",
	"####################################"]
const A := ActInput.ATTACK
const R := ActInput.RIGHT
const J := ActInput.JUMP
const FOE: int = 30                    # px ahead of her
const AWAY: Array[String] = ["run", "turn", "jump", "dash"]        # moves with the foe out of the way


var ahead: int = FOE


class Hands extends LookPlayer:
	var stage: BlaStage
	var bones := LookBones.of_sheet("res://games/blade/art/sael")

	func look_body() -> CanvasItem:
		return stage.hero

	func look_smear() -> CanvasItem:
		return stage.fx

	func look_phase() -> String:
		return stage.hero.state().phase if stage.hero.st == "attack" else "loop"

	func look_busy() -> bool:
		return super() or stage.hero.st != "stand" or stage.hero.land_t > 0

	func look_frame() -> String:
		var f := stage.hero.frame()
		return str(BlaHero.sheet().numbers(f[0], f[1], f[2]), f[3])

	func look_points() -> Dictionary:
		var h := stage.hero
		var f := h.frame()
		var out := bones.points(BlaHero.sheet(), f[0], f[1], f[2], f[3])
		for id: String in out:
			out[id] += h.position
		out.feet = h.position
		out.loose_scarf = h.scarf.rope[-1]
		return out


func look_for(move: String) -> void:
	ahead = 240 if move in AWAY else FOE


func _ready() -> void:
	var view := ActPixelView.new()
	add_child(view)
	var hands := Hands.new()
	hands.moves = {"slash_1": [[A, 0, 3]], "combo": [[A, 0, 3], [A, 12, 3], [A, 26, 3]], "rise": [[A | ActInput.UP, 0, 3]], "great": [[A, 0, 38]], "air_slash": [[J, 0, 8], [A, 6, 3]],
		"dash_cut": [[ActInput.DASH | R, 0, 14], [A, 8, 3]], "run": [[R, 0, 44]], "turn": [[R, 0, 24], [ActInput.LEFT, 24, 20]], "jump": [[J, 0, 14]], "dash": [[ActInput.DASH | R, 0, 20]]}
	var s := BlaStage.from("foundry", ROOM, {"ways": [], "fights": [], "boss": ""}, BlaFeel.SKILLS, 0)
	hands.stage = s
	add_child(hands)
	s.hero.control = hands.bits
	view.world.add_child(s)
	var foe := s.add_foe("dummy", s.hero.position + Vector2(ahead, 0))
	foe.facing = -1
	var h := s.hero                    # her sounds, as BlaGame ties them
	h.jumped.connect(func(_kind: String) -> void: SndBox.play("jump", h.position))
	h.landed.connect(func(speed: float) -> void: SndBox.play("blast" if speed > 7.0 else "step", h.position))
	h.attacked.connect(func(blow: String) -> void: SndBox.play({"great": "whoosh", "rush": "catch", "gale": "whoosh", "anvil": "whoosh"}.get(blow, "slash"), h.position, 0.12))
