class_name StrSelect
extends StrPage
## The choice of fighters, and after it of stage and level. In versus both choose at the same time with their own
## buttons; against the computer player 1 chooses for both. A heavy button takes the second costume.

const PLATES: Array[int] = [130, 187, 244, 301]
const WHO_NEXT: int = 26

var mode: String = "arcade"
var at: Array[int] = [0, 1]
var chosen: Array[bool] = [false, false]
var costume: Array[int] = [0, 0]
var setup: StrList                      # stage and level, when both are chosen
var place: int = 0
var level: int = 3
var _done: int = 0


static func make(for_mode: String) -> StrSelect:
	var s := StrSelect.new()
	s.mode = for_mode
	return s


func open() -> void:
	level = int(game.save.data.level)
	SndBox.music("menu")


func back_on_top() -> void:
	chosen = [false, false]
	setup = null
	_done = 0
	SndBox.music("menu")


## One person chooses one fighter, nobody else.
func alone() -> bool:
	return mode in ["arcade", "trial"]


## Which cursor the buttons of this player move now; -1 for none.
func hand(player: int) -> int:
	if mode == "versus":
		return player if not chosen[player] else -1
	if player == 1:
		return -1
	if not chosen[0]:
		return 0
	return 1 if not alone() and not chosen[1] else -1


func step() -> void:
	if setup != null:
		_step_setup()
		return
	if game.pad.pressed & (StrPad.PAUSE | StrPad.BACK) and not (game.pad.fresh[0] | game.pad.fresh[1]) & FightInput.BUTTONS:
		if chosen[0] and mode != "versus" or chosen[0] or chosen[1]:
			chosen = [false, false]
			SndBox.play("select", null, 0.0)
		else:
			game.pop()
		return
	if _done > 0:
		_done += 1
		if _done > WHO_NEXT:
			_go_on()
		return
	for player in 2:
		var fresh := game.pad.fresh[player]
		var one := hand(player)
		if one < 0:
			continue
		var turn := (1 if fresh & StrPad.RIGHT else 0) - (1 if fresh & StrPad.LEFT else 0)
		if turn != 0:
			at[one] = posmod(at[one] + turn, 4)
			SndBox.play("select", null, 0.0)
		var enter := player == 0 and game.pad.pressed & StrPad.OK and not fresh & FightInput.BUTTONS
		if fresh & (FightInput.LP | FightInput.RP | FightInput.LK | FightInput.RK) or enter:
			costume[one] = 1 if fresh & (FightInput.RP | FightInput.RK) else 0
			chosen[one] = true
			if chosen[0] and chosen[1] and at[0] == at[1] and costume[0] == costume[1]:
				costume[one] = 1 - costume[one]
			SndBox.play("coin", null, 0.0)
			break
	if chosen[0] and (chosen[1] or alone()):
		_done = 1


func _go_on() -> void:
	_done = 0
	if mode == "arcade":
		StrLadder.new(game, StrRoster.IDS[at[0]], costume[0]).start()
		return
	if mode == "trial":
		var id := StrRoster.IDS[at[0]]
		game.push(StrFight.trials(id, costume[0], game.save.next_task(id, StrTrials.of(id).size())))
		return
	place = StrStage.ids().find(StrLadder.home(StrRoster.IDS[at[1]]))
	var titles: Array[String] = []
	for id in StrStage.ids():
		titles.append(StrStage.title(id))
	var rows: Array[Dictionary] = [{"text": "STAGE", "values": titles, "get": func() -> int: return place, "set": func(v: int) -> void: place = v}]
	if mode == "cpu":
		rows.append({"text": "COMPUTER", "values": ["LEVEL 1", "LEVEL 2", "LEVEL 3", "LEVEL 4", "LEVEL 5"], "get": func() -> int: return level - 1, "set": func(v: int) -> void: level = v + 1})
	rows.append({"text": "TO THE FIGHT!", "do": _fight})
	setup = StrList.new(rows)
	setup.at = rows.size() - 1


func _step_setup() -> void:
	if game.pad.pressed & (StrPad.BACK | StrPad.PAUSE):
		back_on_top()
		return
	setup.step(game.pad.pressed)


func _fight() -> void:
	var plan := {"ids": [StrRoster.IDS[at[0]], StrRoster.IDS[at[1]]], "costumes": costume.duplicate(), "stage": StrStage.ids()[place], "cpu": [0, level if mode == "cpu" else 0], "seed": game.next_number(), "practice": mode == "practice"}
	game.push(StrFight.make(plan, mode))


func paint() -> void:
	StrUi.night_sky(self, game.steps, Color("#1c1236"))
	for side in 2:                                 # the coloured floor each of the two stands on
		var color := StrUi.SIDE[side].darkened(0.55)
		for i in 5:
			draw_rect(Rect2(0 if side == 0 else 480 - 118 + i * 5, 206 + i * 9, 118 - i * 5 + (0 if side == 0 else 0), 9), Color(color, 0.8 - i * 0.14))
	SprBig.text(self, "CHOOSE YOUR FIGHTER" if setup == null else "WHERE?", Vector2(240, 6), 2, "gold", 0.5)
	for i in 4:
		_plate(i)
	_side(0)
	if not alone():
		_side(1)
	elif mode == "arcade":
		_ladder_note()
	else:
		_trial_note()
	if setup != null:
		var r := Rect2(130, 178, 220, 52)
		StrUi.panel(self, r)
		setup.draw(self, r.position + Vector2(10, 7), 200)
		StrUi.foot(self, "←→ CHANGE    ENTER / A: OK    BACKSPACE / B: BACK")
	else:
		StrUi.foot(self, _hint())


func _hint() -> String:
	return "LIGHT BUTTON OR ENTER: OK    HEAVY BUTTON: SECOND COSTUME    BACKSPACE: BACK"


func _plate(i: int) -> void:
	var id := StrRoster.IDS[i]
	var r := Rect2(PLATES[i], 38, 50, 92)
	var mine := at[0] == i
	var theirs := at[1] == i and (mode == "versus" or chosen[0] and not alone())
	var lift := -4.0 if mine or theirs else 0.0
	r.position.y += lift
	draw_rect(r.grow(3), StrUi.INK)
	var edge := StrUi.EDGE
	if mine and theirs:
		edge = StrUi.SIDE[game.steps / 6 % 2]
	elif mine or theirs:
		edge = StrUi.SIDE[0 if mine else 1] if game.steps / 8 % 3 != 0 or chosen[0 if mine else 1] else Color.WHITE
	draw_rect(r.grow(2), edge)
	var color: Color = StrMatch.SUPER_LOOK[id]
	for k in 6:
		draw_rect(Rect2(r.position + Vector2(0, k * 16), Vector2(50, mini(16, 92 - k * 16))), color.darkened(0.45 + k * 0.07).lerp(Color("#3a1a5a"), 0.35))
	var mood := "fierce" if mine or theirs else "calm"
	var face := StrArt.portrait(id, mood)
	var eyes := StrArt.eyes(id, mood)
	draw_texture_rect_region(face, Rect2(r.position + Vector2(0, 6), Vector2(50, 86)), Rect2(eyes.x - 25, maxf(0.0, eyes.y - 40), 50, 86))
	draw_rect(Rect2(r.position + Vector2(0, 80), Vector2(50, 12)), Color(StrUi.INK, 0.8))
	StrUi.text(self, StrRoster.data(id).name.get_slice(" ", 0).to_upper(), r.position + Vector2(25, 83), StrUi.PALE, 0.5)
	for side in 2:
		if (mine if side == 0 else theirs):
			var tag := ("P1" if side == 0 else ("P2" if mode == "versus" else "CPU"))
			var p := r.position + Vector2(2 if side == 0 else 48, 98)
			SprFont.draw(self, tag, p, StrUi.SIDE[side], {"align": 0.0 if side == 0 else 1.0, "outline": StrUi.INK})
	if int(game.save.data.cleared.get(id, 0)) > 0:
		StrUi.lamp(self, r.position + Vector2(42, 9), 1.0)


## The chosen one in full: stance or a proud pose, name, style, one line.
func _side(who: int) -> void:
	if who == 1 and mode != "versus" and not chosen[0]:
		return
	var id := StrRoster.IDS[at[who]]
	var x := 62.0 if who == 0 else 418.0
	for row in range(-4, 5):
		var half := roundf(30.0 * sqrt(1.0 - row * row / 20.0))
		draw_rect(Rect2(x - half, 226 + row, half * 2, 1), Color(0.02, 0.0, 0.06, 0.55))
	var clip := "win" if chosen[who] else "guard_idle"
	var art := StrArt.sheet(id)
	if costume[who] == 1 and chosen[who]:
		art = _dressed(id)
	art.draw(self, clip, "loop", fmod(game.steps / 60.0, 1.0), Vector2(x, 226), who == 1)
	var d := StrRoster.data(id)
	var align := 0.0 if who == 0 else 1.0
	var edge := 8.0 if who == 0 else 472.0
	StrUi.text(self, d.name.to_upper(), Vector2(edge, 34), StrUi.SIDE[who], align)
	StrUi.text(self, d.style.to_upper(), Vector2(edge, 47), StrUi.PALE, align, true)
	if who == 0 and setup == null:
		var text := SprFont.wrap(d.line, 220)
		StrUi.text(self, text, Vector2(240, 158), StrUi.PALE, 0.5)
		var best: Variant = game.save.data.best.get(id)
		if mode == "arcade" and best != null:
			StrUi.text(self, "BEST TIME  " + StrSave.clock(int(best)), Vector2(240, 214), StrUi.GOLD, 0.5)
		_stats(d, Vector2(180, 190))


## A sheet in the colours of the second costume, for pages that draw without a material of their own.
static var _dresses: Dictionary = {}

func _dressed(id: String) -> SprSheet:
	if not _dresses.has(id):
		var own := StrArt.sheet(id)
		var s := SprSheet.new()
		s.clips = own.clips
		s.times = own.times
		s.palette = StrArt.colors(id, 1)
		s.texture = ImageTexture.create_from_image(SprPalette.recolour(own.texture.get_image(), own.palette, s.palette))
		_dresses[id] = s
	return _dresses[id]


func _stats(d: FightData, p: Vector2) -> void:
	var rows := {"HEALTH": inverse_lerp(850, 1130, d.hp), "SPEED": inverse_lerp(12, 34, d.walk_f)}
	var y := p.y
	for name: String in rows:
		StrUi.text(self, name, Vector2(p.x, y), StrUi.DIM)
		for k in 7:
			draw_rect(Rect2(p.x + 52 + k * 10, y, 8, 6), StrUi.INK)
			draw_rect(Rect2(p.x + 53 + k * 10, y + 1, 6, 4), StrUi.FIRE if k <= roundi(float(rows[name]) * 6) else Color("#3a2a5c"))
		y += 11


func _trial_note() -> void:
	var id := StrRoster.IDS[at[0]]
	var done := game.save.has_learned(id)
	StrUi.text(self, "COMBO TRIALS", Vector2(472, 34), StrUi.DIM, 1.0)
	var y := 52
	for i in StrTrials.of(id).size():
		StrUi.text(self, StrTrials.of(id)[i].name, Vector2(458, y), StrUi.PALE if done.has(i) else StrUi.DIM, 1.0)
		StrCoach._tick(self, Vector2(463, y - 1), done.has(i))
		y += 15


func _ladder_note() -> void:
	var id := StrRoster.IDS[at[0]]
	StrUi.text(self, "ON THE WAY", Vector2(472, 34), StrUi.DIM, 1.0)
	var y := 50
	for rung: Dictionary in StrLadder.rungs(id):
		var face := StrArt.face(rung.rival, "calm", 2 if rung.get("shadow", false) else 0)
		draw_rect(Rect2(440, y - 2, 34, 34), StrUi.INK)
		draw_rect(Rect2(441, y - 1, 32, 32), Color("#4a2c62"))
		draw_texture_rect_region(face, Rect2(442, y, -30, 30), Rect2(StrArt.eyes(rung.rival, "calm") - Vector2(15, 13), Vector2(30, 30)))
		StrUi.text(self, "SHADOW" if rung.get("shadow", false) else StrRoster.data(rung.rival).name.get_slice(" ", 0).to_upper(), Vector2(434, y + 12), StrUi.PALE, 1.0)
		y += 40
	StrUi.text(self, "LEVEL %d" % int(game.save.data.level), Vector2(472, y + 2), StrUi.GOLD, 1.0)
