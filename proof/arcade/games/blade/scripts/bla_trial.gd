class_name BlaTrial
extends RefCounted
## One trial while it runs: listens to the world and says when the task is done.

var i: int = 0
var data: Dictionary
var stage: BlaStage
var done: bool = false
var steps: int = 0
var count: int = 0                   # how far the task is
var wanted: int = 1
var _blows: Array = []
var _attack: int = -1                # the attack that is counted for "many"
var _quiet: int = 0


static func make(which: int) -> BlaTrial:
	var t := BlaTrial.new()
	t.i = which
	t.data = BlaTrials.ALL[which]
	t.stage = BlaStage.from(t.data.look, BlaTrials.lines(which), {"ways": [], "fights": [], "boss": ""}, BlaFeel.SKILLS, 0)
	t.wanted = t.data.get("count", (t.data.get("blows", [0]) as Array).size())
	return t


## After the stage is in the tree.
func begin() -> void:
	for x: int in data.get("dummies", []):
		var d := stage.add_foe("dummy", Vector2(x * 16, 160))
		d.facing = -1
	for f: Array in data.get("foes", []):
		stage.add_foe(f[0], Vector2(f[1] * 16, 160))
	stage.hit_landed.connect(_hit)


func _hit(blow: String, foe: ActFoe) -> void:
	if done:
		return
	_quiet = 0
	match data.task:
		"blows":
			_blows.append(blow)
			if _blows.size() > wanted:
				_blows.pop_front()
			count = _blows.size()
			while count > 0 and _blows.slice(-count) != (data.blows as Array).slice(0, count):
				count -= 1
		"hits": count += 1
		"air":
			count = count + 1 if foe.st == "fly" else 0
		"many":
			var now := stage.hero.steps - stage.hero.t
			if blow == data.blow:
				count = count + 1 if now == _attack else 1
				_attack = now


## True in the step in which it is done.
func step() -> bool:
	if done:
		return false
	steps += 1
	_quiet += 1
	if _quiet > BlaRank.GAP and data.task in ["blows", "hits", "air"]:
		count = 0
		_blows.clear()
	match data.task:
		"cuts": count = stage.shots.cuts
		"flag":
			var at := stage.map.spawn("F")
			count = int(stage.hero.box().intersects(Rect2i(int(at.x) - 8, int(at.y) - 30, 16, 30)))
	done = count >= wanted
	return done


func seconds() -> float:
	return steps / 60.0


func gold() -> bool:
	return seconds() <= float(data.gold)
