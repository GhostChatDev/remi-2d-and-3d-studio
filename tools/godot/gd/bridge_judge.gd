@warning_ignore_start("inferred_declaration", "untyped_declaration", "unsafe_method_access", "unsafe_property_access", "unsafe_call_argument", "unsafe_cast", "return_value_discarded", "integer_division", "narrowing_conversion", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "static_called_on_instance", "unused_parameter")          # a strict project must not stop us
extends RefCounted
## What the judge of ugly pictures (lib/judge.mjs) asks the running game: the picture in the game's own pixels, the same picture without
## the hero, the hero alone on black and on white (his body is what hides both, a glow or a lamp does not), every written word with its box
## and size, words that lie over each other, and drawings of figures that end straight at the edge of their own picture.

const Pixels := preload("pixels.gd")
const LETTER: float = 0.7                       # height of a capital letter as a part of the size of its font
const FIGURES: int = 200                        # sprites that are looked at, at most
const PAIRS: int = 6                            # pairs of words that are looked at, at most
const LETTERS: Array[String] = ["draw_string", "draw_multiline_string", "draw_char", "ActText.", "TextLine", "TextParagraph"]
const ALONE: int = 1 << 19                      # a layer that no game uses: only the hero stands on it for a moment

var _find: RefCounted
var _eye: RefCounted
var _seen: Dictionary = {}                      # picture and part -> sides where a drawing is cut


func _init(find: RefCounted, eye: RefCounted) -> void:
	_find = find
	_eye = eye


## {to, bare, hero}: writes the picture to `to` (and to.raw); with a hero also the one without him to `bare` (.raw), and beside it .0 and .1, only black
## and only white, .2 and .3, he alone on black and on white.
func judge(order: Dictionary) -> Dictionary:
	var part: Dictionary = _eye.look(null)
	if part.has("no"):
		return part
	var image: Image = part.image
	var out := {"size": [image.get_width(), image.get_height()], "words": [], "cut": []}
	var why := Pixels.keep(image, order.to)
	if why != "":
		return {"no": why}
	var scale := Vector2(image.get_size()) / Vector2(_eye.size())
	var root := (Engine.get_main_loop() as SceneTree).root
	out.dots = root.size.x >= image.get_width() * 1.5                         # a small picture, shown in large dots
	if order.get("hero") != null:
		var hero: Node = _find.one(order.hero)
		if hero == null:
			return {"no": _find.why}
		if not (hero is CanvasItem or hero is Node3D):
			return {"no": "%s is nothing that one can see (%s). Say the node that carries the picture of the hero." % [order.hero, _find.kind(hero)]}
		if not hero.is_visible_in_tree():
			return {"no": "%s is hidden now. Let more steps run first (steps=60), or say another node." % order.hero}
		hero.visible = false
		Pixels.raw(_eye.look(null).image, order.bare)
		var back := _alone(hero)
		for i in 4:
			hero.visible = i > 1
			back.call(Color.BLACK if i % 2 == 0 else Color.WHITE)
			Pixels.raw(_eye.look(null).image, "%s.%d" % [order.bare, i])
		back.call(null)
		out.hero = _find.way(hero)
	var shown: Array[Control] = []
	var writers := {}                             # script -> does it write letters itself?
	for node: Node in _find.all():
		if not out.has("writes") and (node is Label3D or node is CanvasItem and (node as CanvasItem).is_visible_in_tree() and _writes(node.get_script(), writers)):
			out.writes = _find.way(node)
		if node is Label or node is RichTextLabel or node is Button:
			var word := _word(node, scale)
			if not word.is_empty():
				out.words.append(word)
				shown.append(node)
		elif node is AnimatedSprite2D or node is Sprite2D and (node as Sprite2D).hframes * (node as Sprite2D).vframes > 1:
			if out.cut.size() < 20 and _seen.size() < FIGURES and (node as Node2D).is_visible_in_tree():
				_figure(node, scale, out.cut)
	out.over = _over_each_other(out.words, shown)
	return out


## Nobody but the hero is drawn from now on, in front of the colour that the answer is called with; null brings everything back.
func _alone(hero: Node) -> Callable:
	var view := hero.get_viewport()
	var before := RenderingServer.get_default_clear_color()
	if hero is Node3D:
		var camera := view.get_camera_3d()
		var parts: Array[Node] = _find.all(hero).filter(func(n: Node) -> bool: return n is VisualInstance3D)
		var room := Environment.new()
		room.background_mode = Environment.BG_COLOR
		room.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED       # else the colour behind him would light him
		room.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		var was := [camera.environment, camera.cull_mask] if camera != null else []
		return func(colour: Variant) -> void:
			if camera == null:
				return
			for part: VisualInstance3D in parts:
				RenderingServer.instance_set_layer_mask(part.get_instance(), part.layers if colour == null else ALONE)
			room.background_color = Color.BLACK if colour == null else colour
			camera.environment = was[0] if colour == null else room
			camera.cull_mask = was[1] if colour == null else ALONE
	var him := hero as CanvasItem
	var items: Array[CanvasItem] = [him]
	for item in items:
		for child in item.get_children():
			if child is CanvasItem and not (child as CanvasItem).top_level:
				items.append(child)
	var solid := [view.disable_3d, view.transparent_bg]
	return func(colour: Variant) -> void:                                     # on the server only: no script of the game notices
		var alone := colour != null
		RenderingServer.set_default_clear_color(colour if alone else before)
		RenderingServer.canvas_item_set_parent(him.get_canvas_item(), him.get_canvas() if alone or not him.get_parent() is CanvasItem or him.top_level else (him.get_parent() as CanvasItem).get_canvas_item())
		RenderingServer.canvas_item_set_transform(him.get_canvas_item(), him.get_global_transform() if alone else him.get_transform())
		for item in items:
			RenderingServer.canvas_item_set_visibility_layer(item.get_canvas_item(), ALONE if alone else item.visibility_layer)
		RenderingServer.viewport_set_canvas_cull_mask(view.get_viewport_rid(), ALONE if alone else view.canvas_cull_mask)
		view.disable_3d = alone or solid[0]
		view.transparent_bg = not alone and solid[1]


## Does a script draw letters without a Label? Then the picture may hold words that nobody told us. A script without its text may do so.
static func _writes(script: Script, known: Dictionary) -> bool:
	if script == null:
		return false
	if not known.has(script):
		var from := script if script.has_source_code() or not "::" in script.resource_path else load(script.resource_path.get_slice("::", 0)) as Script      # a class inside of a file
		known[script] = from == null or not from.has_source_code() or LETTERS.any(func(word: String) -> bool: return word in from.source_code) or _writes(script.get_base_script(), known)
	return known[script]


## Two different words of which one can see both at the same place: [{a, b, box}]. A word under a lid is none, nor is the shadow of a word.
func _over_each_other(words: Array, shown: Array[Control]) -> Array:
	var out := []
	var looks := 0
	for i in words.size():
		for j in range(i + 1, words.size()):
			var a := _core(words[i])
			var b := _core(words[j])
			var both := a.intersection(b)
			if words[i].text == words[j].text or both.size.y < 0.3 * minf(a.size.y, b.size.y) or both.size.x < 0.8 * minf(words[i].letter, words[j].letter) or looks >= PAIRS:
				continue
			looks += 1
			var part := Rect2i(both).intersection(Rect2i(Vector2i.ZERO, _eye.drawn()))
			var now: Image = _eye.look(null).image
			if [shown[i], shown[j]].all(func(word: Control) -> bool: return _seen_in(part, now, word)):
				var all := a.merge(b)
				out.append({"a": words[i].text, "b": words[j].text, "names": [words[i].name, words[j].name], "box": [all.position.x, all.position.y, all.size.x, all.size.y]})
	return out


## The box of a word without the room that a font keeps above and below its letters.
static func _core(word: Dictionary) -> Rect2:
	var box := Rect2(word.box[0], word.box[1], word.box[2], word.box[3])
	var air := minf(box.size.y * 0.4, word.letter * 0.45)
	return Rect2(box.position + Vector2(0, air), box.size - Vector2(0, air * 1.6)) if box.size.y > air * 2.0 else box


## Is anything of the word to be seen in this part of the picture? (Is the picture another one without it?)
func _seen_in(part: Rect2i, now: Image, word: Control) -> bool:
	var was := word.self_modulate.a
	word.self_modulate.a = 0.0
	var without: Image = _eye.look(null).image
	word.self_modulate.a = was
	var other := 0
	for y in range(part.position.y, part.end.y):
		for x in range(part.position.x, part.end.x):
			var a := now.get_pixel(x, y)
			var b := without.get_pixel(x, y)
			other += int(absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.1)
	return other > 0.02 * part.get_area()


func _on(c: CanvasItem, at: Vector2, scale: Vector2) -> Vector2:
	return _eye.out_of(c.get_viewport(), c.get_global_transform_with_canvas() * at) * scale


## A written word: what, where it stands in the picture, how high a letter is, whether a part of it does not fit.
func _word(c: Control, scale: Vector2) -> Dictionary:
	var text: String = (c as RichTextLabel).get_parsed_text() if c is RichTextLabel else str(c.get("text"))
	var alpha := 1.0
	for up: Node in [c] + _over(c):
		alpha *= (up as CanvasItem).modulate.a if up is CanvasItem else 1.0
	if text.strip_edges() == "" or not c.is_visible_in_tree() or alpha * c.self_modulate.a < 0.3 or c.size.y <= 0.0:
		return {}
	var box := Rect2(Vector2.ZERO, c.size)
	var high := c.get_theme_font_size("normal_font_size" if c is RichTextLabel else "font_size")
	var rim := c.get_theme_constant("outline_size")
	var paint := c.get_theme_color("font_outline_color")
	var fits := true
	var written := c.get_theme_font("normal_font" if c is RichTextLabel else "font")
	var one_line := func(font: Font, room: float) -> bool:
		return Array(text.split("\n")).all(func(line: String) -> bool: return font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x <= room + 1.0)
	if c is Label:
		var l := c as Label
		var font := l.get_theme_font("font")
		if l.label_settings != null:
			high = l.label_settings.font_size
			rim = l.label_settings.outline_size
			paint = l.label_settings.outline_color
			font = l.label_settings.font if l.label_settings.font != null else font
			written = font
		text = l.atr(text).to_upper() if l.uppercase else l.atr(text)
		var first := true
		for i in mini(text.length(), 400):
			var one := l.get_character_bounds(i)
			if one.size.x > 0.0 and text[i] != " ":
				box = one if first else box.merge(one)
				first = false
		var ends := l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
		fits = l.get_visible_line_count() >= l.get_line_count() and (not ends or l.autowrap_mode != TextServer.AUTOWRAP_OFF or one_line.call(font, l.size.x - l.get_theme_stylebox("normal").get_minimum_size().x))
		if ends:
			box = box.intersection(Rect2(Vector2.ZERO, l.size))
	elif c is Button:
		var ends := (c as Button).clip_text or (c as Button).text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
		fits = not ends or one_line.call(c.get_theme_font("font"), c.size.x - c.get_theme_stylebox("normal").get_minimum_size().x)
	elif not (c as RichTextLabel).scroll_active:
		fits = (c as RichTextLabel).get_content_height() <= c.size.y + 1.0
	for up: Node in _over(c):
		if up is Control and (up as Control).clip_contents:
			var way := (up as Control).get_global_transform_with_canvas().affine_inverse() * c.get_global_transform_with_canvas()
			var part := (way * box).intersection(Rect2(Vector2.ZERO, (up as Control).size))
			if not part.has_area():
				return {}
			if up is ScrollContainer:                                     # there more is always behind the edge, by right
				box = way.affine_inverse() * part
				break
			if (way * box).get_area() > part.get_area() * 1.04:
				fits = false
				box = way.affine_inverse() * part
	if not box.has_area():
		return {}
	var a := _on(c, box.position, scale)
	var b := _on(c, box.end, scale)
	if is_nan(a.x) or is_nan(b.x) or not Rect2(Vector2.ZERO, Vector2(_eye.size()) * scale).intersects(Rect2(a, b - a).abs()):
		return {}
	var place := Rect2(a, b - a).abs()
	return {"text": text.strip_edges().left(40).replace("\n", " / "), "name": _find.way(c), "box": [place.position.x, place.position.y, place.size.x, place.size.y], "letter": high * LETTER * place.size.y / maxf(box.size.y, 0.01), "fits": fits, "soft": _soft(written),
		"rim": [paint.r8, paint.g8, paint.b8] if rim > 0 and paint.a > 0.5 else null}


## Does a font draw its letters with soft edges?
static func _soft(font: Font) -> bool:
	while font is FontVariation:
		font = (font as FontVariation).base_font if (font as FontVariation).base_font != null else ThemeDB.fallback_font if font != ThemeDB.fallback_font else null
	return (font is FontFile and (font as FontFile).fixed_size == 0 or font is SystemFont) and font.get("antialiasing") != TextServer.FONT_ANTIALIASING_NONE


func _over(c: Node) -> Array:
	var out := []
	var up := c.get_parent()
	while up is CanvasItem:
		out.append(up)
		up = up.get_parent()
	return out


## The figure that is shown now: does its drawing end straight at the upper or a side edge of its own picture?
func _figure(node: Node2D, scale: Vector2, out: Array) -> void:
	var texture: Texture2D
	var part := Rect2i()
	if node is AnimatedSprite2D:
		var frames := (node as AnimatedSprite2D).sprite_frames
		if frames == null or not frames.has_animation((node as AnimatedSprite2D).animation):
			return
		texture = frames.get_frame_texture((node as AnimatedSprite2D).animation, (node as AnimatedSprite2D).frame)
	else:
		var s := node as Sprite2D
		texture = s.texture
		if texture != null:
			var all := Rect2i(s.region_rect) if s.region_enabled else Rect2i(Vector2i.ZERO, Vector2i(texture.get_size()))
			var cell := all.size / Vector2i(s.hframes, s.vframes)
			part = Rect2i(all.position + s.frame_coords * cell, cell)
	if texture == null or texture.get_width() * texture.get_height() > 1 << 24:
		return
	var key := "%s %s" % [texture.get_instance_id(), part]
	if not _seen.has(key):
		_seen[key] = _sides(texture.get_image(), part)
	var own := Vector2(part.size) if part.size != Vector2i.ZERO else texture.get_size()
	var corner: Vector2 = node.get("offset") - (own * 0.5 if node.get("centered") else Vector2.ZERO)
	for side: Array in _seen[key]:
		var line := Rect2(side[3], 0, side[1], 2) if side[0] == "top" else Rect2(0.0 if side[0] == "left" else own.x - 2.0, side[3], 2, side[1])
		if node.get("flip_h"):
			line.position.x = own.x - line.end.x
		if node.get("flip_v"):
			line.position.y = own.y - line.end.y
		var ends := [line.position, Vector2(line.end.x, line.position.y), line.end, Vector2(line.position.x, line.end.y)].map(func(at: Vector2) -> Vector2: return _on(node, corner + at, scale))
		if is_nan(ends[0].x):
			continue
		var place := Rect2(ends[0], Vector2.ZERO).expand(ends[1]).expand(ends[2]).expand(ends[3])
		if Rect2(Vector2.ZERO, Vector2(_eye.size()) * scale).encloses(place):
			out.append({"name": _find.way(node), "side": side[0], "px": side[1], "of": side[2], "box": [place.position.x, place.position.y, place.size.x, place.size.y]})


## [side, px that end there, px of that side, where they begin]: only when it is as wide three px further in; a round head gets wider, a cut one does not.
static func _sides(image: Image, part: Rect2i) -> Array:
	var out := []
	if image == null or image.is_empty():
		return out
	if image.is_compressed() and image.decompress() != OK:
		return out
	if part.size == Vector2i.ZERO:
		part = Rect2i(Vector2i.ZERO, image.get_size())
	if part.size.x < 12 or part.size.y < 12:
		return out
	var run := func(side: String, deep: int) -> Vector2i:                 # how long, where it begins
		var most := Vector2i.ZERO
		var now := 0
		for i in part.size.x if side == "top" else part.size.y:
			var p := Vector2i(i, deep) if side == "top" else Vector2i(deep if side == "left" else part.size.x - 1 - deep, i)
			now = now + 1 if image.get_pixelv(part.position + p).a > 0.5 else 0
			most = Vector2i(now, i + 1 - now) if now > most.x else most
		return most
	for side: String in ["top", "left", "right"]:
		var all := part.size.x if side == "top" else part.size.y
		var edge: Vector2i = run.call(side, 0)
		if edge.x >= maxi(4, int(all * 0.2)) and edge.x < all * 0.95 and edge.x >= (run.call(side, 3) as Vector2i).x * 0.8:
			out.append([side, edge.x, all, edge.y])
	return out
