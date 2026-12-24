class_name DialogueRunner
extends RefCounted
## Plays a branching story from a JSON file. No screen, no nodes: tests drive it directly.
## Flags are words the story remembers. A condition ["kind", "!send"] means: kind is set, send is not.

const MAX_CHOICES: int = 3

var data: Dictionary = {}
var flags: Dictionary = {}
var node_id: String = ""


func load_file(path: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary and (parsed as Dictionary).has("nodes")):
		return false
	data = parsed
	return true


func meets(conditions: Array) -> bool:
	for c: String in conditions:
		if flags.has(c.trim_prefix("!")) == c.begins_with("!"):
			return false
	return true


func active() -> bool:
	return node_id != ""


func node() -> Dictionary:
	return data.nodes.get(node_id, {})


## Starts at the first line of a list ("entry" or "endings") whose conditions are met.
func start(list: String = "entry") -> void:
	for e: Dictionary in data[list]:
		if meets(e.if):
			_enter(e.node)
			return


func choices() -> Array:
	return node().get("choices", []).filter(func(c: Dictionary) -> bool: return meets(c.get("if", [])))


## Next line. Does nothing while a choice is waiting for an answer.
func advance() -> void:
	if not choices().is_empty():
		return
	for b: Dictionary in node().get("branch", []):
		if meets(b.if):
			_enter(b.next)
			return
	_enter(node().get("next", ""))


func choose(index: int) -> void:
	var list := choices()
	if index < 0 or index >= list.size():
		return
	_set_flags(list[index].get("set", []))
	_enter(list[index].next)


func quest_text() -> String:
	var found := ""
	for q: Dictionary in data.quest:
		if meets(q.if):
			found = q.text
	return found


func _enter(id: String) -> void:
	node_id = id
	_set_flags(node().get("set", []))


func _set_flags(list: Array) -> void:
	for f: String in list:
		flags[f] = true


# ---- Checks for writers: run them in a test, not in the game ----

static func _exits(n: Dictionary) -> Array:
	var out: Array = [] if n.has("choices") else [n.get("next", "")]
	for item: Dictionary in n.get("choices", []) + n.get("branch", []):
		out.append(item.next)
	return out


## Every mistake in the story file, in plain words. An empty list means it is fine.
func problems(texts: Dictionary, max_chars: int) -> Array[String]:
	var out: Array[String] = []
	var reached: Dictionary = {}
	var todo: Array = []
	var used: Array = []
	for e: Dictionary in data.entry + data.endings:
		todo.append(e.node)
	while not todo.is_empty():
		var id: String = todo.pop_back()
		if id == "" or reached.has(id):
			continue
		reached[id] = true
		if not data.nodes.has(id):
			out.append("line '%s' does not exist" % id)
			continue
		var n: Dictionary = data.nodes[id]
		used.append(n.text)
		todo.append_array(_exits(n))
		for c: Dictionary in n.get("choices", []):
			used.append(c.text)
		if n.get("choices", []).size() > MAX_CHOICES:
			out.append("line '%s' has more than %d choices" % [id, MAX_CHOICES])
	for id: String in data.nodes:
		if not reached.has(id):
			out.append("line '%s' can never be reached" % id)
	for q: Dictionary in data.quest:
		used.append(q.text)
	for lang: String in texts:
		for key: String in used:
			var t: String = texts[lang].get(key, "")
			if t == "":
				out.append("%s: no text for '%s'" % [lang, key])
			elif t.length() > max_chars:
				out.append("%s: '%s' is %d characters, the limit is %d" % [lang, key, t.length(), max_chars])
	return out
