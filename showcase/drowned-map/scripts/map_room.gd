class_name MapRoom
extends TalRoom
## The things of a room as kit tale knows them, with our words for the button and without doors one has to press: a room is left by walking out of it.

var fights_now: Callable = Callable()


static func of(tale_: TalGame, screens_: TalScreens, map_: ActMap, tall_: float) -> MapRoom:
	var r := MapRoom.new()
	r.tale = tale_
	r.screens = screens_
	r.map = map_
	r.tall = tall_
	return r


func nearest(at: Vector2) -> TalThing:
	var best: TalThing = null
	var least := INF
	for t in things:
		var far := absf(t.position.x - at.x) - (tall * 0.12 if t.sign != "" else 0.0)
		if t.kind == "door" or t.kind == "chest" and t.is_open or t.position.x < -1000.0:
			continue
		if absf(t.position.y - at.y) < tall * 0.6 and far < t.reach() * (1.3 if t.kind != "person" else 1.0) and far < least:
			best = t
			least = far
	return best


## The jobs hear of it before the first word is said, so the tale is remembered here.
func use(t: TalThing) -> void:
	(screens as MapScreens).remembers()
	super(t)


func words_for(t: TalThing) -> String:
	var own: String = {"first_light": "act.light", "old_letter": "act.nets", "post": "act.letter", "note": "act.note", "frost": "act.frost", "cold_water": "act.ice", "dorrit": "act.inn", "mote": "act.mote"}.get(t.what, "")
	return tale.book.t(own) if own != "" else super(t)


## On a controller it is Triangle that talks and opens, not the stick pushed up; keys keep the way up.
func used() -> bool:
	return Input.is_action_just_pressed("act_shoot") if screens.by_pad else super()


## No button for anything while they bite.
func is_fighting() -> bool:
	return fights_now.is_valid() and fights_now.call()


## Only waves that begin by data/beats.json: nobody waits at a letter.
func _foes(_at: Vector2) -> void:
	pass


func thing(what: String) -> TalThing:
	for t in things:
		if t.what == what:
			return t
	return null
