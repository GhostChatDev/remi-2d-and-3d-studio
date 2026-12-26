class_name MapFolk
extends Node2D
## The people of a room as painted figures: they stand where kit tale says, look at him when he is near, talk with hands and faces, and take the light of the place.
##   var folk := MapFolk.of(game)       folk.who["odo"] is his body: folk.skin("odo").play("point")

const CAST: String = "res://kit/paint/cast/"
const NEAR: float = 620.0                 # px from which somebody looks at him
const SEEN: float = 1220.0                # px from the middle of the picture
const WALK: float = 4.6                   # px a step
const BESIDE: float = 236.0               # px from whoever he speaks with: he is broad, and nobody should be hidden behind him
const LOOKS: int = 150                    # steps between two small things they do
const DOES: Dictionary = {"moll": ["laugh", "wave"], "henna": ["basket", "laugh"], "wick": ["point", "wave"], "odo": ["point", "laugh"], "kesra": ["stretch", "breath"], "nerin": ["shy", "stretch"]}
const HELLO: Dictionary = {"moll": "wave", "henna": "wave", "wick": "wave", "odo": "wave", "kesra": "", "nerin": ""}
const OURS: Array[String] = ["nerin", "moll"]       # figures of this game, not of the kit
const MOTE: Dictionary = {"calm": "calm", "glad": "glad", "sad": "sad", "angry": "offended", "worried": "scared", "surprised": "curious"}
const REMI: Dictionary = {"worried": "frightened"}

var game: MapGame
var who: Dictionary = {}                  # name -> Node2D
var _goals: Dictionary = {}               # name -> where he walks to
var _greeted: Dictionary = {}
var _t: int = 0
var _spoke: String = ""
var _line: Dictionary = {}
var _side: int = 0                        # where he steps to in this talk
var _with: String = ""


static func of(g: MapGame) -> MapFolk:
	var f := MapFolk.new()
	f.game = g
	f.z_index = -2
	return f


func skin(name_: String) -> PntSkin:
	return who[name_].get_node_or_null("skin") as PntSkin if who.has(name_) else null


func _physics_process(_delta: float) -> void:
	_t += 1
	_stands()
	for t in game.room.things:
		if t.kind == "person" and who.has(t.what):
			_walks(t)
	for name_: String in who:
		_lives(name_)
	_talks()


## Comes and goes with the things of the room.
func _stands() -> void:
	var here := {}
	for t in game.room.things:
		if t.kind == "person" and DOES.has(t.what):
			here[t.what] = t.position
	for name_: String in who.keys():
		if not here.has(name_):
			who[name_].queue_free()
			who.erase(name_)
			_goals.erase(name_)
	for name_: String in here:
		if not who.has(name_):
			var body := Node2D.new()
			body.name = name_
			body.position = here[name_]
			add_child(body)
			var s := PntSkin.wear(body, ("res://game/art/" if name_ in OURS else CAST) + name_, MapStage.TALL * float(game.tale.book.people[name_].look.tall))
			s.fears = false
			MapStage.plain(s)
			s.facing = -1.0
			_at_rest(s, name_)
			who[name_] = body


## Somebody with a weapon in town is not about to strike: a figure may have a calm way of its own to hold it (art/<name>/poses.txt).
func _at_rest(s: PntSkin, name_: String) -> void:
	var file := "res://game/art/%s/poses.txt" % name_
	if not name_ in OURS and FileAccess.file_exists(file):
		var book: Dictionary = s.moves.book.duplicate()
		var told: Array[String] = []
		PntPose.read(FileAccess.get_file_as_string(file), told, book)
		s.moves.book = book


func is_walking(name_: String) -> bool:
	return _goals.has(name_)


## Who has another place now goes there on foot. He can be spoken to again when he is there.
func _walks(t: TalThing) -> void:
	var body: Node2D = who[t.what]
	if not _goals.has(t.what):
		if absf(t.position.x - body.position.x) < WALK * 2.0:
			return
		_goals[t.what] = t.position
	var goal: Vector2 = _goals[t.what]
	var s := skin(t.what)
	var way := goal.x - body.position.x
	if absf(way) <= WALK or not body.visible or s == null:
		body.position = goal
		t.position = goal
		_goals.erase(t.what)
		if s != null:
			s.clip = ""
			s.mood = ""
		return
	if game.screens.top == null:
		var x := body.position.x + signf(way) * WALK
		body.position = Vector2(x, move_toward(body.position.y, game.stage.stands_from(x, body.position.y - 60.0), 16.0))
		s.facing = signf(way)
		s.clip = "walk"
	else:
		s.clip = ""
	t.position = body.position


func _lives(name_: String) -> void:
	var body: Node2D = who[name_]
	var s := skin(name_)
	if s == null:
		return
	var far := game.stage.remi.position.x - body.position.x
	var seen := absf(ActWorld.camera.exact.x + 960.0 - body.position.x) < SEEN
	if body.visible != seen:                      # who is out of the picture gives the memory of his picture back
		s.body.sharp = 1.0 if seen else 0.02
		s.body.fit()
	body.visible = seen
	if not seen:
		return
	if _goals.has(name_):
		return
	if absf(far) < NEAR and absf(far) > 40.0:
		s.facing = signf(far)
	if absf(far) < NEAR * 0.8 and not _greeted.has(name_) and game.screens.top == null:
		_greeted[name_] = true
		if HELLO[name_] != "" and not game.is_dark():
			s.play(HELLO[name_])
			MapSounds.voice(name_, "glad")
	elif (_t + name_.length() * 37) % (LOOKS * 4) == 0 and not game.is_dark():
		s.play(DOES[name_][(_t / 600) % 2])
	if game.is_dark() and s.mood == "":
		s.mood = "worried"
	if (_t + name_.length()) % 5 == 0:
		var l := game.stage.place.light_at(body.position + Vector2(0, -120))
		s.light(l.key, l.rim, l.way, l.shade)


## The button he goes with by himself while a talk is open: he steps beside whoever he speaks with, to the side he stands on, if there is ground; then he turns to them.
func aside() -> int:
	var box := game.screens.top as TalTalkBox
	var remi := game.stage.remi
	if box == null or not remi.on_floor:
		_side = 0
		return 0
	var body: Node2D = who.get(_partner(box))
	if body == null and box._now.get("who", "") in ["mote", "remi"] and game.stage.room == "broken_lamp" and not "mote" in game.tale.now.flags:
		body = game.stage.scene.mote                  # she sits in the lamp
	if body == null:
		return 0
	var far := remi.position.x - body.position.x
	if _side == 0:
		_side = 1 if far >= 0.0 else -1
		if not [60.0, 130.0, 200.0].all(func(more: float) -> bool: return _has_ground(body.position.x + _side * (BESIDE + more), remi.position.y)):
			_side = -_side
	var next := remi.position.x + _side * 70.0
	if game.play.way.is_barred(remi.position.x, next) or game.stage.stands_from(next, remi.position.y - 90.0) > game.stage.water_at(next):        # never into the water while they talk
		if far * _side < BESIDE * 0.8 and _has_ground(body.position.x - _side * (BESIDE + 60.0), remi.position.y):
			_side = -_side                            # too narrow here: he goes round to the other side
		return 0
	if far * _side < BESIDE - absf(remi.vel.x) * 5.0:
		return ActInput.RIGHT if _side > 0 else ActInput.LEFT
	if absf(remi.vel.x) < 0.5:
		remi.facing = -_side
	return 0


## Who of the room this talk is with: whoever spoke last who is not Remi himself.
func _partner(box: TalTalkBox) -> String:
	var speaks: String = box._now.get("who", "")
	if who.has(speaks):
		_with = speaks
	elif _with == "" or not who.has(_with) or absf(who[_with].position.x - game.stage.remi.position.x) > NEAR:
		_with = ""
	return _with


func _has_ground(x: float, y: float) -> bool:
	return not game.play.way.is_barred(game.stage.remi.position.x, x) and x > 200.0 and x < game.stage.wide() - 200.0 and absf(game.stage.stands_from(x, y - 90.0) - y) < 90.0


## Lips, hands and faces of whoever speaks in the open talk or on a slip.
func _talks() -> void:
	var now := {}
	var box := game.screens.top as TalTalkBox
	if box != null:
		now = box._now if not box.whole() else {"who": "", "mood": ""}
		if box._now != _line:
			_line = box._now
			MapSounds.voice(_line.get("who", ""), _line.get("mood", "calm"))
		if box._now.get("who", "") != "":
			_feels(box._now.who, box._now.get("mood", "calm"))
	elif not game.whisper.now.is_empty():
		now = game.whisper.now
		_feels(now.who, now.mood)
	elif _spoke != "":
		_feels("", "")
	var speaks: String = now.get("who", "")
	if speaks == _spoke:
		return
	for name_: String in who:
		skin(name_).talk(name_ == speaks)
	if game.stage.skin.has_method("talk"):
		game.stage.skin.talk(speaks == "remi" and box != null)
	_spoke = speaks


func _feels(name_: String, mood: String) -> void:
	for n: String in who:
		skin(n).mood = mood if n == name_ else ("worried" if game.is_dark() else "")
	game.stage.skin.mood = REMI.get(mood, mood) if name_ == "remi" and mood != "calm" else ""
	var mote := MapMote.of(game.stage.mote_skin)
	if mote != null:
		if name_ == "mote":
			mote.feels(MOTE.get(mood, "calm"))
			mote.talking = true
		elif mote.talking:
			mote.talking = false
			mote.feels("")
