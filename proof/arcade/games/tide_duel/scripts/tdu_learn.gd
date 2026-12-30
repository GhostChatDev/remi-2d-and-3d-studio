class_name TduLearn
extends CanvasLayer
## The first duel, step by step, against somebody who only does what the lesson needs. Nobody can lose here.
##   learn = TduLearn.on(stage)      over: all is learned

signal over

## what to do, why, how often, and which event counts: [who did it, its name] or "board" (he stands on one)
const LESSONS: Array[Dictionary] = [
	{"does": "CUT", "says": "Go near and press CUT three times in a row.", "count": 2, "event": [0, "row"]},
	{"does": "JUMP", "says": "JUMP, and JUMP again in the air. Land on the planks.", "count": 1, "event": [0, "board"]},
	{"does": "GUARD", "says": "Watch the blade. Tap GUARD just before it hits: DEFLECT.", "count": 3, "event": [1, "repel"]},
	{"does": "DODGE", "says": "A red sign: no guard helps. Press DODGE.", "count": 2, "event": [0, "sway"]},
	{"does": "SKILL", "says": "SKILL alone, with ahead, or with down: three skills.", "count": 3, "event": [0, "skill"]},
	{"does": "SKILL", "says": "The lower bar is full: SKILL is now the great one.", "count": 1, "event": [0, "super"]},
	{"does": "CUT", "says": "The yellow bar is nearly full. Strike until it breaks, then CUT: the finishing move.", "count": 1, "event": [0, "finish"]}]

var stage: TduStage
var at: int = 0
var done: int = 0
var _on := Control.new()
var _rest: int = 0                     # steps until the next lesson begins
var _clock: int = 0
var _plan: Array[int] = []


static func on(s: TduStage) -> TduLearn:
	var out := TduLearn.new()
	out.stage = s
	out.layer = 25
	return out


func _ready() -> void:
	_on.set_anchors_preset(Control.PRESET_FULL_RECT)
	_on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_on)
	_on.draw.connect(_paint)
	stage.control[1] = _foe
	stage.happened.connect(_saw)
	process_physics_priority = stage.process_physics_priority + 1


func _physics_process(_delta: float) -> void:
	_on.queue_redraw()
	if at >= LESSONS.size() or stage.sim.phase_id != FightSim.FIGHT or not stage.runs:
		return
	var sim := stage.sim
	sim.timer = sim.rules.round_steps
	_clock += 1
	for b in sim.fighters:
		if sim.finish_by < 0:
			b.hp = b.data.hp
	if _rest > 0:
		_rest -= 1
		if _rest == 0 and sim.finish_by < 0:
			at += 1
			done = 0
			_clock = 0
			if at >= LESSONS.size():
				over.emit()
				return
		elif _rest == 0:
			_rest = 1
		return
	var me := sim.fighters[0]
	match at:
		1:
			if sim.floor_[0] > 0 and not sim.flies(me):
				_saw({"id": "board", "who": 0})
		4: me.meter = clampi(me.meter, 320, sim.rules.meter_max - 200)
		5: me.meter = sim.rules.meter_max
		6:
			if sim.broken[1] == 0 and sim.finish_by < 0:
				sim.posture[1] = maxi(sim.posture[1], int(TduBook.POSTURE.most) * 88 / 100)
	if at != 6:
		sim.posture[0] = 0
		sim.posture[1] = 0


func _saw(e: Dictionary) -> void:
	if at >= LESSONS.size() or _rest > 0:
		return
	var id: String = e.id
	if id in ["hit", "counter", "block"] and e.get("move", "") == "cut_3":
		id = "row"
	elif id in ["hit", "counter", "whiff", "block", "shot"] and TduBook.PEOPLE[stage.fighters[0].id].skills.has(e.get("move", "")) and e.who == 0 and stage.sim.fighters[0].data.get_move(e.move).meter_cost < 1000:
		id = "skill"
	if [e.who, id] != LESSONS[at].event:
		return
	done += 1
	if done >= LESSONS[at].count:
		_rest = 70
		SndBox.play("level_up", null, 0.0)


## What the other one presses: only what the lesson needs, slowly, with a pause between two blows.
func _foe() -> int:
	if not _plan.is_empty():
		return _plan.pop_front()
	var sim := stage.sim
	var me := sim.fighters[1]
	if _rest > 0 or at not in [2, 3] or me.state > FightBody.State.RUN:
		return 0
	var ahead := FightInput.LEFT if sim.fighters[0].x < me.x else FightInput.RIGHT
	if sim.gap > 1450:
		return ahead
	if _clock % 95 != 0:
		return 0
	if at == 2:
		_plan = [FightInput.LP, 0]
	else:
		_plan = [ahead, ahead | FightInput.RP, 0]
	return 0


func _paint() -> void:
	var k := minf(_on.size.x / 1920.0, _on.size.y / 1080.0)
	if k <= 0.0 or at >= LESSONS.size() or stage.sim.phase_id != FightSim.FIGHT or stage.sim.finish_by >= 0:
		return
	_on.draw_set_transform((_on.size - Vector2(1920, 1080) * k) * Vector2(0.5, 0.0), 0.0, Vector2.ONE * k)
	var one := LESSONS[at]
	var well := _rest > 0
	_on.draw_colored_polygon(PackedVector2Array([Vector2(330, 172), Vector2(1610, 172), Vector2(1590, 312), Vector2(310, 312)]), Color(TduHud.INK, 0.88))
	TduHud.text_on(_on, Vector2(960, 226), "GOOD!" if well else one.says, 44, Color("ffd36a") if well else TduHud.PAPER, 0, 8)
	var words := "%s  =  %s" % [one.does, TduPads.name_of(one.does)] if not TchPad.fingers else str(one.does)
	TduHud.text_on(_on, Vector2(900, 290), words, 38, Color("ffd9a0"), 1, 8)
	for i in int(one.count):
		var c := Vector2(960 + i * 48.0, 277)
		_on.draw_circle(c, 17, TduHud.INK)
		_on.draw_circle(c, 13, Color("ffd36a") if i < done else Color("4a4458"))
	TduHud.text_on(_on, Vector2(1560, 290), "%d of %d" % [at + 1, LESSONS.size()], 32, Color("b9b0c4"), 1, 6)
