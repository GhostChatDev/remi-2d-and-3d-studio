class_name RemiEyes
extends RemiBehind
## Whoever changes a game has to look at it: here it is built once more behind the scenes (behind.gd), seen, and played by a test player. The words are said by bridge.gd.
## The picture of the person stays where it is, nothing sounds, no coin, no best run and no setting changes.
##   {"do": "look", "id": "a", "choices": {}, "views": [[0, 306], "busyf"]}     {"e": "look", "id": "a", "facts": {...}, "views": [{x, y, w, h, data}]}: first the start, then each view.
##       A view is a corner in px, or for a road "busy" and signs: where most of these things are to be seen
##   {"do": "try", "id": "b", "choices": {}, "way": [...], "most": 5000}        {"e": "try", "id": "b", "end": "light", "time": 9.4, "hits": 1, "falls": 0, ...}: a test player with the buttons.
##       end: light, down, far (a run without an end), time or lost (he found no way out), late (more than `most` ms). hand: he fights, or he passes them all.
##       Not at the light: walk says whether he comes there when nobody hurts him
##   {"do": "unlook"}      away with it, at once: what was still asked for is answered with error "stopped"
## choices: any game, not only the one that runs. Without them the one that runs.
## The test player is no wild game on fast forward: only the rules run, step after step without a picture, some ms in each frame.

const SETTLE: int = 24                 # steps until everybody stands where he will stand
const SHARE: float = 0.5               # of the time of a frame for the test player
const SLICE: Vector2 = Vector2(7.0, 40.0)      # ms in a frame, at least and at most
const PLAYS: int = 90                  # steps since the last button in which somebody still plays: then only the least
const LONG: int = 60 * 60              # steps of a try: nobody looks for the light longer than a minute
const STUCK: Vector2i = Vector2i(60, 900)      # px that he has to get away from a place in so many steps, or he is lost
const FAR: int = 200                   # metres after which an endless run has shown what it is

enum Hand { FIGHTS, PASSES, ALONE }

var _turn: int = 0                     # of the questions: whoever comes back from waiting sees whether he is still asked
var _asked: Dictionary = {}            # {e, id} until it is answered
var _try: Dictionary = {}              # what the test player has done so far


func _exit_tree() -> void:
	stop()


# --- looking ----------------------------------------------------------------------------------------------------------------------

func look(w: Dictionary) -> void:
	_begin("look", w)
	var me := _turn
	_open(false)
	var saw := {"facts": {}, "places": []}
	_cross()
	_see(saw, w.views if w.get("views") is Array else [])
	_cross()
	var views: Array = []
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw           # everybody has said that he wants to be drawn, and his sheet is painted
		for at: Vector2i in saw.places:
			if me != _turn:
				return
			_among_us.call_deferred(me, true)           # they draw themselves at the end of this frame, all in a row: just then ours is in
			_point(at)
			_among_us.call_deferred(me, false)
			await RenderingServer.frame_post_draw
			if me != _turn:
				return
			var image := _stage.get_texture().get_image()
			if image != null and not image.is_empty():
				views.append({"x": at.x, "y": at.y, "w": image.get_width(), "h": image.get_height(), "data": Marshalls.raw_to_base64(image.save_png_to_buffer())})
	_clear()
	_answer({"facts": saw.facts, "views": views} if not saw.facts.is_empty() else {"error": "none"})


func _among_us(me: int, in_: bool) -> void:
	if inside != in_ and (me == _turn or inside):
		_cross()


## Everybody finds his place, then: what stands there, and where the picture shall look.
func _see(saw: Dictionary, asked: Array) -> void:
	for i in SETTLE:
		_step()
	saw.places = [Vector2i(game.room.camera.corner)]
	for v: Variant in asked.slice(0, 3):
		var at := _busy(v.trim_prefix("busy")) if v is String and v.begins_with("busy") else Vector2(game._number(v[0]), game._number(v[1])) if v is Array and v.size() == 2 else Vector2(-1, -1)
		if at.x >= 0.0:
			saw.places.append(Vector2i(at.round().clamp(Vector2.ZERO, Vector2(_end() - GameData.PICTURE))))
	saw.facts = _facts()


## The picture stands there and is drawn once.
func _point(corner: Vector2i) -> void:
	_cross()
	var room := game.room
	room.camera._stand(corner)
	room.camera._show()
	room.place.at_camera(Rect2(corner, GameData.PICTURE))
	(_stage.get_child(0) as Node2D).show()
	room.coins.queue_redraw()
	room.front.queue_redraw()
	_cross()
	_stage.render_target_update_mode = SubViewport.UPDATE_ONCE


func _maps() -> Array[ActMap]:
	return (game.room as GameRun).parts if game.room is GameRun else [game.room.map] as Array[ActMap]


func _end() -> Vector2i:
	return _maps()[-1].area().end


## Everything that stands there, by the signs of a room, in px: {sign: [[x, y], ...]}. On a road % is a box and _ a hole.
func _things() -> Dictionary:
	var out := {}
	for map in _maps():
		for letter: String in ["o", "f", "y", "r", "B"] + (["j", "k", "s"] if game.room is GameCastle else []):
			for at: Vector2 in map.spawns.get(letter, []):
				out.get_or_add(letter, []).append([int(at.x + map.position.x), int(at.y)])
		for y in map.rows:
			for x in map.cols:
				if map.kind(x, y) in [ActMap.SPIKES, ActMap.WEAK]:
					out.get_or_add("^" if map.kind(x, y) == ActMap.SPIKES else "%", []).append([int(map.position.x) + x * map.tile + map.tile / 2, (y + 1) * map.tile])
		for x in range(1, map.cols) if game.room is GameRun else []:
			if map.kind(x, map.rows - 1) != ActMap.SOLID and map.kind(x - 1, map.rows - 1) == ActMap.SOLID:
				out.get_or_add("_", []).append([int(map.position.x) + x * map.tile, map.rows * map.tile])
	return out


## Where on the road the most different things are to be seen at once; those with one of these signs count most.
func _busy(signs: String) -> Vector2:
	var all := _things()
	var best := Vector2(game.room.camera.corner)
	var most := 0
	for middle: String in all:
		for at: Array in all[middle] if signs == "" or middle in signs else []:
			var n := 0
			for sign_: String in all:
				var here := mini(all[sign_].filter(func(p: Array) -> bool: return absi(p[0] - at[0]) < GameData.PICTURE.x / 2 - 30).size(), 6)
				n += (60 if sign_ in signs and signs != "" else 1) * here + (10 if here > 0 else 0)
			if n > most:
				most = n
				best.x = maxi(at[0] - GameData.PICTURE.x / 2, 0)
	return best


func _facts() -> Dictionary:
	var room := game.room
	var hero := room.hero
	var start := room.map.spawn("P")
	var there := Rect2i(int(start.x) - hero.size.x / 2, int(start.y) - hero.size.y, hero.size.x, hero.size.y)
	var near := room.foes.any(func(f: Variant) -> bool: return is_instance_valid(f) and Rect2i(f.box().position + Vector2i(f.home - f.position), f.box().size).intersects(there))      # where it was put: it steps aside at once
	return {
		"kind": game.kind, "tile": GameData.TILE, "size": [_end().x, _end().y], "start": [int(start.x), int(start.y)], "light": null if room is GameRun or room is GameRing else [int(room.goal.x), int(room.goal.y)],
		"hero": {"x": int(hero.position.x), "y": int(hero.position.y), "w": hero.size.x, "h": hero.size.y, "stands": hero.on_floor, "hearts": hero.feel.max_hp / 2.0,
			"in": "wall" if ActWorld.solid(there) else "spikes" if ActWorld.spikes(there) else "foe" if near else ""},
		"jump": hero.feel.jump_height, "run": GameTrack.pace(0) if room is GameRun else hero.feel.run_speed, "things": _things(),
	}


# --- the test player --------------------------------------------------------------------------------------------------------------

## Plays the room with the buttons of a player, as fast as it can be worked out: along the way that the page has found, against everybody who is awake.
## Whoever fights and gets nowhere (a foe above him that no cut reaches) goes once more and runs past them all. Not at the light either: once more alone, as in
## "Show me": nobody sees him and the big one sleeps on.
func attempt(w: Dictionary) -> void:
	_begin("try", w)
	var most := clampf(game._number(w.most), 200.0, 20000.0) if w.get("most") != null else 5000.0
	_try = {"way": game.limits.way(w.get("way")), "from": Time.get_ticks_msec(), "spent": 0.0, "most": most, "out": {}}
	_set_out(Hand.FIGHTS)


func _set_out(hand: Hand) -> void:
	_clear()
	_try.merge({"end": "", "steps": 0, "hits": 0, "falls": 0, "hand": hand, "at": Vector2.INF, "since": 0}, true)
	_open(true)
	_cross()
	_take_buttons()
	_cross()


func _take_buttons() -> void:
	var room := game.room
	var hero := room.hero
	var t := _try
	room.teaches = true                                    # as while somebody plays: foes wake, the gun shoots, the runner runs
	hero.was_hurt.connect(func(_n: int) -> void: t.hits += 1)
	hero.fell_out.connect(func() -> void: t.falls += 1)
	hero.died.connect(func() -> void: t.end = "down")
	if room is GameRun:
		_bots = [RunBot.new(room)]
		hero.control = (_bots[0] as RunBot).think
		return
	if room is GameRing:
		_bots = [DuelBot.new(room, 3)]
		hero.control = (_bots[0] as DuelBot).think
		return
	var way := WayBot.new(room, t.way)
	way.fights = t.hand == Hand.FIGHTS
	_bots = [way]
	hero.control = way.think
	if t.hand == Hand.ALONE:
		for f in room.foes:
			f.data = f.data.merged({"sight": -1}, true)
	if room is GameRoof:
		(room as GameRoof).quiet = t.hand == Hand.ALONE
		if (room as GameRoof).boss != null:
			(room as GameRoof).boss.dice.seed = NUMBER             # the same tricks in the same order, each time somebody looks
		if t.hand == Hand.FIGHTS:
			_bots.append(ShootBot.new(room))
			hero.control = _with_gun


## Along the way, but whoever is there is shot first.
func _with_gun() -> int:
	var way := _bots[0] as WayBot
	var bits := (_bots[1] as ShootBot).fights() if not way._playing else -1
	return bits if bits >= 0 else way.think()


func _process(delta: float) -> void:
	if _try.is_empty():
		return
	var ms := SLICE.x if game._alone < PLAYS else clampf(delta * 1000.0 * SHARE, SLICE.x, SLICE.y)
	_cross()
	_play_on(Time.get_ticks_usec() + int(ms * 1000.0))
	_cross()
	_try.spent += minf(delta * 1000.0, 250.0)          # a page that nobody looked at stood still: that is no time spent
	if _try.end == "" and _try.spent > _try.most:
		_try.end = "late"
	if _try.end == "":
		return
	var next := _after()
	if next >= 0:
		_set_out(next)
		return
	var out: Dictionary = _try.out
	out.ms = Time.get_ticks_msec() - int(_try.from)
	_clear()
	_answer(out)


## What came of this one, and who goes next. -1: nobody, all is known.
func _after() -> int:
	var seen := {}
	_cross()
	_count(seen)
	_cross()
	var out: Dictionary = _try.out
	if _try.hand == Hand.ALONE:
		out.walk = {"there": seen.end == "light", "time": seen.time, "late": seen.end == "late"}
		return -1
	if _try.hand == Hand.FIGHTS or seen.end == "light":
		out.merge(seen, true)
	if seen.end in ["light", "far", "late"] or seen.kind in ["endless-run", "duel"] or _try.way.is_empty():
		return -1
	return Hand.PASSES if _try.hand == Hand.FIGHTS and seen.end != "down" and not seen.big else Hand.ALONE


func _play_on(until: int) -> void:
	var room := game.room
	var t := _try
	while t.end == "" and Time.get_ticks_usec() < until:
		_step()
		t.steps += 1
		var stands: bool = room.hero.on_floor or room.hero.st == "wall" or room is GameRoof      # whoever hops on one spot does not get away from it
		if stands and room.hero.position.distance_to(t.at) > STUCK.x:
			t.at = room.hero.position
			t.since = t.steps
		if t.end != "":
			return
		if room.reached():
			t.end = "light"
		elif room is GameRun and (room as GameRun).far >= FAR:
			t.end = "far"
		elif t.steps > LONG and not room is GameRing:        # a duel has a clock of its own
			t.end = "time"
		elif t.steps - t.since > STUCK.y and not room is GameRing:
			t.end = "lost"


func _count(out: Dictionary) -> void:
	var room := game.room
	out.merge({"kind": game.kind, "end": _try.end, "time": snappedf(_try.steps / 60.0, 0.1), "hits": _try.hits, "falls": _try.falls, "hearts": room.hero.hp / 2.0, "coins": room.coins.has(), "foes": room.foes_left(),
		"hand": "fights" if _try.hand == Hand.FIGHTS else "passes", "big": room is GameRoof and not (room as GameRoof).burns(), "x": int(room.hero.position.x), "y": int(room.hero.position.y)})
	if room is GameRun:
		out.metres = (room as GameRun).far
	if room is GameRing:
		out.rounds = Array((room as GameRing).sim.wins)


# --- asked and answered -----------------------------------------------------------------------------------------------------------

func _begin(e: String, w: Dictionary) -> void:
	stop()
	_asked = {"e": e, "id": w.id if w.get("id") is String else ""}
	_choices = game.limits.clean(w.choices) if w.get("choices") is Dictionary else game.mine


func _answer(what: Dictionary) -> void:
	var to := _asked
	_asked = {}
	_try = {}
	_choices = {}
	game._say(what.merged(to, true))


## Whatever is going on here ends now, and nothing of it stays.
func stop() -> void:
	_turn += 1
	_clear()
	if not _asked.is_empty():
		_answer({"error": "stopped"})
