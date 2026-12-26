class_name MapPageTree
extends TalScreen
## Rose's skills: a bush with three branches of ten flowers. A bud is not learned yet, an open flower is; the sheet below says what each does.
## The first press (or the focus of a controller) shows one, the next learns it; a learned skill with a button goes to the next button.

const COLOURS: Dictionary = {"agi": Color("#1f9f80"), "str": Color("#b4552a"), "int": Color("#2f6fd8")}
const NAMES: Dictionary = {"agi": "map_ui.tree_agi", "str": "map_ui.tree_str", "int": "map_ui.tree_int"}
const GIFTS: Dictionary = {"agi": "map_ui.tree_gift_agi", "str": "map_ui.tree_gift_str", "int": "map_ui.tree_gift_int"}
const LEAD := Color("#2b2a30")
const WAITS: float = 0.25                  # seconds after a flower was reached by finger: that press only shows it

static var _last: String = ""

var _shown: String = ""
var _at: float = 0.0
var _name: Label
var _says: Label
var _state: Label
var _points: Label
var _gift: Label
var _heads: Dictionary = {}
var _flowers: Dictionary = {}


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	middle.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(middle)
	var sheet := PanelContainer.new()
	middle.add_child(sheet)
	var all := VBoxContainer.new()
	all.custom_minimum_size.x = minf(look.size * 44.0, look.view.x * 0.95)
	all.add_theme_constant_override("separation", look.px(0.22))
	sheet.add_child(all)
	var top := HBoxContainer.new()
	all.add_child(top)
	var title := look.label(t("map_ui.tree" if SkillBook.who == "remi" else "map_ui.tree_her"), 1.35, look.gold)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(title)
	_points = look.label("", 1.1)
	top.add_child(_points)
	var three := HBoxContainer.new()
	three.add_theme_constant_override("separation", look.px(0.7))
	all.add_child(three)
	var high := clampf((look.view.y * 0.92 - look.size * 11.2) / 5.0, look.size * 1.5, look.size * 3.1)
	for branch in SkillBook.BRANCHES:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 0)
		three.add_child(column)
		var head := look.short(t(NAMES[branch]), 1.05, COLOURS[branch])
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(head)
		_heads[branch] = head
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 0)
		grid.add_theme_constant_override("v_separation", 0)
		column.add_child(grid)
		for id: String in SkillBook.of_branch(branch):
			grid.add_child(_flower(id, high))
	_name = look.label("", 1.15, look.gold)
	_says = look.label("", 1.0)
	_state = look.label("", 0.95, look.soft)
	_gift = look.label("", 0.9, look.soft)
	for l: Label in [_name, _says, _state, _gift]:
		l.custom_minimum_size.y = look.px(1.35)
		all.add_child(l)
	var last := HBoxContainer.new()
	all.add_child(last)
	for b: Button in [look.button(t("map_ui.back"), host.close, "back"), look.button(t("map_ui.tree_forgets", {"n": int(SkillBook.book().forgets)}), _forgets, "forgets")]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		last.add_child(b)
	_shows(_last if not SkillBook.row(_last).is_empty() else str(SkillBook.book().gift))
	_at = 0.0


func _flower(id: String, high: float) -> Button:
	var b := look.button("", _press.bind(id), id)
	b.custom_minimum_size = Vector2(0, high)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.clip_contents = true
	for word: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(word, StyleBoxEmpty.new())
	b.focus_entered.connect(_shows.bind(id))
	b.draw.connect(_paint.bind(b, id))
	_flowers[id] = b
	return b


func _paint(b: Button, id: String) -> void:
	var row := SkillBook.row(id)
	var c: Color = COLOURS[row.branch]
	var has := SkillBook.has(g, id)
	var open: bool = SkillBook.is_open(g, id) and row.get("ready", true)
	var r := minf(b.size.y * 0.36, look.size * 0.85)
	var at := Vector2(r * 1.5, b.size.y * 0.5)
	if id == _shown:
		b.draw_rect(Rect2(Vector2(2, 2), b.size - Vector2(4, 4)), Color(look.gold, 0.18))
		b.draw_rect(Rect2(Vector2(2, 2), b.size - Vector2(4, 4)), look.gold, false, 2.0)
	b.draw_line(Vector2(at.x, 0), Vector2(at.x, b.size.y), Color("#5c7a3c", 0.55), r * 0.13, true)
	var petals := 8 if row.kind == "ultimate" else 6 if row.kind == "skill" else 5
	if has:
		for k in petals:
			b.draw_circle(at + Vector2.from_angle(TAU * k / petals - PI * 0.5) * r * 0.58, r * 0.44, c.lightened(0.12 * (k % 2)), true, -1.0, true)
		b.draw_circle(at, r * 0.36, Color("#ffd76a"), true, -1.0, true)
	else:
		b.draw_circle(at, r * 0.62, Color(c, 0.85) if open else Color(LEAD, 0.28), true, -1.0, true)
		b.draw_circle(at, r * 0.44, Color("#f3e6c4"), true, -1.0, true)
		if open and SkillBook.points(g) > 0:
			b.draw_circle(at, r * 0.26, c, true, -1.0, true)
	var font := look.theme.default_font
	var said := t("skill." + id)
	var size_ := int(look.size * 0.86)
	var room := b.size.x - at.x - r * 1.25
	while size_ > 8 and font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > room:
		size_ -= 1
	b.draw_string(font, Vector2(at.x + r * 1.2, b.size.y * 0.5 + size_ * 0.34), said, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, LEAD if has or open else Color(LEAD, 0.5))


func _shows(id: String) -> void:
	if id != _shown:
		_at = Time.get_ticks_msec() / 1000.0
	_shown = id
	_last = id
	var row := SkillBook.row(id)
	_name.text = "%s   (%s)" % [t("skill." + id), t("map_ui.tree_free") if row.kind == "self" else t("map_ui.tree_cost", {"n": int(row.cost)})]
	_says.text = t("skill." + id + ".says")
	_state.text = _stands(id, row)
	_gift.text = t(GIFTS[row.branch] + ("" if SkillBook.who == "remi" else "_her"))
	_gift.modulate.a = 1.0 if SkillBook.many(g, row.branch) >= int(SkillBook.book().gifts[row.branch].needs) else 0.6
	for branch: String in _heads:
		_heads[branch].text = "%s  %d / 10" % [t(NAMES[branch]), SkillBook.many(g, branch)]
	_points.text = t("map_ui.tree_points", {"n": SkillBook.points(g)})
	for b: Button in _flowers.values():
		b.queue_redraw()


func _stands(id: String, row: Dictionary) -> String:
	if SkillBook.has(g, id):
		var i: int = (g.now.get(SkillBook.slots(), []) as Array).find(id)
		return t("map_ui.tree_slot", {"n": i + 1, "key": host.button_name("skill_%d" % (i + 1))}) if i >= 0 else t("map_ui.tree_has")
	if not row.get("ready", true):
		return t("map_ui.tree_soon")
	if not SkillBook.is_open(g, id):
		return t("map_ui.tree_needs", {"n": row.needs, "branch": t(NAMES[row.branch])})
	return t("map_ui.tree_learn") if SkillBook.points(g) > 0 else t("map_ui.tree_none")


func _press(id: String) -> void:
	if id != _shown or Time.get_ticks_msec() / 1000.0 - _at < WAITS:
		_shows(id)
		return
	if SkillBook.has(g, id):
		_moves_on(id)
	elif SkillBook.row(id).get("ready", true) and SkillBook.learn(g, id):
		MapSounds.play("done")
		var lie: Array = g.now.get(SkillBook.slots(), ["", "", ""])
		if SkillBook.row(id).kind != "self" and lie.has(""):
			lie[lie.find("")] = id
			g.now[SkillBook.slots()] = lie
	else:
		SndBox.play("duel_no_mana")
	_shows(id)


func _forgets() -> void:
	SndBox.play("map_done" if SkillBook.forgets(g) else "duel_no_mana")
	_shows(_shown)


## To the next of the three buttons; what lay there takes its place.
func _moves_on(id: String) -> void:
	if SkillBook.row(id).kind == "self":
		return
	var lie: Array = g.now.get(SkillBook.slots(), ["", "", ""])
	var from := lie.find(id)
	var to := (from + 1) % 3
	if from >= 0:
		lie[from] = lie[to]
	lie[to] = id
	g.now[SkillBook.slots()] = lie
	SndBox.play("menu")
