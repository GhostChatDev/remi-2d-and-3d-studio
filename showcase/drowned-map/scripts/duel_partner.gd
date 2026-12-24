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
	var p := make(scene, "toll_keeper", "res://game/art/toll_keeper", at, of_seed)
	p.lamps = DuelLamps.on(p.foe, p.skin, ["lamp_b_1", "lamp_a_1"])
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
