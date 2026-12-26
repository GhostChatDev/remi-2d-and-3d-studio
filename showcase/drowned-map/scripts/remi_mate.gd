class_name RemiMate
extends NerinMate
## Remi beside Nerin when she leads: he walks her way, and who comes near gets his pencil. No water, no skills of his own.

const NEAR: float = 1.25                   # body heights: from here he strikes
const ROW: Array = [["tip", "sword_1"], ["swing", "sword_2"], ["eraser_end", "sword_3"]]
const STEPS: Vector3i = Vector3i(8, 4, 15)      # before, while and after it hits
const BEHIND: float = 0.85
const DAMAGE: int = 7

var _nth: int = 0
var _rests: int = 40


static func along(g: MapGame) -> RemiMate:
	return dressed(RemiMate.new(), g, "remi_mate", "res://game/art/remi", 1.0) as RemiMate


func _hand_at() -> Vector2:
	return position + Vector2(facing * 0.3, -0.5) * MapStage.TALL


func _remembers() -> Array[String]:
	return []


func calls() -> bool:
	return false


func state() -> Dictionary:
	var s := super()
	if _casts != "":
		var t := _left
		for part: Array in [["startup", STEPS.x], ["active", STEPS.y], ["recovery", STEPS.z]]:
			if t < int(part[1]):
				s.merge({"clip": ROW[_nth][1], "phase": part[0], "t": float(t) / int(part[1]), "attack": ROW[_nth][0], "state": "attack"}, true)
				break
			t -= int(part[1])
	return s


func _fights() -> void:
	_rests = maxi(_rests - 1, 0)
	for f: CmbFoe in CmbFoe.all:                  # a duel is between two: he stands behind her and keeps his pencil still
		if f.st != "dead" and f.duel != null and f.position.distance_to(position) < 6.0 * MapStage.TALL:
			_casts = ""
			facing = signf(f.position.x - hero.position.x) if f.position.x != hero.position.x else facing
			var to := hero.position.x - facing * BEHIND * MapStage.TALL
			if on_floor and (position.x - to) * facing > 8.0 and _has_floor(to):
				position = Vector2(move_toward(position.x, to, 7.0), game.stage.stands_from(position.x, position.y - 40.0))
				_trail.clear()
			return
	if _casts != "":
		_left += 1
		if _left == STEPS.x:
			_strikes()
		if _left >= STEPS.x + STEPS.y + STEPS.z:
			_casts = ""
			_nth = (_nth + 1) % ROW.size()
			_rests = 10 if _nth > 0 else 70
		return
	var foe := nearest(NEAR * 1.3)
	if foe == null or _rests > 0 or not on_floor or _going or game.is_quiet():
		return
	facing = signf(foe.position.x - position.x) if foe.position.x != position.x else facing
	_casts = "tip"
	_left = 0
	SndBox.play("duel_slash_%d" % (1 + _nth % 2), self, 0.08)


func _strikes() -> void:
	var h := float(hero.feel.size.y)
	var r := Rect2i(int(position.x - (0.1 if facing > 0 else NEAR) * h), int(position.y - 1.0 * h), int((NEAR + 0.1) * h), int(h))
	ActBox.strike(ActBox.HERO, r, _blow("remi_mate", DAMAGE, facing, {"knock": facing * 1.4 * h / 60.0, "stun": 20}), {})


func _paint() -> void:
	if skin != null and is_instance_valid(hero) and visible and _bubble > 0.0:
		_draws_bubble(float(hero.feel.size.y))
		_pack.flush(_over)
