extends FightBench
## The four fighters of the game: fair data, combos that work and never run on for ever, and nobody far too strong.

const MOST_HITS: int = 7
const MATCHES: int = 8             # for each pair of fighters, half from each side


func run() -> void:
	for id in StrRoster.IDS:
		var c := StrRoster.data(id)
		check(c.problems().is_empty(), "%s: nothing wrong with its %d moves %s" % [id, c.moves.size(), c.problems()])
		check(c.moves.size() >= 18 and c.moves.size() <= 24, "%s: a small and whole set of %d moves" % [id, c.moves.size()])
	for id: String in ["juno", "vesna"]:
		_combos(id)
	_balance()


func _combos(id: String) -> void:
	var c := StrRoster.data(id)
	var bad: Array[String] = []
	for combo: Dictionary in c.combos:
		for start: String in combo.start:
			var got := FightLab.new(c, StrRoster.data("suna")).play([start] + combo.then, {"meter": combo.has("cost")})
			if not got.whole:
				bad.append("%s %s: %d hits" % [start, combo.then, got.hits])
	check(bad.is_empty(), "%s: all %d combos in the data work %s" % [id, c.combos.size(), bad])
	for by: String in ["damage", "hits"]:
		var lab := FightLab.new(c, StrRoster.data("suna"))
		var best := lab.search({"by": by, "wall": true, "counter": true, "meter": true, "width": 8})
		var share: int = best.damage * 100 / StrRoster.data("suna").hp
		check(best.hits >= 2 and best.hits <= MOST_HITS and share <= 52, "%s, most %s with everything: %d hits, %d%% of a bar: %s" % [id, by, best.hits, share, ", ".join(best.path)])


## Level 5 against level 5, everyone against everyone, from both sides, rounds counted.
func _balance() -> void:
	var won := {}
	var played := {}
	for i in StrRoster.IDS.size():
		for j in i:
			var a := StrRoster.IDS[i]
			var b := StrRoster.IDS[j]
			for n in MATCHES:
				var ids: Array[String] = [a, b]
				if n % 2 == 1:
					ids.reverse()
				var sim := FightSim.new(StrRoster.rules(), StrRoster.data(ids[0]), StrRoster.data(ids[1]), n + 1)
				var left := FightCpu.new(5, n * 11 + i * 3 + 1)
				var right := FightCpu.new(5, n * 17 + j * 5 + 2)
				while sim.phase != "over":
					sim.step(left.think(sim, 0), right.think(sim, 1))
				for who in 2:
					won[ids[who]] = won.get(ids[who], 0) + sim.wins[who]
					played[ids[who]] = played.get(ids[who], 0) + sim.wins[0] + sim.wins[1]
	for id in StrRoster.IDS:
		var share: int = won[id] * 100 / played[id]
		check(share >= 35 and share <= 65, "%s wins %d%% of %d rounds against the other three" % [id, share, played[id]])
