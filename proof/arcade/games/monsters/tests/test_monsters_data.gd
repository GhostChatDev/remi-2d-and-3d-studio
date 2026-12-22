extends TestKit
## All data of Murmur Vale fits together: maps, doors, people, scripts, trainers and every text.

var book: MurBook


func run() -> void:
	book = MurBook.new()
	check(book.rules.problems().is_empty(), "rules and creatures %s" % [book.rules.problems()])
	check(MonMap.problems(book.maps).is_empty(), "maps and doors %s" % [MonMap.problems(book.maps)])
	_scripts()
	_people()
	_reach()
	_texts()


func _scripts() -> void:
	var people := {"player": true}
	for id: String in book.maps:
		for p: Dictionary in book.maps[id].d.get("people", []):
			people[p.id] = true
	var texts: Dictionary = book.texts.story.duplicate()
	texts.merge(book.texts.ui)
	var known := {"text": texts, "item": book.rules.items, "creature": book.rules.creatures, "trainer": book.trainers, "map": book.maps, "person": people}
	var found := MonStory.problems(book.scripts, known)
	check(found.is_empty() and book.scripts.size() > 30, "%d scripts %s" % [book.scripts.size(), found])
	var used := {"intro": true, "wren_first": true, "bell_wakes": true}
	var missing: Array[String] = []
	for id: String in book.maps:
		for group: String in ["people", "signs", "triggers"]:
			for p: Dictionary in book.maps[id].d.get(group, []):
				if p.has("script"):
					used[p.script] = true
					if not book.scripts.has(p.script):
						missing.append(p.script)
				elif not book.trainers.has(p.get("trainer", "")):
					missing.append(str(p))
	check(missing.is_empty(), "maps name only scripts and trainers that exist %s" % [missing])
	var idle := book.scripts.keys().filter(func(s: String) -> bool: return not used.has(s))
	check(idle.is_empty(), "no script lies around unused %s" % [idle])


	# whatever a script or a map waits for is set by somebody
	var made := {}
	var waited := {"done": true}
	for id: String in book.scripts:
		_flags(book.scripts[id], made, waited)
	for id: String in book.maps:
		for group: String in ["people", "triggers"]:
			for p: Dictionary in book.maps[id].d.get(group, []):
				if p.has("unless"):
					waited[p.unless] = true
	var never := waited.keys().filter(func(f: String) -> bool: return not made.has(f))
	check(never.is_empty() and waited.size() >= 6, "every one of %d flags is set by a script %s" % [waited.size(), never])


func _flags(part: Array, made: Dictionary, waited: Dictionary) -> void:
	if part.size() > 1 and part[0] is String and part[1] is String:
		if part[0] == "set":
			made[part[1]] = true
		elif part[0] == "if":
			waited[part[1]] = true
	for inner: Variant in part:
		if inner is Array:
			_flags(inner, made, waited)


func _people() -> void:
	var wrong: Array[String] = []
	for id: String in book.maps:
		var m: MonMap = book.maps[id]
		for p: Dictionary in m.d.get("people", []):
			if not MurPeople.LOOKS.has(p.look) or not MonMap.DIRS.has(p.face) or m.solid(MonMap.place(p.at)) or not m.warp_at(MonMap.place(p.at)).is_empty():
				wrong.append("%s/%s" % [id, p.id])
		for f: Dictionary in m.d.get("finds", []):
			if not book.rules.items.has(f.item) or m.solid(MonMap.place(f.at)):
				wrong.append("%s/find %s" % [id, f.at])
		for row: Array in m.d.get("wild", {}).get("list", []):
			if not book.rules.creatures.has(row[0]) or int(row[1]) > int(row[2]):
				wrong.append("%s/wild %s" % [id, row[0]])
	for first: String in book.rival:
		for id: String in book.trainers:
			if book.team_of(id, first).is_empty():
				wrong.append("team of " + id)
	check(wrong.is_empty(), "people, finds and teams are in order %s" % [wrong])
	var met := {}
	for id: String in book.maps:
		for row: Array in book.maps[id].d.get("wild", {}).get("list", []):
			for form in book.rules.line_of(row[0]):
				met[form] = true
	met["vesperal"] = true   # the end of the story
	check(met.size() == book.rules.creatures.size(), "every one of the %d creatures can be had in one game" % book.rules.creatures.size())


## Can one walk to everybody and everything, from every door, with nobody stepping aside?
func _reach() -> void:
	var maps_seen := {MurGame.START_PLACE[0]: true}
	var todo: Array = [[MurGame.START_PLACE[0], MurGame.START_PLACE[1]]]
	var entered := {}
	var far: Array[String] = []
	while not todo.is_empty():
		var now: Array = todo.pop_front()
		if entered.has(now):
			continue
		entered[now] = true
		var m: MonMap = book.maps[now[0]]
		var blocked := {}
		for p: Dictionary in m.d.get("people", []):
			if not p.has("unless"):      # who leaves in the course of the story does not count
				blocked[MonMap.place(p.at)] = true
		for f: Dictionary in m.d.get("finds", []):
			blocked[MonMap.place(f.at)] = true
		var reach := m.flood(now[1], blocked)
		var wanted: Array = []
		for group: String in ["people", "signs", "finds"]:
			for p: Dictionary in m.d.get(group, []):
				wanted.append(MonMap.place(p.at))
		for place: Vector2i in wanted:
			var near := MonMap.DIRS.values().any(func(d: Vector2i) -> bool:
				return reach.has(place + d) or (m.what(place + d).get("counter", false) and reach.has(place + d * 2)))
			if not near:
				far.append("%s %s from %s" % [m.id, place, now[1]])
		for w: Dictionary in m.d.warps:
			if not reach.has(MonMap.place(w.at)):
				far.append("%s door %s from %s" % [m.id, w.at, now[1]])
			maps_seen[w.to] = true
			todo.append([w.to, MonMap.place(w.go)])
	check(far.is_empty(), "everything can be reached from every door %s" % [far])
	check(maps_seen.size() == book.maps.size() and book.maps.size() == 12, "all %d maps are joined" % maps_seen.size())


func _texts() -> void:
	var wrong: Array[String] = []
	for pair: Array in [["creature", book.rules.creatures], ["move", book.rules.moves], ["item", book.rules.items], ["song", book.rules.songs], ["type", book.rules.types], ["place", book.maps], ["trainer", book.trainers]]:
		for id: String in pair[1]:
			if not book.texts[pair[0]].has(id):
				wrong.append("no %s text for %s" % [pair[0], id])
		for id: String in book.texts[pair[0]]:
			if not pair[1].has(id):
				wrong.append("text for unknown %s %s" % [pair[0], id])
	var letters := {}
	for group: String in book.texts:
		for id: String in book.texts[group]:
			var t: Variant = book.texts[group][id]
			for letter in (t if t is String else "".join(PackedStringArray(t))) as String:
				if not MurFont.has(letter) and not letter in ["\n", "{", "}"]:
					letters[letter] = id
	check(letters.is_empty(), "the font knows every letter %s" % [letters])
	# every name fits where it is written
	for id: String in book.rules.creatures:
		if MurFont.width(book.name_of("creature", id)) > 66:
			wrong.append("%s is too wide for its plate" % id)
		if MurFont.wrap(book.name_of("creature", id, 1), 78).size() > 7 or MurFont.wrap(book.name_of("creature", id, 1), 220).size() > 2:
			wrong.append("the line about %s is too long" % id)
	for id: String in book.rules.moves:
		if MurFont.width(book.name_of("move", id)) > 66:
			wrong.append("move %s is too wide" % id)
	check(wrong.is_empty(), "names and lines are there and fit %s" % [wrong])
	# every word the program asks for exists
	var asked := RegEx.create_from_string("ui\\(\"([a-z_0-9]+)\"")
	var gone: Array[String] = []
	var count := 0
	for file in DirAccess.get_files_at("res://games/monsters/scripts"):
		if file.ends_with(".gd"):
			for hit in asked.search_all(FileAccess.get_file_as_string("res://games/monsters/scripts/" + file)):
				count += 1
				var id := hit.get_string(1)
				if not book.texts.ui.has(id) and not id.ends_with("_"):
					gone.append(id)
	check(gone.is_empty() and count > 60, "%d words of the program are in the language file %s" % [count, gone])
