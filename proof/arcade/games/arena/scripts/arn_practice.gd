class_name ArnPractice
extends Control
## The practice room: what the dummy does, what every move is worth, which keys came when, and boxes over the bodies.

const DUMMY: Array[String] = ["stands", "crouches", "guards all", "guards low", "guards after a hit", "jumps", "fights back", "plays the record"]
const MOST_RECORD: int = 600
const HISTORY: int = 15

var fight: ArnFight
var dummy: int = 0
var boxes: bool = false
var panel: bool = true
var counter: bool = false             ## the dummy is always open to a counter
var recording: bool = false
var record: PackedInt32Array = []
var history: Array[Array] = []        ## [bits, how many steps], newest first
var info: Dictionary = {}             ## the move shown at the moment
var advantage: Variant = null         ## measured: who can act first after the last contact, in steps

var _start: PackedInt64Array
var _cpu := FightCpu.new(3, 5)
var _play: int = 0
var _mark: PackedInt32Array = [-1, -1] ## step at which each was free again after a contact
var _measuring: bool = false
var _best: Array[int] = [0, 0]        ## hits, damage of the best combo so far
var _was_taken: int = 0
var _open_since: int = 0


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR


func begin(f: ArnFight) -> void:
	fight = f
	_start = f.sim.save()
	f.said.connect(_hear)
	_fill()


func reset() -> void:
	fight.jump_to(_start)
	_fill()
	_play = 0
	_measuring = false


func _fill() -> void:
	for b in fight.sim.fighters:
		b.meter = fight.sim.rules.meter_max
		if b.glow == 0:
			b.glow_used = 0


## What both do in this step, from what the player pressed.
func think(mine: int) -> PackedInt32Array:
	var sim: FightSim = fight.sim
	var me: FightBody = sim.fighters[0]
	var it: FightBody = sim.fighters[1]
	if history.is_empty() or history[0][0] != mine:
		history.push_front([mine, 1])
		if history.size() > HISTORY:
			history.pop_back()
	else:
		history[0][1] = mini(history[0][1] + 1, 999)
	for b in sim.fighters:                             # nobody runs out of anything here
		b.hp = maxi(b.hp, 130)
		if b.taken == 0 and b.is_free():
			b.hp = mini(b.data.hp, b.hp + 4)
	if me.is_free() and it.is_free():
		_open_since += 1
		if _open_since > 45:
			_fill()
	else:
		_open_since = 0
	sim.rules.neutral_guard = recording or dummy >= 6   # a dummy that only stands does not guard
	if recording:
		record.append(mine)
		if record.size() >= MOST_RECORD:
			recording = false
		return [0, mine]
	return [mine, _dummy_bits(sim, me, it)]


func _dummy_bits(sim: FightSim, me: FightBody, it: FightBody) -> int:
	var right: bool = it.looks_right
	match dummy:
		1:
			return FightInput.DOWN
		2:
			var m: FightMove = me.move()
			return FightInput.bits_for(1 if m != null and m.level == FightMove.Level.LOW else 4, 0, right) if sim.gap < 2200 and me.state == FightBody.State.ATTACK else 0
		3:
			return FightInput.bits_for(1, 0, right) if sim.gap < 2200 else FightInput.DOWN
		4:
			if it.is_stunned() or it.taken > 0:
				_play = 50
			_play = maxi(0, _play - 1)
			return FightInput.bits_for(4, 0, right) if _play > 0 else 0
		5:
			return FightInput.UP if sim.step_no % 90 < 12 else 0
		6:
			return _cpu.think(sim, 1)
		7:
			if record.is_empty():
				return 0
			_play = (_play + 1) % (record.size() + 40)
			return record[_play] if _play < record.size() else 0
	return 0


func start_record() -> void:
	recording = not recording
	if recording:
		record.clear()
		reset()
	else:
		_play = 0
		dummy = 7


## After the rules have made their step.
func watch() -> void:
	var sim: FightSim = fight.sim
	var me: FightBody = sim.fighters[0]
	var it: FightBody = sim.fighters[1]
	var m: FightMove = me.move()
	if m != null and me.state in [FightBody.State.ATTACK, FightBody.State.HOLD]:
		if info.get("index", -1) != m.index or me.t <= 1:
			info = {"index": m.index, "name": m.name, "cmd": m.cmd, "startup": m.startup, "active": m.active, "recovery": m.recovery, "damage": m.damage, "level": FightMove.LEVELS[m.level],
				"hit": _word_of(m), "guard": "%+d" % m.adv_block if m.level != FightMove.Level.THROW else "-"}
	if _measuring:
		for i in 2:
			if _mark[i] < 0 and sim.fighters[i].is_free():
				_mark[i] = sim.step_no
		if _mark[0] >= 0 and _mark[1] >= 0:
			advantage = _mark[1] - _mark[0]
			_measuring = false
	if it.taken > _best[0] or it.taken_damage > _best[1]:
		_best = [maxi(_best[0], it.taken), maxi(_best[1], it.taken_damage)]
	fight.show_boxes = boxes
	queue_redraw()


static func _word_of(m: FightMove) -> String:
	return "%+d" % m.adv_hit if m.keeps_standing() else FightMove.EFFECTS[m.effect]


func _hear(e: Dictionary) -> void:
	if e.id in ["hit", "counter", "block"]:
		_measuring = true
		_mark = [-1, -1]
		advantage = null


func _draw() -> void:
	if fight == null or not is_instance_valid(fight):
		return
	var y: float = 150.0
	for row in history:                                # what the hands did
		var b: int = row[0]
		var dir: int = 5 + (1 if b & 8 else 0) - (1 if b & 4 else 0) + (3 if b & 1 else 0) - (3 if b & 2 else 0)
		var a: float = 1.0 - (y - 150.0) / 420.0
		ArnStyle.text(self, Vector2(48, y + 7), str(row[1]), 17, Color(ArnStyle.SOFT, a), 1, false, 4)
		draw_circle(Vector2(68, y), 11, Color(ArnStyle.INK, 0.55 * a))
		ArnStyle.arrow(self, Vector2(68, y), 9.0, dir, Color(ArnStyle.PAPER, a))
		var x: float = 92.0
		for id: String in FightInput.NAMES:
			if b & int(FightInput.NAMES[id]):
				ArnStyle.button(self, Vector2(x, y), 10.0, id, a)
				x += 22.0
		y += 25.0
	if not panel:
		return
	var r := Rect2(size.x - 330, 262, 290, 232)
	ArnStyle.plate(self, r, 0, Color(ArnStyle.INK, 0.82), Color(ArnStyle.INK, 0.66))
	draw_rect(Rect2(r.position, Vector2(4, r.size.y)), ArnStyle.LAMP)
	var at := r.position + Vector2(20, 32)
	if info.is_empty():
		ArnStyle.text(self, at, "Do any move", 22, ArnStyle.SOFT)
	else:
		ArnStyle.text(self, at, info.name, 24, ArnStyle.LAMP, -1, true)
		if info.cmd != "":
			ArnStyle.command(self, at + Vector2(0, 24), info.cmd, 20)
		_pair(at + Vector2(0, 66), "first hit on step", str(info.startup))
		_pair(at + Vector2(0, 88), "hits for", "%d, then %d" % [info.active, info.recovery])
		_pair(at + Vector2(0, 110), "height, damage", "%s, %d" % [info.level, info.damage])
		_pair(at + Vector2(0, 132), "after a hit", str(info.hit))
		_pair(at + Vector2(0, 154), "after a guard", str(info.guard))
	var tone: Color = ArnStyle.SOFT if advantage == null else (ArnStyle.GOOD if advantage > 0 else (ArnStyle.HOT.lightened(0.25) if advantage < 0 else ArnStyle.PAPER))
	_pair(at + Vector2(0, 184), "measured", "-" if advantage == null else "%+d steps" % advantage, tone)
	var words: String = "RECORDING  %d" % record.size() if recording else "The other one " + DUMMY[dummy]
	ArnStyle.text(self, Vector2(size.x * 0.5, 118), words, 20, ArnStyle.HOT if recording else ArnStyle.PAPER, 0, true, 7)
	ArnStyle.text(self, Vector2(size.x * 0.5, 142), "best: %d hits, %d damage" % _best, 17, ArnStyle.SOFT, 0, false, 5)
	ArnStyle.text(self, Vector2(size.x * 0.5, size.y - 14), "The pause button, top right: what the other one does, place back, boxes" if ArnPad.thumbs() else "R place back   T record   Y play it   B boxes   Esc what the other one does", 16, ArnStyle.SOFT, 0, false, 5)


func _pair(at: Vector2, words: String, value: String, tone := ArnStyle.PAPER) -> void:
	ArnStyle.text(self, at, words, 17, ArnStyle.SOFT)
	ArnStyle.text(self, at + Vector2(252, 0), value, 18, tone, 1, true)
