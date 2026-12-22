extends TestKit
## Thousands of AI battles with the real data: no family of creatures and no type may rule, and a better AI must win more.

const FILES: Array[String] = ["res://games/monsters/data/rules.json", "res://games/monsters/data/creatures.json"]
const ROUNDS: int = 14              # battles per pair of families and level
const LEVELS: Array[int] = [10, 24, 36]

var book: MonData


func run() -> void:
	book = MonData.from_files(FILES)
	check(book.problems().is_empty(), "the data has no problems %s" % [book.problems()])
	check(book.creatures.size() >= 14 and book.creatures.size() <= 18, "%d creatures" % book.creatures.size())
	check(book.moves.size() >= 36 and book.items.size() >= 8, "%d moves, %d items" % [book.moves.size(), book.items.size()])
	_chart()
	_families()
	_ai()
	_every_move_is_learned()
	_catching()


func _chart() -> void:
	var fair := true
	for t: String in book.types:
		if t == "plain":
			continue
		var beaten := book.types.keys().filter(func(o: String) -> bool: return t in book.types[o].strong)
		fair = fair and book.types[t].strong.size() == 2 and beaten.size() == 2
	check(fair and book.types.size() == 8, "each of the 7 types beats two and is beaten by two; plain is even with all")


func form_at(line: Array[String], level: int) -> String:
	var kind := line[0]
	for next in line.slice(1):
		if level >= int(book.creatures[kind].evolve.level):
			kind = next
	return kind


func fight(a: Array[MonBeast], b: Array[MonBeast], s: int, ai_a: int, ai_b: int) -> int:
	var battle := MonBattle.new(a, b, s)
	while battle.phase != MonBattle.Phase.OVER and battle.turns < 200:
		for who in 2:
			if battle.needs_new(who):
				battle.replace(who, MonAi.next_one(battle, who, [ai_a, ai_b][who]))
		battle.turn(MonAi.choose(battle, 0, ai_a), MonAi.choose(battle, 1, ai_b))
	return battle.winner


func _families() -> void:
	var lines: Array = []
	for kind: String in book.creatures:
		if book.line_of(kind)[0] == kind:
			lines.append(book.line_of(kind))
	check(lines.size() == 8, "8 families")
	const LONER := "vesperal"   # the spirit of the bell has one full-grown form and is never met below level 20
	var battles := 0
	var type_won := {}
	var type_all := {}
	var total := {}
	for level in LEVELS:
		var won := {}
		var all := {}
		for i in lines.size():
			for j in lines.size():
				if i == j or (level < 20 and LONER in [lines[i][0], lines[j][0]]):
					continue
				for n in ROUNDS:
					var a: Array[MonBeast] = [MonBeast.make(book, form_at(lines[i], level), level)]
					var b: Array[MonBeast] = [MonBeast.make(book, form_at(lines[j], level), level)]
					var w := fight(a, b, level * 100000 + i * 10000 + j * 100 + n, 2, 2)
					battles += 1
					for side: Array in [[i, 0], [j, 1]]:
						var name: String = lines[side[0]][0]
						all[name] = all.get(name, 0) + 1
						won[name] = won.get(name, 0) + (1 if w == side[1] else 0)
						for t: String in book.creatures[name].types:
							type_all[t] = type_all.get(t, 0) + 1
							type_won[t] = type_won.get(t, 0) + (1 if w == side[1] else 0)
		for name: String in won:
			var share: float = 100.0 * won[name] / all[name]
			total[name] = total.get(name, 0.0) + share / LEVELS.size()
			check(share >= 35.0 and share <= 65.0, "level %d: the family of %s wins %.0f%%" % [level, name, share])
	for t: String in type_won:
		var share: float = 100.0 * type_won[t] / type_all[t]
		check(share >= 38.0 and share <= 62.0, "type %s wins %.0f%%" % [t, share])
	check(battles >= 2000, "%d battles played" % battles)


func _ai() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var kinds := book.creatures.keys()
	for pair: Array in [[1, 0], [2, 1], [2, 0]]:
		var won := 0
		for n in 600:
			var teams: Array = [[] as Array[MonBeast], [] as Array[MonBeast]]
			for i in 3:
				var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
				for t: Array[MonBeast] in teams:
					t.append(MonBeast.make(book, kind, 30))
			var strong_first := n % 2 == 0
			var w := fight(teams[0], teams[1], n, pair[0 if strong_first else 1], pair[1 if strong_first else 0])
			won += 1 if w == (0 if strong_first else 1) else 0
		check(won >= 336, "AI %d beats AI %d in %d of 600 battles with the same teams" % [pair[0], pair[1], won])


func _every_move_is_learned() -> void:
	var learned := {MonData.FLAIL: true}
	for kind: String in book.creatures:
		for row: Array in book.creatures[kind].learn:
			learned[row[1]] = true
	var idle := book.moves.keys().filter(func(m: String) -> bool: return not learned.has(m))
	check(idle.is_empty(), "somebody learns every move %s" % [idle])


## How many songs a player needs who weakens a creature first: easy ones 1 to 3, the rare ones more.
func _catching() -> void:
	for row: Array in [["whifflet", 1.0, 2.6], ["rimekit", 1.2, 3.5], ["fernip", 2.0, 8.0]]:
		var songs := 0
		var got := 0
		for s in 1500:
			var w := MonBeast.make(book, row[0], 8)
			w.hp = w.max_hp() / 3
			var mine := MonBeast.make(book, "cairnox", 40)
			var battle := MonBattle.new([mine] as Array[MonBeast], [w] as Array[MonBeast], s, true)
			while battle.caught == null and battle.phase == MonBattle.Phase.CHOOSE:
				var song: String = book.songs.keys().filter(func(id: String) -> bool: return book.songs[id] == battle.mood)[0]
				battle.turn({"do": "sing", "reed": "reed", "song": song}, {"do": "move", "slot": 0})
				songs += 1
			got += 1 if battle.caught != null else 0
		var mean := float(songs) / maxi(got, 1)
		check(got > 1400 and mean >= row[1] and mean <= row[2], "%s at a third of its health needs %.1f songs" % [row[0], mean])
