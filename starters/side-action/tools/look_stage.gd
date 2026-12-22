extends GameMain
## The stage of the motion viewer (kit/look/film.gd) and of the tests of the blows: the real game, and in front of the hero a foe of straw who only
## stands there. So a film shows the contact too: the world that stops, sparks, shake and the white foe. For a blow in the air the foe hangs there
## until it is hit.

const AHEAD: int = 26                  # px from the hero to the foe
const HIGH: int = 40                   # px above the floor, for blows in the air

var straw: GameFoe
var _move: String = ""


## The film tools say what they will film, before the stage is shown.
func look_for(move: String) -> void:
	_move = move


func _ready() -> void:
	super()
	start()
	ActJuice.calm = false
	if _move in GameHero.SHOWN:
		return
	var feel := room.hero.feel
	var up: bool = _move == "air" or (_move in feel.air_chain and not _move in feel.chain)
	straw = GameFoe.make_at(room.hero.position)
	room.add_child(straw)
	room.move_child(straw, room.hero.get_index())      # behind the hero, as in the game
	straw.place(room.hero.position + Vector2(AHEAD, -HIGH if up else 0))
	straw.data.merge({"speed": 0.0, "poise": 0, "weight": 1.0, "guard": false, "touch": false}, true)
	straw.hp = 9999
	straw.rest_left = 9999
	if up:
		var pull: float = straw.data.pull
		straw.data.pull = 0.0
		straw.was_hit.connect(func(_damage: int, _result: String) -> void: straw.data.pull = pull)
