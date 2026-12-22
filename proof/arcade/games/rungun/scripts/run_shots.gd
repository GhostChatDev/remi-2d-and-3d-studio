class_name RunShots
extends ActShots
## All shots of the game: those of the kit, and more on top of them, as data of a shot:
##   art (picture), grow px a step, slow (part of the speed kept), faster / most (px a step), kind ("fire" sets people alight),
##   boom (radius px) with boom_damage, trail (smoke). Hits of small shots do not stop the time and do not shake: there are hundreds.

const RAY_PIECE: int = 8          # px; the laser is a row of small boxes


static func here() -> RunShots:
	return current as RunShots


func _init() -> void:
	super()
	cap = 120


func _step(s: Dictionary, view: Rect2i) -> void:
	if s.has("grow"):
		s.size = float(s.size) + s.grow
	if s.has("slow"):
		s.v *= s.slow
	if s.has("faster"):
		s.v = s.v.normalized() * minf(s.v.length() + s.faster, s.most)
	if s.get("trail", false) and s.age % 3 == 0:
		RunFx.puff(s.at - s.v.normalized() * 10.0)
	super(s, view)
	if s.life <= 0 and s.has("boom") and view.grow(20).has_point(Vector2i(s.at)):
		RunFx.blast(s.team, s.at, s.boom, s.get("boom_damage", 1), s.owner)


func _hit(s: Dictionary, r: Rect2i) -> void:
	var dir := 1 if s.v.x >= 0.0 else -1
	var hit := {"name": s.get("art", ""), "damage": s.damage, "knock": s.get("knock", 0.6) * dir, "launch": s.get("launch", 0.0), "stun": 6, "freeze": 0, "quiet": true,
		"weight": "light", "from": s.owner, "dir": dir, "kind": s.get("kind", "shot"), "at": s.at}
	var kind: String = hit.kind
	for answer in ActBox.strike(s.team, r, hit, s.done):
		if kind != "fire":
			RunFx.spark(s.at, answer.result == "block")
		if not s.pierce:
			s.life = 0
			return


## A straight line of light: hits everyone on it once, burns weak walls, ends at the first solid thing. Returns that end.
func ray(team: int, from: Vector2, way: Vector2, damage: int, owner: Node, high: int = 8) -> Vector2:
	var view := ActWorld.view().grow(6)
	var done := {}
	var at := from
	while view.has_point(Vector2i(at)):
		var r := Rect2i(Vector2i(at) - Vector2i(high, high) / 2, Vector2i(high, high))
		if ActWorld.solid(Rect2i(r.get_center() - Vector2i.ONE, Vector2i(2, 2))):
			if team == ActBox.HERO:
				ActWorld.strike_walls(r, damage)
			break
		for answer in ActBox.strike(team, r, {"name": "laser", "damage": damage, "knock": 0.0, "stun": 4, "freeze": 0, "quiet": true, "from": owner,
				"dir": 1 if way.x >= 0.0 else -1, "kind": "laser", "at": at}, done):
			RunFx.spark((answer.box as ActBox).rect().get_center(), false)
		at += way * RAY_PIECE
	return at


func _draw() -> void:
	for s in list:
		var at: Vector2 = s.at.round()
		var art: String = s.get("art", "orb")
		match art:
			"orb", "orb_big": RunArt.draw(self, art, s.age / 4 % 4, at)
			"flame": RunArt.draw(self, art, mini(s.age * 9 / 28, 8), at, false, floorf(s.age / 4.0) * 0.8)
			"ball", "sock": RunArt.draw(self, art, s.age / 3 % 8, at)
			"rocket": RunArt.along(self, art, s.age / 2 % 2, at, s.v)
			_: RunArt.along(self, art, 0, at, s.v)
