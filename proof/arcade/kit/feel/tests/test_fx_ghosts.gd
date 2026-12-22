extends TestKit
## After-images: in a dash, a launcher and a finisher, not in a run or a light cut; behind the hero, apart from each other, and soon gone.

var stage: FxStage


func run() -> void:
	await _sprites()
	check((await _most("run")) == 0, "a run leaves none")
	check((await _most("slash_1")) == 0, "a light cut leaves none")
	var dash := await _most("dash")
	check(dash >= 3 and dash <= 5, "a dash leaves a few: %d at a time" % dash)
	check((await _most("rise")) > 0 and (await _most("great")) > 0, "a launcher and a finisher too")
	ActJuice.calm = true
	check((await _most("dash")) == 0, "none with less motion")
	ActJuice.calm = false
	FxFeel.off("ghost")
	check((await _most("dash")) == 0, "none when it is off")
	FxFeel.on("ghost")


func _most(move: String) -> int:
	stage = FxStage.new()
	stage.look_for(move)
	root.add_child(stage)
	var calm := ActJuice.calm
	await frames(10)
	var g := stage.feel.ghosts
	stage.hero.look_play(move)
	var most := 0
	var near_ := INF
	for i in 50:
		await physics_frame
		most = maxi(most, g.list.size())
		for k in range(1, g.list.size()):
			near_ = minf(near_, g.list[k].at.distance_to(g.list[k - 1].at))
	if most > 1:
		check(near_ >= stage.hero.size.y * FxGhosts.APART, "%s: never one upon the other: %.0f px" % [move, near_])
	if most > 0:
		check(g.show_behind_parent and g.get_index() < stage.feel.trail.get_index(), "%s: behind the hero and the light of the blade" % move)
		check(g.list.is_empty() and g.get_child_count() == 0, "%s: and all are gone" % move)
		g.leave(null, stage.hero, stage.style.ghost)
		g.clear_at(stage.hero.position + Vector2(10, -20), 30.0)
		g.step()
		check(g.list.is_empty(), "%s: none where a blow lands" % move)
	ActJuice.calm = calm
	stage.free()
	return most


## A body made of sprites gives its own pictures, turned as it is.
func _sprites() -> void:
	var who := ActBody.new()
	who.size = Vector2i(20, 40)
	var look := Node2D.new()
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(Image.create_empty(64, 32, false, Image.FORMAT_RGBA8))
	sprite.region_enabled = true
	sprite.region_rect = Rect2(16, 0, 16, 32)
	sprite.centered = false
	sprite.offset = Vector2(-4, -32)
	sprite.flip_h = true
	look.add_child(sprite)
	who.add_child(look)
	root.add_child(who)
	who.position = Vector2(100, 200)
	var g := FxGhosts.new()
	root.add_child(g)
	g.leave(look, who, FxStyle.new().ghost)
	who.position.x += 1
	g.leave(look, who, FxStyle.new().ghost)
	check(g.list.size() == 1, "one, until he has moved on")
	var p: Dictionary = g.list[0].pictures[0]
	check(p.from == Rect2(16, 0, 16, 32) and p.to == Rect2(-4, -32, 16, 32) and p.place.origin == Vector2(100, 200) and p.flip.x < 0.0, "the picture of a sheet, where it was and as it was turned")
	var tones := []
	for i in FxGhosts.LIFE - 1:
		g.step()
		if not g._tone(g.list[0]) in tones:
			tones.append(g._tone(g.list[0]))
	check(tones.size() == 3, "it goes in three hard steps")
	await frames(1)
	g.free()
	who.free()
