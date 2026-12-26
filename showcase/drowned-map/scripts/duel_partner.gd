class_name DuelPartner
extends RefCounted
## One who duels with Remi, with all he wears: painted figure, his motion, the three warnings, his lamps, his words.
##   DuelCrew: DuelPartner.odo(scene, at)   DuelPartner.toll_keeper(scene, at)        -> partner.foe, .skin, .moves

var foe: CmbFoe
var skin: PntSkin
var moves: DuelMoves
var warn: DuelWarn
var lamps: DuelLamps = null
var talk: DuelTalk


static func make(scene: CmbScene, name: String, folder: String, at: Vector2, of_seed: int = 5) -> DuelPartner:
	var p := DuelPartner.new()
	p.foe = scene.duelist(name, at, {}, of_seed)
	p.foe.go("move")
	p.skin = DuelMoves.wear(p.foe, folder)
	MapImpact.on(p.foe, p.skin)
	p.moves = p.skin.moves as DuelMoves
	p.warn = DuelWarn.on(p.foe)
	p.talk = DuelTalk.of(p.foe, name)
	return p


## The teacher. He leans on his stick until he is asked.
static func odo(scene: CmbScene, at: Vector2, of_seed: int = 5) -> DuelPartner:
	var p := make(scene, "odo", "res://game/art/odo_stick", at, of_seed)
	p.foe.duel.stop = true
	p.moves.ready_ = false
	return p


static func toll_keeper(scene: CmbScene, at: Vector2, of_seed: int = 5) -> DuelPartner:
	return keeper(scene, "toll_keeper", at, of_seed)


## Whoever stands in a story and has lamps: a figure of this game, and its lamps in the order in which they go out.
const LAMPS: Dictionary = {"toll_keeper": ["lamp_b_1", "lamp_a_1"], "warden": ["lamp_b_1", "lamp_c_1", "lamp_a_1"], "fisher": ["lamp_c_1", "lamp_b_1", "lamp_a_1"]}


static func keeper(scene: CmbScene, name: String, at: Vector2, of_seed: int = 5) -> DuelPartner:
	var p := make(scene, name, "res://game/art/" + name, at, of_seed)
	var which: Array[String] = []
	which.assign(LAMPS[name])
	p.lamps = DuelLamps.on(p.foe, p.skin, which)
	if name == "warden":
		p.lamps.tones[2] = Color("#7fc4ff")            # the one that drinks
	if name == "fisher":
		for i in 3:
			p.lamps.tones[i] = Color("#8ff0ff")
	return p


func is_near(hero: CmbHero, bodies: float) -> bool:
	return is_instance_valid(foe) and absf(foe.position.x - hero.position.x) < bodies * hero.feel.size.y and absf(foe.position.y - hero.position.y) < hero.feel.size.y


func begins() -> void:
	foe.duel.again()
	moves.ready_ = true
	foe.rest_left = 40


func rests() -> void:
	foe.duel.stop = true
	moves.ready_ = false


func gone() -> void:
	if is_instance_valid(foe):
		foe.free()
