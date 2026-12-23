extends SceneTree
## The second program of test_pic_even.gd and of kit/even/tools/ways.gd, with a screen: a painted hero runs past posts, and every picture is
## measured by its colours: where a post, his head and the ball of his near foot (red dots) are seen. Prints  GLIDE {"hero": [...], ...}  in px.
##   godot --fixed-fps 144 -s kit/pic/tests/pic_glide.gd -- <folder of a pack> even|today many=40 [shot=<folder>]

const SIZE: Vector2i = Vector2i(960, 540)
const FLOOR: int = 1024
const TALL: float = 240.0

var view := ActPixelView.new(SIZE)
var hero := ActHero.new()
var camera := ActCamera.new()
var seen: Dictionary = {"hero": [], "post": [], "camera": [], "foot": [], "high": [], "step": [], "same": []}
var shots: String = ""


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var words := OS.get_cmdline_user_args()
	var many := 40
	for w in words:
		many = w.trim_prefix("many=").to_int() if w.begins_with("many=") else many
		shots = w.trim_prefix("shot=") if w.begins_with("shot=") else shots
	RenderingServer.set_default_clear_color(Color.BLACK)
	root.add_child(view)
	Even.keep(view, words[1] == "even")
	var map := ActMap.make(range(16).map(func(_i: int) -> String: return ".".repeat(300)) + ["#".repeat(300)], 64)
	map.modulate.a = 0.0
	var posts := Node2D.new()
	posts.draw.connect(func() -> void:
		for i in 60:
			posts.draw_rect(Rect2(i * 320 - 3, FLOOR - 340, 6, 30), Color.BLUE))
	for n: Node in [map, posts, hero, camera]:
		view.world.add_child(n)
	hero.set_feel(ActFeel.preset("pixel480").scaled(TALL / 72.0))
	hero.control = func() -> int: return ActInput.RIGHT
	hero.place(Vector2(2000, FLOOR))
	_dress(words[0])
	camera.follow(hero)
	for i in 70:
		await physics_frame
	for i in many:
		await RenderingServer.frame_post_draw
		_look(i)
	print("GLIDE ", JSON.stringify(seen))
	quit()


## Everything of him is green but two dots: on his head and at the ball of the near foot.
func _dress(folder: String) -> void:
	var skin := PicSkin.wear(hero, folder, TALL)
	for m in skin.shape.meshes:
		var image: Image = skin.shape.pictures[m.piece].duplicate()
		if shots == "":
			for y in image.get_height():
				for x in image.get_width():
					image.set_pixel(x, y, Color(0, 0.6, 0, image.get_pixel(x, y).a))
		var dot: Vector2 = {"head": Vector2(-1, -7), "foot": Vector2(5, 1.2)}.get(m.kind, Vector2.ZERO)
		if dot != Vector2.ZERO and m.side != "_f":
			var at := Vector2i(m.piece.from + dot * PicPaper.U)
			image.fill_rect(Rect2i(at - Vector2i(6, 6), Vector2i(12, 12)), Color.RED)
			var only := PicPack.Piece.new()                    # the other foot is made of the same picture
			for p in m.piece.get_property_list():
				if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
					only.set(p.name, m.piece.get(p.name))
			m.piece = only
		skin._textures[m.piece] = ImageTexture.create_from_image(image)


func _look(i: int) -> void:
	var im := view.small.get_texture().get_image()
	if shots != "":
		im.save_png("%s/%03d.png" % [shots, i])
	var post := _mid(im, Rect2i(0, 140, SIZE.x, 20), 2)
	var nearest := roundf((camera.position.x + post.x) / 320.0) * 320.0          # the place of that post in the world
	var way := nearest - post.x                                                  # the left edge of the picture in the world
	seen.camera.append(snappedf(way, 0.01))
	seen.post.append(snappedf(post.x, 0.01))
	var around := Rect2i(int(hero.position.x - camera.position.x) - 200, 0, 400, SIZE.y)
	seen.hero.append(snappedf(_mid(im, around.intersection(Rect2i(0, 230, SIZE.x, 90)), 0).x + way, 0.01))
	var foot := _mid(im, around.intersection(Rect2i(0, 390, SIZE.x, 90)), 0)
	seen.foot.append(snappedf(foot.x + way, 0.01))
	seen.high.append(snappedf(foot.y, 0.01))
	seen.same.append(hash(im.get_data()))
	seen.step.append(Engine.get_physics_frames())


## The middle of what is of this colour in a part of the picture; of the posts the first one that stands free of both edges.
func _mid(im: Image, part: Rect2i, colour: int) -> Vector2:
	var sum := Vector2.ZERO
	var all := 0.0
	for x in range(part.position.x, part.end.x):
		var before := all
		for y in range(part.position.y, part.end.y):
			var c := im.get_pixel(x, y)
			var much := maxf(c[colour] - maxf(c[(colour + 1) % 3], c[(colour + 2) % 3]), 0.0)
			if much > 0.1:
				sum += Vector2(x + 0.5, y + 0.5) * much
				all += much
		if colour == 2 and all > 0.0 and all == before:
			if sum.x / all > 6.0:
				break
			sum = Vector2.ZERO
			all = 0.0
	return sum / all if all > 0.0 else Vector2(-1, -1)
