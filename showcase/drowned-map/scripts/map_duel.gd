class_name MapDuel
extends Node
## A duel in the middle of the story. Before it the other one stands there and waits; in it the camera goes near and both his lamps are seen at the top; beaten he kneels, and after the talk he stands again.
## rooms.json: "keeper": [who, x, the beat that is his]. beats.json: {"do": "duel", "lock": [from, to]}. MapPlay makes it and tells it when.
##   duel.begins(row)        duel.over.connect(...)        duel.waits(true) while somebody speaks

signal over()

const REST: int = 60                        # steps until his first row
const STANDS: int = 70                      # steps in which he gets up again
const TIRES: Vector2 = Vector2(0.14, 0.5)   # each time Remi falls he has so much less balance the next time, down to this part
const DARK: float = 0.46                    # how much of the light he takes with him
const EASY: float = 0.6                     # of his balance, for who has chosen easy fights

var play: MapPlay
var keeper: DuelPartner
var who: String
var fights: bool = false
var hud: DuelHud
var eye: DuelEye
var _up: int = -1
var _dark: float = 0.0
var _dims: float = 0.0
var _lock: Vector2 = Vector2.ZERO           # the two ends of the bridge: neither of them leaves it


static func of(p: MapPlay) -> MapDuel:
	if not p.stage.row.has("keeper"):
		return null
	var d := MapDuel.new()
	var row: Array = p.stage.row.keeper
	d.play = p
	d.who = row[0]
	d.keeper = DuelPartner.keeper(p.stage.scene, d.who, p.stage.stands(float(row[1])))
	d.keeper.foe.facing = -1
	d.keeper.foe.duel.stop = true
	d._aside(true)
	MapStage.plain(d.keeper.skin)
	p.add_child(d)
	return d


## Who only stands there is no foe: nobody strikes him, he takes no turn, and no crowd waits for him to fall.
func _aside(yes: bool) -> void:
	var f := keeper.foe
	f.hurt.on = not yes
	CmbFoe.all.erase(f)
	if not yes:
		CmbFoe.all.append(f)


func begins(row: Dictionary) -> void:
	_lock = Vector2(row.lock[0], row.lock[1])
	var f := keeper.foe
	var remi := play.stage.remi
	fights = true
	_aside(false)
	f.duel.balance.most *= maxf(1.0 - TIRES.x * int(play.tale.now.get("fell_to_" + who, 0)), TIRES.y)
	if MapRank.is_harder(play.tale) and play.tale.now.has("again"):
		f.duel.balance.most *= MapRank.HARDER.x
		f.data.damage = roundi(float(f.data.damage) * MapRank.HARDER.y)
	if MapSettings.is_on("easy"):
		f.duel.balance.most *= EASY
	var level := MapHard.of(play.tale) - 1
	f.duel.balance.most *= MapHard.HEALTH[level]
	f.set_meta("bite", MapHard.bite(play.tale) * (MapRank.HARDER.y if MapRank.is_harder(play.tale) and play.tale.now.has("again") else 1.0))
	f.duel.stop = false
	f.rest_left = REST
	keeper.talk.says("hello", 0, 120)
	remi.skill.fight_begins()
	hud = DuelHud.over(play.game.layer, remi)
	hud.alone = true
	hud.foe = f
	eye = DuelEye.watch(remi)
	eye.calm = ActJuice.calm
	eye.foe = f
	play.game.view.world.add_child(eye)
	play.game.hears(f)
	f.lamp_out.connect(func(_f: CmbFoe, left: int) -> void:
		MapSounds.play("lamp_out")
		if left > 0:
			keeper.talk.says("rises", left - 1)
		if who == "warden":
			_dark = DARK if left == 2 else 0.0             # he shuts his lantern; then it cracks, and everything he took shines out of it
			if left == 1:
				_cracks()
		elif who == "fisher":
			_dark = 0.24 if left == 2 else 0.0
			if left == 1:
				play.game.whisper.says("mote", "surprised", play.tale.book.t("map_ui.cracks2"))
				ActJuice.shake(0.6))
	f.died.connect(_beaten)
	remi.died.connect(_lost)


## Somebody speaks, or it is dark between two rooms: he only wards.
func waits(yes: bool) -> void:
	if fights:
		keeper.foe.duel.stop = yes


func _lost() -> void:
	if fights:
		play.tale.now["fell_to_" + who] = int(play.tale.now.get("fell_to_" + who, 0)) + 1


func _beaten(_f: ActFoe) -> void:
	if not fights:
		return
	fights = false
	_dark = 0.0
	var tale := play.tale
	var xp: int = tale.book.foes[who].xp
	var loot := tale.beat(who)
	MapLoot.burst(play.stage.scene.world, keeper.foe.middle(), loot, tale, keeper.foe.position.y)
	MapDeeds.counts(tale, "foes")
	var more := roundi(xp * float(SkillBook.sums(tale).get("xp", 0.0)))
	tale.levels.add(more)
	play.stage.signs.numbers.say("+%d XP" % (xp + more), keeper.foe.middle() - Vector2(0, 120), 1, Vector2.ZERO, "gift")
	over.emit()


## He has said what he had to say: up again, and he stands beside his open boom.
func rises() -> void:
	if keeper.foe.st == "dead" and _up < 0:
		_up = 0


## His back is at the end of the bridge: he goes no farther, or he would stand behind his own boom where nobody can reach him. Whoever presses him there is pushed back a little.
func _stays() -> void:
	var f := keeper.foe
	var from := _lock.x + MapWaves.EDGE
	var end := _lock.y - MapWaves.EDGE
	if f.position.x >= from and f.position.x <= end:
		return
	var to := clampf(f.position.x, from, end)
	f.position.x = move_toward(f.position.x, to, MapWaves.PUSHES * 2.0)
	f.vel.x = 0.0
	var remi := play.stage.remi
	var near := (remi.position.x - f.position.x) * signf(to - f.position.x if to != f.position.x else (from + end) * 0.5 - to)
	if remi.on_floor and near > -40.0 and near < 0.6 * remi.feel.size.y:
		remi.pushed(Vector2i(roundi(signf((from + end) * 0.5 - to) * 8.0), 0))


## Nerin's drop flies into the lantern, or the one Remi carries: ice where there was glass.
func _cracks() -> void:
	MapSounds.play("lamp_on")
	SndBox.play("duel_ice_breaks", keeper.foe, 0.0)
	play.game.whisper.says("nerin" if "nerin" in play.tale.now.flags else "mote", "glad", play.tale.book.t("map_ui.cracks"))
	if play.game.nerin != null:
		play.game.nerin.skin.play("frost")
	MapFlies.rise(play.stage, keeper.lamps.where(2))


func _exit_tree() -> void:
	if is_instance_valid(hud):
		hud.queue_free()
		hud = null
	if _dims > 0.0 and is_instance_valid(play.game.layer):
		play.game.layer.dims(0.0)


func _physics_process(_delta: float) -> void:
	if _dims != _dark:
		_dims = move_toward(_dims, _dark, 0.006)
		play.game.layer.dims(_dims)
	if not is_instance_valid(keeper.foe):
		return
	if fights:
		_stays()
	if not fights and eye != null and is_instance_valid(eye) and keeper.foe.t > 150:
		eye.foe = null
		if is_instance_valid(hud):
			hud.queue_free()
			hud = null
	if _up >= 0:
		_up += 1
		keeper.moves.up_again = clampf(_up / float(STANDS), 0.0, 1.0)
