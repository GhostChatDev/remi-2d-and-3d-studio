class_name GameClimber
extends GameHero
## The hero of the castle: he begins without the skills of GameHalls.SKILLS and learns each where it lies.

var skills: Array[String] = []         # letters of GameHalls.SKILLS that he has found
var did: Dictionary = {}               # kinds of jumps so far: floor, dash, air, wall


func _init() -> void:
	super()
	jumped.connect(func(kind: String) -> void: did[kind] = true)


## Also when his numbers change while he plays: what he has not found he can not do.
func set_feel(f: ActFeel) -> void:
	f.air_jump_height *= GameHalls.TIMES.wings
	for letter: String in GameHalls.SKILLS:
		if not letter in skills:
			f.lock(GameHalls.SKILLS[letter].skill)
	super(f)


func learn(letter: String) -> void:
	if not letter in skills:
		skills.append(letter)
	feel.unlock(GameHalls.SKILLS[letter].skill)
