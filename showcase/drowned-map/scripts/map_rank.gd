class_name MapRank
extends RefCounted
## How well a fight went: C, B, A or S, for the length of his chain, for what it cost him and how quick he was. Gold for it, the best one is kept (tale.now.ranks).
##   var r := MapRank.of(play); r.begins(row); r.step(); r.ends() -> 0 .. 3
## Every won fight can be fought again (MapPageAgain), by whoever wants a better letter or more gold; harder ones pay twice.

const LETTERS: Array[String] = ["C", "B", "A", "S"]
const FROM: Array[float] = [0.0, 42.0, 64.0, 84.0]        # points of 100
const GOLD: Array[int] = [4, 10, 20, 35]
const CHAIN: float = 4.5                   # strokes in a row for each foe that count as full
const HURTS: float = 70.0                  # health lost that brings no point at all for it
const EACH: float = 5.5                    # seconds for one foe
const DUEL: float = 75.0                   # and for a duel
const HARDER: Vector2 = Vector2(1.7, 1.5)  # times the health and the damage of the others

var play: MapPlay
var row: Dictionary = {}
var on: bool = false
var steps: int = 0
var chain: int = 0
var hurt: int = 0
var last: Dictionary = {}                  # of the fight before: {"rank", "points", "gold", "new"}


static func of(p: MapPlay) -> MapRank:
	var r := MapRank.new()
	r.play = p
	p.stage.remi.was_hurt.connect(func(d: int) -> void: r.hurt += d)
	return r


func begins(row_: Dictionary) -> void:
	row = row_
	on = true
	steps = 0
	chain = 0
	hurt = 0


func step() -> void:
	if not on:
		return
	steps += int(play.fights)
	if CmbCounter.current != null and is_instance_valid(CmbCounter.current):
		chain = maxi(chain, CmbCounter.current.count)


static func points(row_: Dictionary, chain_: int, hurt_: int, seconds: float) -> float:
	var duels: bool = row_.get("do", "") == "duel"
	var many := maxi((row_.get("foes", []) as Array).size(), 1)
	var par := DUEL if duels else many * EACH + 6.0
	var whole := 14.0 if duels else many * CHAIN
	return 40.0 * minf(chain_ / whole, 1.0) + 38.0 * clampf(1.0 - hurt_ / HURTS, 0.0, 1.0) + 22.0 * clampf(par / maxf(seconds, 1.0), 0.0, 1.0)


static func rank(of_points: float) -> int:
	var out := 0
	for i in FROM.size():
		if of_points >= FROM[i]:
			out = i
	return out


## It is won: the letter, the gold, and whether it is better than ever.
func ends() -> int:
	if not on:
		return -1
	on = false
	var p := points(row, chain, hurt, steps / 60.0)
	var r := rank(p)
	var ranks: Dictionary = play.tale.now.get_or_add("ranks", {})
	var flag := play.beats.flag(row.id)
	var before: int = int(ranks.get(flag, -1))
	var again: bool = play.tale.now.get("again", {}).get("flag", "") == flag
	var gold := roundi(GOLD[r] * (1.0 + 0.08 * (row.get("foes", []) as Array).size()) * (2.0 if again and is_harder(play.tale) else 1.0))
	ranks[flag] = maxi(before, r)
	last = {"rank": r, "points": p, "gold": gold, "new": r > before}
	play.tale.bag.pay_in(gold)
	return r


static func is_harder(tale: TalGame) -> bool:
	return bool(tale.now.get("harder", false))


## All fights of the game he has won: [{"room", "row", "flag", "nth"}], in the order of the way.
static func won(tale: TalGame) -> Array:
	var out: Array = []
	for room: String in MapStage.rooms():
		var n := 0
		for r: Dictionary in MapBeats.all().get(room, []):
			if not r.do in ["wave", "duel"]:
				continue
			n += 1
			var flag := "beat.%s.%s" % [room, r.id]
			if flag in tale.now.flags or tale.now.get("again", {}).get("flag", "") == flag:
				out.append({"room": room, "row": r, "flag": flag, "nth": n})
	return out
