class_name GameFoe
extends ActFoe
## The foe. Numbers in GameData.FOE, rules in kit/action/act_foe.gd (st: sleep, move, warn, attack, recover, stun, fly, down, dead),
## looks like foe_body.gd baked into art/foe.


const MET: int = 26                    # steps in which its blow, turned away, throws it back

var _answer: String = ""               # how it takes the last blow: a picture of moves.gd
var _struck: int = 99                  # steps since then
var _shade: int = 0                    # steps in which it is a dark shape: somebody slips past it


## The first blow jolts it, the second one of a row spins it, a heavy one folds it.
func take(hit: Dictionary) -> String:
	var weight := ActWeight.of(hit.get("weight", 1))
	if weight >= ActWeight.HEAVY and hit.has("dir") and st in ["dizzy", "recover", "attack"]:
		facing = -int(hit.dir)                                      # a great blow turns it round: it falls on its back, away from whoever struck
	_answer = "hit_fold" if weight >= ActWeight.HEAVY else "hit_spin" if weight == ActWeight.MID else ""
	_struck = 0
	_shade = 0
	return super(hit)


## Somebody went through its blow: for a moment the light is his.
func passed_by() -> void:
	_shade = 20


func _process(_delta: float) -> void:
	modulate = Color(0.42, 0.5, 0.72) if _shade > 0 else Color.WHITE


func _think() -> void:
	_struck += 1
	_shade = maxi(_shade - 1, 0)
	if st == "attack" and _shade == 12:                             # the blow that he slipped through hits the floor behind him
		ActJuice.dust(position + Vector2(facing * size.y * 0.9, 0.0), facing)
		ActJuice.shake(0.25)
	super()
	_make_way()


## Two who stand on the floor never stand in each other: the foe gives way, only a dash goes through.
func _make_way() -> void:
	var room := get_parent() as GameRoom
	if room == null or not on_floor or st in ["dead", "fly", "down"] or not room.hero.on_floor or room.hero.st in ["dash", "dead"]:
		return
	var way := position.x - room.hero.position.x
	var lacks := (size.x + room.hero.size.x) * 0.5 + 6.0 - absf(way)
	if lacks > 0.0 and absf(position.y - room.hero.position.y) < size.y * 0.5:
		move(Vector2((signf(way) if way != 0.0 else -float(facing)) * minf(lacks, 5.0), 0.0))


## Who is down is left alone: it steps back until he has room, lowers its hammer and looks.
func _brain() -> void:
	var him := _beaten()
	if him == null:
		super()
		return
	var way := him.position.x - position.x
	_turn_to(1 if way > 0.0 else -1)
	vel.x = -signf(way) * float(data.speed) if absf(way) < him.size.y * 1.6 and on_floor and ground_ahead(-signi(roundi(way)), px(4)) else 0.0
	fall_and_move()


func _ready_to_attack() -> bool:
	return _beaten() == null and super()


func _met_by_guard() -> bool:
	var room := get_parent() as GameRoom
	return room != null and room.hero.st == "parry" and room.hero.t < room.hero.feel.parry and signf(room.hero.position.x - position.x) == facing


func _has_him() -> bool:
	var room := get_parent() as GameRoom
	return room != null and room.hero.st in ["hurt", "dead"]


func _beaten() -> GameHero:
	var room := get_parent() as GameRoom
	return room.hero if room != null and room.hero.st == "dead" else null


func state() -> Dictionary:
	var s := super()
	if st == "move" and absf(vel.x) < 0.1 and _beaten() != null and shows("rests"):
		s.merge({"clip": "rests", "phase": "loop", "t": round_at("rests", steps, 90.0)}, true)
	elif st == "stun":                                              # bent until the next blow is there
		s.t = float(s.t) * 0.7
		if _answer != "" and shows(_answer):
			s.clip = _answer
	elif st == "attack" and _shade > 12 and shows("just_over"):     # he shoots through below it: a hand's breadth over his hair
		s.merge({"clip": "just_over", "phase": "stun", "t": 1.0 - (_shade - 12) / 8.0}, true)
	elif st == "attack" and ActStep.left() > 0 and _has_him() and shows("just_over"):      # it hit: the world stands still with the hammer at his ribs
		s.merge({"clip": "into_him", "phase": "stun", "t": 0.0}, true)
	elif st == "attack" and _met_by_guard():                        # the blade is there before the hammer is down
		s.merge({"phase": "startup", "t": 0.95}, true)
	elif st == "dizzy" and _struck < 14:                            # it reels, and still feels each blow
		s.merge({"clip": _answer if _answer != "" and shows(_answer) else picture_of("hit_mid"), "phase": "stun", "t": _struck / 14.0}, true)
	elif st == "dizzy" and t < MET and shows("met_blow"):
		s.merge({"clip": "met_blow", "phase": "stun", "t": t / float(MET)}, true)
	return s


static func make_at(place_: Vector2) -> GameFoe:
	var f := GameFoe.new()
	var small: Dictionary = KINDS[GameData.FOE.kind]
	f.setup(GameData.FOE.kind, small)
	f.scaled(GameData.feel().tall())                       # the kinds are written for small heroes: now for ours
	f.setup(f.kind, f.data.merged(GameData.FOE, true))     # and our own numbers in px of this picture
	SprSkin.wear(f, SprSheet.open("res://art/foe"))
	SndLayers.listen(f, GameSounds.foe)
	f.position = place_
	f.died.connect(func(_foe: ActFoe) -> void:
		ActStep.freeze(10)
		ActJuice.shake(0.5))
	return f
