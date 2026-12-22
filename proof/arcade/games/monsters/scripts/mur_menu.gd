class_name MurMenu
extends RefCounted
## All menus: the start menu, team, bag, creature book, options, shop and the quiet shelf. Menus lie on a stack of
## pages; B takes the top one away. The battle uses the same team and bag pages to pick something.

const PAGE := Rect2(0, 0, 240, 160)
const ROWS: int = 9              # lines a long list shows

var game: MurGame
var pages: Array[Dictionary] = []     # {"id", "at", "list", ...}
var _frame: int = 0


func _init(owner: MurGame) -> void:
	game = owner


func open() -> bool:
	return not pages.is_empty()


func close() -> void:
	pages.clear()


func top() -> Dictionary:
	return pages[-1]


func push(id: String, more: Dictionary = {}) -> void:
	var p := {"id": id, "at": 0, "list": []}
	p.merge(more, true)
	pages.append(p)
	_fill()


func open_start() -> void:
	MurUi.sound("menu")
	push("start")


func open_shop(items: Array) -> void:
	push("shop", {"items": items})


func open_storage() -> void:
	push("shelf")


## Somebody of the team is picked; then(number). can(beast) -> bool says who is possible.
func pick_beast(title: String, then: Callable, must: bool = false) -> void:
	push("team", {"title": title, "then": then, "must": must})


## A bag that only shows some kinds of things; then(item id).
func pick_item(kinds: Array, then: Callable) -> void:
	push("bag", {"kinds": kinds, "then": then})


## Refreshes the list of the page on top.
func _fill() -> void:
	if not open():
		return
	var p := top()
	match p.id:
		"start":
			p.list = ["menu_book", "menu_team", "menu_bag", "menu_save", "menu_options", "menu_title", "menu_close"]
		"team":
			p.list = range(game.team.party.size())
		"bag", "sell":
			p.list = game.book.rules.items.keys().filter(func(i: String) -> bool:
				return game.team.count(i) > 0 and (not p.has("kinds") or game.book.rules.items[i].kind in p.kinds))
		"buy":
			p.list = p.items
		"book":
			p.list = game.book.rules.creatures.keys()
		"options":
			p.list = ["opt_text", "opt_anim", "back"]
		"shop":
			p.list = ["shop_buy", "shop_sell", "shop_leave"]
		"shelf":
			p.list = ["box_store", "box_take", "back"]
		"boxed":
			p.list = range(game.team.box.size())
		"beast_do":
			p.list = ["team_look", "team_swap", "back"]
	p.at = clampi(p.at, 0, maxi(0, p.list.size() - 1))


func back() -> void:
	if top().get("must", false):
		return
	pages.pop_back()
	_fill()
	MurUi.sound("menu")


func step(pressed: int) -> void:
	_frame += 1
	var p := top()
	if p.id == "options" and pressed & (MurPad.LEFT | MurPad.RIGHT) and p.at < 2:
		if p.at == 0:
			game.options.text = clampi(int(game.options.text) + (1 if pressed & MurPad.RIGHT else -1), 0, 3)
		else:
			game.options.show = not game.options.show
		MurUi.sound("select")
		return
	p.at = MurUi.move(p.at, p.list.size(), pressed)
	if pressed & MurPad.B or (pressed & MurPad.START and p.id == "start"):
		back()
	elif pressed & MurPad.A:
		if p.list.is_empty():
			back()
			return
		MurUi.sound("menu")
		_choose(p, p.list[p.at])


func _choose(p: Dictionary, what: Variant) -> void:
	match p.id:
		"start":
			_choose_start(what)
		"team":
			if p.has("then"):
				if not p.get("keep", false):
					pages.erase(p)
				p.then.call(what)
			else:
				push("beast_do", {"who": what})
		"beast_do":
			pages.pop_back()
			if what == "team_look":
				push("look", {"beast": game.team.party[p.who], "list": [0]})
			elif what == "team_swap":
				pick_beast("swap_with", func(n: int) -> void:
					game.team.swap(p.who, n)
					_fill())
		"look":
			back()
		"bag":
			if p.has("then"):
				pages.erase(p)
				p.then.call(what)
			else:
				_use(what)
		"options":
			if what == "back":
				back()
		"shop":
			match what:
				"shop_buy":
					push("buy", {"items": p.items})
				"shop_sell":
					push("sell")
				_:
					back()
		"buy":
			if game.team.count(what) >= MonTeam.STACK_MAX:
				game.box.say(game.book.ui("shop_full"))
			elif game.team.buy(what):
				MurUi.sound("catch")
			else:
				game.box.say(game.book.ui("shop_poor"))
		"sell":
			var before := game.team.money
			game.team.sell(what)
			game.box.say(game.book.ui("shop_sold", [game.team.money - before]))
			_fill()
		"shelf":
			match what:
				"box_store":
					pick_beast("box_store", func(n: int) -> void:
						if not game.team.store(n):
							game.box.say(game.book.ui("box_last")))
				"box_take":
					if game.team.box.is_empty():
						game.box.say(game.book.ui("box_empty"))
					else:
						push("boxed")
				_:
					back()
		"boxed":
			if not game.team.take(what):
				game.box.say(game.book.ui("box_full"))
			_fill()


func _choose_start(what: String) -> void:
	match what:
		"menu_book":
			push("book")
		"menu_team":
			if not game.team.party.is_empty():
				push("team", {"title": "team"})
		"menu_bag":
			push("bag")
		"menu_options":
			push("options")
		"menu_save":
			game.ask(game.book.ui("save_ask"), [game.book.ui("yes"), game.book.ui("no")], func(n: int) -> void:
				if n == 0:
					var good := game.save_game()
					MurUi.sound("heal" if good else "ko")
					game.box.say(game.book.ui("saved" if good else "save_failed")))
		"menu_title":
			close()
			game.to_title()
		_:
			back()


## Uses something from the bag while walking.
func _use(item: String) -> void:
	var it: Dictionary = game.book.rules.items[item]
	if it.kind == "veil":
		game.veil = int(it.amount)
		game.team.give(item, -1)
		game.box.say(game.book.ui("veil_on"))
		_fill()
	elif it.kind == "reed":
		game.box.say(game.book.ui("no_wild_song"))
	elif not game.team.party.is_empty():
		push("team", {"title": "team_use", "keep": true, "then": func(n: int) -> void:
			if game.team.party[n].use(item):
				MurUi.sound("heal")
				game.team.give(item, -1)
			else:
				game.box.say(game.book.ui("no_use"))
			if game.team.count(item) < 1:
				back()})


# ---------------------------------------------------------------- the picture

func paint(c: CanvasItem) -> void:
	var p := top()
	var b := game.book
	match p.id:
		"start":
			_list(c, Rect2(168, 4, 68, 13 * p.list.size() + 12), p.list.map(func(t: String) -> String: return b.ui(t)), p.at)
			MurUi.panel(c, Rect2(4, 4, 84, 20))
			MurUi.text(c, 13, 10, b.ui("money", [game.team.money]))
		"team", "beast_do":
			_paint_team(c, pages[-2] if p.id == "beast_do" else p)
			if p.id == "beast_do":
				_list(c, Rect2(176, 104, 60, 52), p.list.map(func(t: String) -> String: return b.ui(t)), p.at)
		"look":
			_paint_look(c, p.beast)
		"bag", "buy", "sell":
			_paint_items(c, p)
		"book":
			_paint_book(c, p)
		"options":
			_paint_options(c, p)
		"shop", "shelf":
			_list(c, Rect2(4, 4, 116, 13 * p.list.size() + 12), p.list.map(func(t: String) -> String: return b.ui(t)), p.at)
			if p.id == "shop":
				MurUi.panel(c, Rect2(152, 4, 84, 20))
				MurUi.text(c, 161, 10, b.ui("money", [game.team.money]))
		"boxed":
			MurUi.panel(c, PAGE)
			MurUi.text(c, 10, 8, b.ui("box_title"), MurUi.GOLD)
			_long_list(c, p, func(n: int) -> String:
				var m := game.team.box[n]
				return "%s  %s %d" % [b.name_of("creature", m.kind), b.ui("level"), m.level])
			if not p.list.is_empty():
				c.draw_texture(MurCreatures.texture(game.team.box[p.at].kind, false, (_frame / 28) % 2), Vector2(162, 50))


func _list(c: CanvasItem, r: Rect2, lines: Array, at: int) -> void:
	MurUi.panel(c, r)
	for n in lines.size():
		MurUi.text(c, r.position.x + 16, r.position.y + 7 + n * 13, lines[n])
	MurUi.hand(c, r.position.x + 7, r.position.y + 7 + at * 13, _frame)


func _long_list(c: CanvasItem, p: Dictionary, line: Callable, right: Callable = Callable()) -> void:
	var from := clampi(p.at - ROWS / 2, 0, maxi(0, p.list.size() - ROWS))
	for n in mini(ROWS, p.list.size()):
		var y := 24.0 + n * 13
		MurUi.text(c, 20, y, line.call(p.list[from + n]))
		if right.is_valid():
			MurUi.text_right(c, 146, y, right.call(p.list[from + n]))
	if not p.list.is_empty():
		MurUi.hand(c, 11, 24 + (p.at - from) * 13, _frame)
	if from > 0:
		MurUi.text(c, 74, 15, "~", MurUi.GOLD)
	if from + ROWS < p.list.size():
		MurUi.text(c, 74, 143, "~", MurUi.GOLD)


func _paint_team(c: CanvasItem, p: Dictionary) -> void:
	var b := game.book
	MurUi.panel(c, PAGE)
	MurUi.text(c, 10, 7, b.ui(p.get("title", "team")), MurUi.GOLD)
	for n in game.team.party.size():
		var m := game.team.party[n]
		var r := Rect2(6 + (n % 2) * 115, 19 + (n / 2) * 45, 113, 43)
		c.draw_rect(r, MurUi.GOLD if n == p.at else MurUi.SHADE)
		c.draw_rect(r.grow(-1), Color("#fff9e6") if n == p.at else Color("#f1e6c6"))
		c.draw_texture_rect(MurCreatures.texture(m.kind, false, (_frame / 28) % 2 if n == p.at else 0), Rect2(r.position + Vector2(2, 4), Vector2(36, 36)), false, Color.WHITE if m.alive() else Color(0.5, 0.45, 0.6))
		MurUi.text(c, r.position.x + 40, r.position.y + 4, b.name_of("creature", m.kind))
		MurUi.text(c, r.position.x + 40, r.position.y + 15, "%s %d" % [b.ui("level"), m.level])
		if m.status != "":
			MurUi.tag(c, r.position.x + 82, r.position.y + 14, b.ui("st_" + m.status), MurUi.STATUS[m.status])
		MurUi.health(c, Rect2(r.position + Vector2(41, 27), Vector2(66, 3)), m.hp, m.max_hp())
		MurUi.text_right(c, r.position.x + 108, r.position.y + 32, "%d/%d" % [m.hp, m.max_hp()])


func _paint_look(c: CanvasItem, m: MonBeast) -> void:
	var b := game.book
	MurUi.panel(c, PAGE)
	c.draw_rect(Rect2(7, 7, 70, 70), Color("#b8d8a8"))
	c.draw_texture(MurCreatures.texture(m.kind, false, (_frame / 28) % 2), Vector2(10, 11))
	MurUi.text(c, 82, 9, "%s  %s %d" % [b.name_of("creature", m.kind), b.ui("level"), m.level])
	var x := 82.0
	for t: String in m.types():
		x += MurUi.tag(c, x, 21, b.name_of("type", t), MurUi.TYPES[t]) + 3
	for i in 6:
		var y := 35.0 + (i % 3) * 12
		var left := 82.0 + (i / 3) * 76
		MurUi.text(c, left, y, b.ui("stat_" + MonData.STATS[i]))
		MurUi.text_right(c, left + 70, y, "%d/%d" % [m.hp, m.max_hp()] if i == 0 else str(m.stats[i]))
	var from := MonData.exp_for(m.level)
	var to := MonData.exp_for(m.level + 1)
	MurUi.bar(c, Rect2(83, 74, 144, 2), float(m.points - from) / (to - from), Color("#48a0d8"))
	for i in m.moves.size():
		var y := 83.0 + i * 12
		var move: Dictionary = b.rules.moves[m.moves[i].id]
		MurUi.tag(c, 10, y - 1, b.name_of("type", move.type) if b.texts.type.has(move.type) else "-", MurUi.TYPES.get(move.type, MurUi.FAINT))
		MurUi.text(c, 48, y, b.name_of("move", m.moves[i].id))
		MurUi.text(c, 130, y, "%s %s" % [b.ui("power"), str(int(move.power)) if int(move.power) > 0 else "-"])
		MurUi.text_right(c, 230, y, "%d/%d" % [m.moves[i].breath, int(move.breath)])
	var lore := MurFont.wrap(b.name_of("creature", m.kind, 1), 220)
	for n in mini(2, lore.size()):
		MurUi.text(c, 10, 133 + n * 11, lore[n], Color("#7a5a3c"))


func _paint_items(c: CanvasItem, p: Dictionary) -> void:
	var b := game.book
	MurUi.panel(c, PAGE)
	MurUi.text(c, 10, 8, b.ui({"bag": "bag", "buy": "shop_buy", "sell": "shop_sell"}[p.id]), MurUi.GOLD)
	MurUi.text_right(c, 230, 8, b.ui("money", [game.team.money]))
	if p.list.is_empty():
		MurUi.text(c, 20, 30, b.ui("bag_empty"))
		return
	_long_list(c, p, func(i: String) -> String: return b.name_of("item", i),
		func(i: String) -> String: return str(int(b.rules.items[i].price)) if p.id == "buy" else (str(int(b.rules.items[i].price) / 2) if p.id == "sell" else "x%d" % game.team.count(i)))
	var item: String = p.list[p.at]
	c.draw_rect(Rect2(154, 24, 78, 112), Color("#f1e6c6"))
	var lines := MurFont.wrap(b.name_of("item", item, 1), 70)
	for n in lines.size():
		MurUi.text(c, 159, 30 + n * 12, lines[n])
	if p.id != "bag":
		MurUi.text(c, 159, 122, "x%d" % game.team.count(item), MurUi.GOLD)


func _paint_book(c: CanvasItem, p: Dictionary) -> void:
	var b := game.book
	MurUi.panel(c, PAGE)
	MurUi.text(c, 10, 8, b.ui("seen", [game.team.seen.size()]), MurUi.GOLD)
	MurUi.text(c, 70, 8, b.ui("owned", [game.team.owned.size()]), MurUi.GOLD)
	_long_list(c, p, func(k: String) -> String: return b.name_of("creature", k) if game.team.seen.has(k) else b.ui("unknown"),
		func(k: String) -> String: return "*" if game.team.owned.has(k) else "")
	var kind: String = p.list[p.at]
	c.draw_rect(Rect2(156, 20, 76, 70), Color("#b8d8a8"))
	if not game.team.seen.has(kind):
		c.draw_texture(MurCreatures.texture(kind), Vector2(162, 23), Color(0.12, 0.1, 0.2, 0.25))
		MurUi.text(c, 156, 95, b.ui("not_yet"))
		return
	c.draw_texture(MurCreatures.texture(kind, false, (_frame / 28) % 2), Vector2(162, 23))
	var x := 156.0
	for t: String in b.rules.creatures[kind].types:
		x += MurUi.tag(c, x, 93, b.name_of("type", t), MurUi.TYPES[t]) + 3
	if game.team.owned.has(kind):
		var lines := MurFont.wrap(b.name_of("creature", kind, 1), 78)
		for n in mini(5, lines.size()):
			MurUi.text(c, 156, 106 + n * 10, lines[n])


func _paint_options(c: CanvasItem, p: Dictionary) -> void:
	var b := game.book
	MurUi.panel(c, Rect2(20, 30, 200, 80))
	for n in p.list.size():
		MurUi.text(c, 42, 42 + n * 16, b.ui(p.list[n]))
	MurUi.text_right(c, 206, 42, b.ui(["opt_slow", "opt_mid", "opt_fast", "opt_instant"][int(game.options.text)]), MurUi.GOLD)
	MurUi.text_right(c, 206, 58, b.ui("opt_on" if game.options.show else "opt_off"), MurUi.GOLD)
	MurUi.hand(c, 31, 42 + p.at * 16, _frame)
	MurUi.text(c, 42, 93, b.ui("opt_help"), MurUi.FAINT)
