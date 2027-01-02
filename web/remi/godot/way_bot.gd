class_name WayBot
extends GameBot
## Plays the way that Remi Game Studio found through a room (remi.json, "way"): goes to where a flight begins, stands still, and presses what stands there.
## Foes on the way are fought like GameBot does it, or walked past (fights = false: they must not hurt then). When a blow threw it off the way, it looks for the nearest place where the way comes by.
##   bot = WayBot.new(room, way); room.hero.control = bot.think

const NEAR: int = 1                    # px beside the place are good enough
const PATIENCE: int = 420              # steps without coming on: once more from the place where it stands

var way: Array = []                    # [[x, y, [[buttons, steps], ...]], ..., [x, y]]
var leg: int = 0
var fights: bool = true
var lost: int = 0                      # how often it had to look for the way again
var _keys: Array = []
var _playing: bool = false
var _since: int = 0
var _astray: bool = false              # a blow threw it to where the way does not come by: it climbs like GameBot until it stands on the way again


func _init(of: GameRoom, found: Array) -> void:
	super(of)
	way = found
	marks = []
	for l: Array in way:
		marks.append(Vector2(l[0], l[1]))
	if marks.is_empty():
		marks.append(of.goal)


func think() -> int:
	var hero := room.hero
	steps += 1
	for what: String in [hero.st, hero.attack.name if hero.attack != null else hero.st]:
		if not seen.has(what):
			seen[what] = steps
	at = mini(leg, marks.size() - 1)
	if way.is_empty() or not ActStep.running():
		return hero.held if _playing else 0
	if _playing:
		if hero.st in ["hurt", "dead"]:
			_playing = false
		else:
			return _play(hero)
	if _astray and hero.on_floor and hero.st == "stand":
		_look_again(hero)
	if _astray:
		steps -= 1                         # it is counted there too
		return super()
	if hero.st in ["dash", "wall", "air", "hurt"]:
		return 0
	var foe := _foe_near() if fights else null
	if foe != null:
		_since = 0
		return _fight(hero, foe)
	if hero.st == "attack":
		return 0
	_since += 1
	if absf(hero.position.y - marks[at].y) > 2.0 or _since > PATIENCE:
		_look_again(hero)
	return _go_to(hero, marks[at].x)


## The presses of this flight, then empty hands until he stands.
func _play(hero: GameHero) -> int:
	if _keys.is_empty():
		if hero.on_floor and hero.st == "stand":
			_playing = false
			_since = 0
			leg = mini(leg + 1, way.size() - 1)
		return 0
	var bits: int = _keys[0][0]
	_keys[0][1] -= 1
	if _keys[0][1] <= 0:
		_keys.pop_front()
	return bits


func _go_to(hero: GameHero, x: float) -> int:
	var far := x - hero.position.x
	if absf(far) <= NEAR:
		if hero.vel.x == 0.0 and hero.on_floor and hero.st == "stand" and hero.t > 8 and way[leg].size() > 2:
			_keys = (way[leg][2] as Array).duplicate(true)
			hero.rest = Vector2.ZERO                          # the way was looked for from a whole point of the picture
			_playing = true
			return _play(hero)
		return 0
	var stops: float = hero.vel.x * hero.vel.x / (2.0 * hero.feel.run_speed / hero.feel.stop_steps) + absf(hero.vel.x)      # px he still goes when the stick is let go
	if hero.vel.x * far > 0.0 and absf(far) <= stops:
		return 0
	return ActInput.RIGHT if far > 0.0 else ActInput.LEFT


## The last place of the way at this height that he can walk to.
func _look_again(hero: GameHero) -> void:
	lost += int(not _astray)
	_since = 0
	for i in range(way.size() - 1, -1, -1):
		if absf(marks[i].y - hero.position.y) <= 2.0 and _walks(hero, marks[i].x):
			leg = i
			_astray = false
			return
	_astray = true
	leg = 0
	for i in marks.size():                 # the last place that he can still go down or climb to: nearest across
		if absf(marks[i].x - hero.position.x) < absf(marks[leg].x - hero.position.x):
			leg = i
	at = leg


func _walks(hero: GameHero, x: float) -> bool:
	var b := hero.box()
	var from := minf(b.position.x, b.position.x + x - hero.position.x)
	for step in range(0, int(absf(x - hero.position.x)) + 1, 12):
		var r := Rect2i(int(from) + step, b.position.y, b.size.x, b.size.y)
		if ActWorld.solid(r) or ActWorld.spikes(r) or not (ActWorld.solid(Rect2i(r.position.x, r.end.y, r.size.x, 1)) or ActWorld.one_way(r.end.y, r.position.x, r.end.x)):
			return false
	return true
