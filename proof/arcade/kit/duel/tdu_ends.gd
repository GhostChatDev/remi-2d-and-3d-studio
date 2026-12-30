class_name TduEnds
extends RefCounted
## The finishing moves as pictures: where both are in each step of TduBook.ENDS, and what flies, shines and sounds. The rules know nothing of it but its length.

const BLAZE: int = 9                   ## steps of one colour under the last blow; one time in a scene, and never for whoever wants it calm
const FULL: int = 5                    ## steps a blow stays at full stretch


## Where whoever does it stands: mm along and high, from the other one.
static func way(who: String, t: float, from: float, ends: int) -> Vector2:
	var keys: Array = TduBook.end_of(who).way
	var was := Vector2(from, 0)
	var at := 0.0
	for key: Array in keys:
		var goal := Vector2(key[1], key[2])
		if ends < 0 and int(keys[-1][1]) > 0 and key[1] > 0:       # no room behind him: he stays on this side
			goal.x = ends
		if key[0] == 0:
			continue
		if t < key[0]:
			var u: float = (t - at) / (float(key[0]) - at)
			return was.lerp(goal, u * u * (3.0 - 2.0 * u) if key[0] - at > 8 else u)
		was = goal
		at = key[0]
	return was


## 1: he looks the way he came, -1: back again.
static func looks_to(who: String, t: float) -> int:
	var out := 1
	for turn: Array in TduBook.end_of(who).get("turns", []):
		if t >= turn[0]:
			out = turn[1]
	return out


static func his(who: String, t: float) -> Vector2:
	var was: Array = TduBook.end_of(who).his[0]
	for key: Array in TduBook.end_of(who).his:
		if t < key[0]:
			var u: float = (t - was[0]) / float(key[0] - was[0])
			var rises: bool = key[2] >= was[2]
			return Vector2(lerpf(was[1], key[1], u), lerpf(was[2], key[2], 1.0 - (1.0 - u) * (1.0 - u) if rises else u * u))
		was = key
	return Vector2(was[1], was[2])


## mm: how high anybody gets in this scene.
static func highest(who: String) -> float:
	var out := 0.0
	for key: Array in TduBook.end_of(who).his + TduBook.end_of(who).way:
		out = maxf(out, key[2])
	return out


static func looks(who: String, t: float) -> Array:
	var was: Array = TduBook.end_of(who).his[0]
	var since := 0.0
	for key: Array in TduBook.end_of(who).his:
		if key[0] > t:
			break
		if key[3] != was[3] or key[3] == "hurt":
			since = key[0]
		was = key
	return [was[3], t - since]


static func blow(who: String, t: float) -> Array:
	var now: Array = TduBook.end_of(who).blows[0]
	for one: Array in TduBook.end_of(who).blows:
		if one[1] <= t:
			now = one
	var wind: int = now[2] - now[1]
	if t < now[2]:
		return [now[0], "startup", clampf((t - now[1]) / wind, 0.0, 1.0), wind]
	if t < now[2] + FULL:
		return [now[0], "active", (t - now[2]) / FULL, wind]
	return [now[0], "recovery", clampf((t - now[2] - FULL) / 50.0, 0.0, 0.5), wind]


## How dark the place is behind them, 0 to 1.
static func dark(who: String, t: float) -> float:
	var most := 0.97 if TduBook.end_word(who) == "flame" and t >= 30 and t < 92 else 0.62
	return most * smoothstep(0.0, 12.0, t) * (1.0 - smoothstep(112.0, 130.0, t))


# --- what is seen and heard at a step ----------------------------------------------------------------------------------------------------------------

static func play(s: TduStage, by: TduFighter, to: TduFighter, t: int) -> void:
	var w := float(s.sim.finish_way)
	var fx := s.fx
	var c := fx.matter_of(by)
	var chest := to.position + Vector2(0, -to.size.y * 0.5)
	var foot := Vector2(to.position.x, to.floor_y - s.sim.floor_[to.body.who] * TduBook.PX)
	for one: Array in TduBook.end_of(by.id).blows:
		if t == one[1] + 1:
			SndLayers.play("swing", {"weight": 3}, by.position)
	fx.rope = [by.tip(), chest] if TduBook.end_word(by.id) == "bait" and t >= 46 and t < 92 else []
	var word := TduBook.end_word(by.id)
	if word == "":
		_plain(s, by, to, t, chest, w)
		return
	match [word, t]:
		["ink", 25]:
			_line_through(fx, chest, Vector2(330 * w, 250), 96.0, TduFx.MATTER.ink[2], c[0], 80)
			_lands(s, by, to, chest, Vector2(w, 0.3), 3, 9)
		["ink", 45]:
			_line_through(fx, chest, Vector2(330 * w, -250), 96.0, TduFx.MATTER.ink[2], c[0], 62)
			_lands(s, by, to, chest, Vector2(w, -0.4), 3, 11)
		["ink", 91]:
			_line_through(fx, chest, Vector2(-560 * w, 14), 84.0, TduFx.MATTER.ink[2], c[0], 24)
			_lands(s, by, to, chest, Vector2(-w, -0.2), 4, 18)
			fx.drops(chest, Vector2(-w * 12, -11), 46, TduFx.MATTER.ink[2])
			ActStep.slow(40, 0.5)
		["water", 31]:
			for k in 9:
				fx.spikes.append({"at": Vector2(foot.x + (k - 4) * 34.0, foot.y + 5.0), "high": to.size.y * (1.12 - 0.09 * absi(k - 4)) if k % 2 == 0 else 80.0, "far": k % 2 == 0, "lean": (k - 4) * 0.05, "age": -absi(k - 4), "lives": 130})
			_lands(s, by, to, chest, Vector2(w, -0.2), 2, 8)
			fx.shards(foot, Vector2(0, -9), 14)
		["water", 88]:
			fx._line(chest + Vector2(-620 * w, 26), chest + Vector2(560 * w, -20), 64.0, c[0], 28, 3)
			fx._line(chest + Vector2(-600 * w, 22), chest + Vector2(530 * w, -18), 22.0, Color.WHITE, 24, 3, true)
			SndLayers.play("hit", {"result": "parry", "weight": 3}, chest)
			ActStep.freeze(12)
		["water", 100]:
			fx.spikes.clear()
			fx.shards(chest, Vector2(w * 9, -7), 46)
			fx.shards(foot, Vector2(-w * 5, -10), 22)
			_lands(s, by, to, chest, Vector2(w, -0.3), 4, 14)
			SndLayers.play("hit", {"weight": 4, "material": "glass"}, chest)
			ActStep.slow(36, 0.5)
		["coin", 27]:
			_lands(s, by, to, chest + Vector2(0, 60), Vector2(w * 0.4, -1), 3, 8)
			_coins(fx, foot, Vector2(0, -16), 14)
		["coin", 53]:
			_lands(s, by, to, chest, Vector2(w * 0.3, -1), 3, 9)
			_coins(fx, chest, Vector2(w * 4, -13), 20)
		["coin", 90]:
			fx._line(foot + Vector2(-420, -8), foot + Vector2(420, -10), 56.0, c[0], 18, 5)
			_lands(s, by, to, foot + Vector2(0, -50), Vector2(w * 0.3, -1), 4, 18)
			_coins(fx, foot, Vector2(0, -21), 46)
			s.signs.bits.puff(foot, Vector2(-5, -1), 1.4, "wood")
			s.signs.bits.puff(foot, Vector2(5, -1), 1.4, "wood")
			ActStep.slow(36, 0.5)
		["flame", 31]:                              # his lantern drinks the light of the place
			SndLayers.play("hit", {"result": "parry", "weight": 2}, chest)
			fx._round(by.position + Vector2(0, -by.size.y * 0.5), 460.0, 0.5, w, c[1], 50.0, 26, 0.0)
			ActStep.freeze(8)
		["flame", 55], ["flame", 67]:
			var up := 1.0 if t == 55 else -1.0
			_line_through(fx, chest, Vector2(300 * -up * w, 190 * up), 70.0, c[2], c[1], 44)
			_lands(s, by, to, chest, Vector2(-up * w, -0.2), 3, 9)
		["flame", 93]:
			for k in 6:                          # a crown of flames around him, open in the middle: one sees whom it hits
				var side := (float(k) - 2.5) + 0.9 * signf(k - 2.5)
				fx._rises(foot + Vector2(side * 62.0, 0), 600.0 - 95.0 * absf(side), 30.0 * side, c[k % 2], 54.0, 18 + k)
			_lands(s, by, to, chest, Vector2(0.2 * -w, -1), 4, 18)
			ActStep.slow(36, 0.5)
		["bait", 47]:
			_lands(s, by, to, chest, Vector2(-w, -0.7), 2, 8)
		["bait", 66], ["bait", 74], ["bait", 82]:
			fx.beams.append({"x": to.position.x + (t - 74) * 11.0 + 24.0, "y": foot.y, "age": 0, "colour": c[0], "wide": 38.0})
			_lands(s, by, to, chest, Vector2(0.2 * (t - 74) / 8.0, 1), 2, 5)
		["bait", 94]:
			fx.beams.clear()
			_lands(s, by, to, foot + Vector2(0, -60), Vector2(w * 0.4, -1), 4, 18)
			fx._line(foot + Vector2(-380, -8), foot + Vector2(380, -10), 52.0, c[0], 18, 5)
			fx.drops(foot, Vector2(0, -18), 36, c[1])
			ActStep.slow(36, 0.5)


## A scene of a game's own: every blow draws a line through him where it lands, the last one is the heavy one.
static func _plain(s: TduStage, by: TduFighter, to: TduFighter, t: int, chest: Vector2, w: float) -> void:
	var blows: Array = TduBook.end_of(by.id).blows
	var c := s.fx.matter_of(by)
	for i in blows.size():
		if t != int(blows[i][2]) + 1:
			continue
		var last := i == blows.size() - 1
		var up := -1.0 if i % 2 == 1 else 1.0
		_line_through(s.fx, chest, Vector2(460.0 * w, 20.0) if last else Vector2(320.0 * w, 230.0 * up), 88.0, c[2], c[0], 24 if last else 60)
		_lands(s, by, to, chest, Vector2(w, -0.2 if last else 0.3 * up), 4 if last else 3, 18 if last else 9)
		if last:
			s.fx.drops(chest, Vector2(w * 12, -11), 40, c[0])
			ActStep.slow(36, 0.5)


## One blow of the row: what every blow of the game has (burst, hurt pose, stillness), and its own size.
static func _lands(s: TduStage, by: TduFighter, to: TduFighter, where: Vector2, push: Vector2, weight: int, still: int) -> void:
	to.flash = 4
	to.struck_by(weight, signf(push.x))
	by.is_in_it()
	s.fx.splat(where, push.normalized(), weight, by)
	if weight == 4 and not ActJuice.calm:
		s.fx.blaze = BLAZE
		s.fx.blaze_in = s.fx.matter_of(by)[0].darkened(0.08)
	s.hud.hurts(to.body.who, weight)
	s.signs.bits.strike(where, push, weight)
	SndLayers.play("hit", {"weight": weight, "material": "cloth"}, where)
	ActJuice.shake(0.12 * weight)
	ActStep.freeze(still)
	if weight == 4:                            # the last one: from now on he is a rag doll
		to.doll = TduDoll.new(to, _away(by, to, push))


## He flies away from the one who struck him, not over his head.
static func _away(by: TduFighter, to: TduFighter, push: Vector2) -> float:
	var apart := to.position.x - by.position.x
	return signf(apart) if absf(apart) > 20.0 else (signf(push.x) if absf(push.x) > 0.05 else float(by.facing))


static func _line_through(fx: TduFx, middle: Vector2, half: Vector2, wide: float, dark_: Color, light_: Color, lives: int) -> void:
	fx._line(middle - half, middle + half, wide, dark_, lives, 3)
	fx._line(middle - half * 0.94, middle + half * 0.94, wide * 0.5, light_, lives - 4, 4)


static func _coins(fx: TduFx, at: Vector2, push: Vector2, many: int) -> void:
	fx.drops(at, push, many, TduFx.MATTER.coin[0])
	fx.drops(at, push * 0.8, many >> 1, TduFx.MATTER.coin[1])
