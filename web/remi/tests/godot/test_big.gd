extends TestKit
## What hurts in Run and shoot can be told from a coin and from his own shots, and ducking looks as if it helps, for every hero and at every time of day.
## The big one never hides: wherever it stands or lands, it can be seen and goes on fighting. In all beginnings, and on a roof that somebody
## drew himself, with blocks and planks right where one fights. Run by tests/godot.js.

const Choices := preload("res://remi/choices.gd")
const PATIENCE: int = 60 * 3               # steps between two of its attacks, at most
const LONG: int = 60 * 10

var game: RemiBridge
var limits := Choices.new()


func run() -> void:
	game = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames(30)
	_colours()
	_heads()
	var kind: Dictionary = limits.all.games["run-shoot"]
	var rooms := {}
	for id: String in kind.starts:
		rooms[id] = kind.starts[id].game
	rooms["drawn"] = kind.starts.roofs.game.merged({"room": _cluttered(kind.starts.roofs.game.room)}, true)
	check(rooms.drawn.room != rooms.roofs.room and limits.clean(rooms.drawn.merged({"kind": "run-shoot"})).room == rooms.drawn.room, "a roof with blocks round the big one can be drawn")
	for id: String in rooms:
		for where: String in ["left", "right", "middle"]:
			for part: int in 3:
				await _fight(id, rooms[id], where, part)
	game.queue_free()


## Another colour than gold and than the light of any hero, and a rim and a heart that stand out from every sky and wall.
func _colours() -> void:
	var danger: Color = GameKitchen.DANGER.body
	var near_ := PackedStringArray()
	var others := {"coin": Color("#ffd15c"), "edge of a coin": Color("#f2a53c"), "goal": GameData.COLOURS.goal}
	for look: String in limits.all.heroes:
		for i in range(1, 4):
			others["%s's light %d" % [look, i]] = Color("#" + limits.all.heroes[look].blade[i])
	for name_: String in others:
		var hue := absf(danger.ok_hsl_h - others[name_].ok_hsl_h)
		if minf(hue, 1.0 - hue) < 0.06:
			near_.append("%s %.2f" % [name_, minf(hue, 1.0 - hue)])
	check(near_.is_empty(), "sparks have a colour of their own %s" % [near_])
	var lost := PackedStringArray()
	for mood: String in limits.all.moods:
		for time: String in limits.all.times:
			for tone: String in limits.world_ramps({"mood": mood, "time": time}).air:
				var c := Color(tone)
				var most := 0.0
				for part: String in ["rim", "body", "heart"]:
					var own: Color = GameKitchen.DANGER[part]
					most = maxf(most, absf(own.ok_hsl_l - c.ok_hsl_l))
				if most < 0.4:
					lost.append("%s %s %s" % [mood, time, tone])
	check(lost.is_empty(), "and stand out from every place at every time of day %s" % [lost])


## His head when he ducks, as it is drawn, is below the sparks; standing it is not.
func _heads() -> void:
	var foe: Dictionary = GameData.FOE if GameData.FOE.pattern.has("high") else (load("res://remi/kinds/run-shoot/data.gd") as GDScript).get_script_constant_map().FOE
	var low: float = float(foe.pattern.high) - GameKitchen.spark(foe.pattern.shot)
	for look: String in limits.all.heroes:
		var sheet := SprSheet.open("res://remi/heroes/%s.run-shoot" % look)      # the pictures for run and shoot: those with the crouch
		var top := func(clip: String) -> float:
			var most := 0.0
			for phase: String in sheet.clips[clip]:
				for i in sheet.count(clip, phase):
					most = maxf(most, sheet.pivot(clip, phase, (i + 0.5) / sheet.count(clip, phase)).y - 1.0)
			return most / sheet.grain      # in px of the game: a painted picture has more dots than one a px
		check(maxf(top.call("crouch"), top.call("crouch_aim")) <= low and top.call("idle") > low + 4.0, "%s ducks under the sparks, and one sees it: %.0f and %.0f px, they fly from %.0f on, he stands %.0f" % [look, top.call("crouch"), top.call("crouch_aim"), low, top.call("idle")])


## Blocks and planks all round the big one.
func _cluttered(lines: Array) -> Array:
	var out := lines.duplicate()
	var y := range(out.size()).filter(func(i: int) -> bool: return "B" in out[i])[0] as int
	var x: int = out[y].find("B")
	for block: Array in [["###", x - 11, y], ["##", x - 10, y - 1], ["##", x + 4, y], ["----", x - 6, y - 4], ["#", x - 7, y]]:
		out[block[2]] = out[block[2]].substr(0, block[1]) + block[0] + out[block[2]].substr(block[1] + (block[0] as String).length())
	return out


## Ten seconds beside it, in this part of the fight, from this edge of its ground on. He is only moved by what hits him, and by his own fear in the end.
func _fight(id: String, choices: Dictionary, where: String, part: int) -> void:
	game.hear(JSON.stringify({"do": "choose", "choices": limits.clean(choices.merged({"kind": "run-shoot"}))}))
	game.hear(JSON.stringify({"do": "again"}))
	await frames(5)
	var room := game.room as GameRoof
	var hero := room.hero
	var boss := room.boss
	hero.god = true
	var far: float = [100.0, 240.0, 160.0][part]
	hero.place(boss.position - Vector2(110, 0))
	await frames(60)
	var a := room.arena
	if part > 0:
		boss.take({"damage": boss.hp - int(boss.data.hp * float(GameKitchen.BOSS.phases[part].from)), "dir": 1})
	var x: float = {"left": a.position.x, "right": a.end.x, "middle": a.get_center().x}[where]
	x = clampf(x, boss.yard.x, boss.yard.y)
	boss.position.x = x
	hero.place(Vector2(clampf(x + (-1.0 if where == "right" else 1.0) * far, a.position.x + 40.0, a.end.x - 40.0), boss.position.y - 150.0))
	await frames(80)
	var quiet := 0
	var longest := 0
	var hidden := 0
	var floating := 0
	var air := Vector2.ZERO
	for i in LONG:
		await physics_frame
		quiet = 0 if boss.st in ["attack", "recover"] else quiet + 1
		longest = maxi(longest, quiet)
		hidden += int(boss.on_floor and not boss.on_picture())
		if boss.on_floor and not range(-1, 2).any(func(i: int) -> bool: return room.map.kind(int(boss.position.x + i * 18) / room.map.tile, roundi(boss.position.y / room.map.tile)) in [ActMap.SOLID, ActMap.ONE_WAY]):
			floating += 1
			air = boss.position
	check(longest < PATIENCE and hidden < 60 and floating == 0, "%s, %s, part %d: it fights on, one sees it, on firm ground: %d steps without an attack at most, %d hidden, %d in the air%s" % [id, where, part + 1, longest, hidden, floating, "" if floating == 0 else " at %s" % air])
