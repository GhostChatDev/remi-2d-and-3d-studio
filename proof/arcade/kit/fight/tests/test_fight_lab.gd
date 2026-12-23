extends FightBench
## The lab that looks for combos: a counter hit is tried with every move, also with one that is slower than all that the other can do.


func run() -> void:
	for pair: Array in [["tove", "idris"], ["suna", "bram"]]:
		var a := FightData.load_id(pair[0])
		var b := FightData.load_id(pair[1])
		var slowest: int = b.moves.reduce(func(most: int, m: FightMove) -> int: return maxi(most, m.startup), 0)
		var raw: Dictionary = a.raw.duplicate(true)
		var id: String = raw.moves.keys().filter(func(key: String) -> bool: return a.moves[a.place(key)].kind == FightMove.Kind.NORMAL and a.moves[a.place(key)].from & FightMove.From.STAND != 0)[0]
		raw.moves[id].frames[0] = slowest + 4
		var got := FightLab.new(FightData.from_dict(raw), b).search({"counter": true, "wall": true, "starts": [id], "width": 2})
		check(got.all.has(id) and got.missed.is_empty(), "%s: '%s' hits after %d steps, the slowest of %s after %d, and it is still tried as a counter hit" % [pair[0], id, slowest + 4, pair[1], slowest])
		check(FightLab.new(FightData.from_dict(raw), b).play([id], {"counter": true}).hits == 1, "and played by hand, too")
		raw.moves[id].box = [0, 5]
		got = FightLab.new(FightData.from_dict(raw), b).search({"counter": true, "starts": [id], "width": 2})
		check(got.missed == [id], "a move that touches nobody is named, not left out in silence")
