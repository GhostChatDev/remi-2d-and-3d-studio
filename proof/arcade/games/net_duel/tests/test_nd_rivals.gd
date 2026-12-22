extends TestKit
## The four of the tour: fair fighters by the rules of the kit, and four different ways to fight, not one with four coats.


func run() -> void:
	for rules: String in ["arena_3d", "classic_2d"]:
		var ways: Array[Dictionary] = []
		for station in NdRival.STATIONS.size():
			ways.append(_way(station, rules))
		for a in ways.size():
			for b in a:
				check(_apart(ways[a], ways[b]) > 0.45, "%s: %s and %s do different things (%d %% apart)" % [rules, NdRival.STATIONS[a].who, NdRival.STATIONS[b].who, _apart(ways[a], ways[b]) * 100])


## Fights against the same computer player and counts what he starts, by the moves of the kit, whatever he calls them.
func _way(station: int, rules: String) -> Dictionary:
	var they := NdRival.fighter(station, rules)
	var data := NetSetup.fighter(they.base, they.more)
	check(data.problems().is_empty(), "%s, %s: %s" % [data.name, rules, "a fair fighter" if data.problems().is_empty() else str(data.problems())])
	var count: Dictionary = {}
	var all: int = 0
	var own: int = 0
	for n in 5:
		var sim := NetSetup.make_sim({"rules": rules, "a": FightData.ids(rules)[n % 2], "b": they.base, "b_more": they.more, "seed": n, "intro": 0})
		var cpu: Array[FightCpu] = [FightCpu.new(3, n), FightCpu.new(NdRival.STATIONS[station].level, n + 9)]
		var was: int = -1
		for i in 3000:
			sim.step(cpu[0].think(sim, 0), cpu[1].think(sim, 1))
			var f := sim.fighters[1]
			if f.move_id >= 0 and (f.move_id != was or f.t == 1):
				var move := f.move_name()
				count[move] = count.get(move, 0) + 1
				all += 1
				own += int(they.more.moves.has(f.move_name()))
			was = f.move_id
	for move: String in count:
		count[move] = float(count[move]) / all
	check(own > all * 0.2, "%s, %s: %d of %d moves are his own" % [data.name, rules, own, all])
	return count


## 0 = the same moves equally often, 1 = nothing in common.
func _apart(a: Dictionary, b: Dictionary) -> float:
	var out: float = 0.0
	for move: String in a.merged(b):
		out += absf(a.get(move, 0.0) - b.get(move, 0.0)) / 2.0
	return out
