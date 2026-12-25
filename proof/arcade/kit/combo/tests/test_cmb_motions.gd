extends TestKit
## Two ways and then the button: a motion is a word of the list, and only where the list has a line for it.

const A := ActInput.ATTACK
const R := ActInput.RIGHT
const L := ActInput.LEFT
const D := ActInput.DOWN
const U := ActInput.UP

var bits: int = 0
var hero: CmbHero
var list: CmbList


func run() -> void:
	list = CmbList.open()
	for line: Array in [["dash hit", "pole"], ["scoop hit", "wheel"], ["spring hit", "rise"], ["whip hit", "bell"]]:
		list.data.ground[line[0]] = line[1]
	check(list.problems().is_empty(), "the list knows these words: %s" % [list.problems()])
	var stage := Node2D.new()
	root.add_child(stage)
	var scene := CmbScene.make(stage, CmbScene.yard(48), {"feel": false, "camera": false, "list": list})
	hero = scene.hero
	hero.control = func() -> int: return bits
	for side: int in [1, -1]:
		var f := R if side > 0 else L
		var b := L if side > 0 else R
		for one: Array in [["dash", [f, f], "pole"], ["scoop", [D, f], "wheel"], ["spring", [D, U], "rise"], ["whip", [b, f], "bell"]]:
			check(await _does(side, one[1], 3, 2, 2) == one[2], "%s, %d: %s" % [one[0], side, hero.move_name])
			check(await _does(side, one[1], 3, 0, 0) in [one[2], "reed_1"] , "%s, %d, without a rest between them: %s" % [one[0], side, hero.move_name])
		check(await _does(side, [D | 0, D | f, f], 3, 0, 0) == "wheel", "rolled over the corner of the cross, as thumbs do: %s" % hero.move_name)
		check(await _does(side, [f], 3, 2, 2) == "reed_1", "once forward is no motion: %s" % hero.move_name)
		check(await _does(side, [f, f], 3, 20, 2) == "reed_1", "too slow is none: %s" % hero.move_name)
		check(await _does(side, [f, f], 3, 2, 18) == "reed_1", "and none long before the press: %s" % hero.move_name)
	# a list without such lines: nothing has changed
	for word: String in ["dash hit", "scoop hit", "spring hit", "whip hit"]:
		list.data.ground.erase(word)
	check(await _does(1, [D, U], 3, 2, 2) == "reed_1" and await _does(1, [R, R], 3, 2, 2) == "reed_1", "a list without a line for it goes on as before: %s" % hero.move_name)
	stage.free()


func _does(side: int, ways: Array, holds: int, rests: int, waits: int) -> String:
	bits = 0
	for i in 90:
		await physics_frame
	hero.facing = side
	for i in ways.size():
		await _go(holds, ways[i])
		await _go(rests if i < ways.size() - 1 else waits, 0)
	hero.move_name = ""
	await _go(2, A)
	await _go(3, 0)
	return hero.move_name


func _go(n: int, buttons: int) -> void:
	for i in n:
		bits = buttons
		await physics_frame
