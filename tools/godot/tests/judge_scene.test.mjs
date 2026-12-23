// The judge of ugly pictures in a running scene: it knows every word and the outline of the hero, whatever light he carries.
import assert from 'node:assert/strict';
import test from 'node:test';
import { app } from './helper.mjs';
import { toy } from './toy.mjs';

const scene = (kind, type = '2D') => `[gd_scene format=3]\n\n[ext_resource type="Script" path="res://room${type}.gd" id="1"]\n\n[node name="Room" type="Node${type}"]\nscript = ExtResource("1")\nkind = "${kind}"\n`;
// Stones behind, tufts of grass in front, a hero in one colour with a glow, a lamp and a halo of his own drawing; kind "dark" gives him the colour of the wall in that light.
const ROOM = `extends Node2D
@export var kind: String = ""
var _dice := RandomNumberGenerator.new()
func _ready() -> void:
	_dice.seed = 4
	var hero := Hero.new()
	hero.name = "Hero"
	hero.position = Vector2(160, 125)
	hero.dark = kind == "dark"
	add_child(hero)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 160
	soft.height = 160
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	var glow := Sprite2D.new()
	glow.texture = soft
	glow.modulate = Color(1, 0.8, 0.5, 0.35)
	glow.show_behind_parent = true
	hero.add_child(glow)
	var lamp := PointLight2D.new()
	lamp.texture = soft
	lamp.energy = 0.5
	hero.add_child(lamp)
	if kind == "words":
		_words()
func _words() -> void:
	const LONG := "The gate opens only when both lamps burn"
	var clip := _label("Clip", LONG, Vector2(4, 2))
	clip.clip_text = true
	clip.size = Vector2(90, 20)
	var dots := _label("Dots", LONG, Vector2(4, 22))
	dots.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dots.size = Vector2(90, 20)
	var field := Control.new()
	field.name = "Field"
	field.position = Vector2(4, 42)
	field.size = Vector2(90, 20)
	field.clip_contents = true
	add_child(field)
	_label("Inner", LONG, Vector2.ZERO, field)
	_label("Score", "SCORE 004210", Vector2(180, 2))
	_label("Lives", "LIVES 3 OF 5", Vector2(186, 8))
	_label("Fine", "HP 12", Vector2(180, 30))
	_label("Shade", "BOSS", Vector2(251, 31))
	_label("Boss", "BOSS", Vector2(250, 30))
	_label("Under", "HIDDEN", Vector2(230, 58))
	var lid := ColorRect.new()
	lid.color = Color(0.08, 0.08, 0.14)
	lid.position = Vector2(226, 56)
	lid.size = Vector2(80, 30)
	add_child(lid)
	_label("Lid", "RESUME", Vector2(230, 58))
	var roll := ScrollContainer.new()
	roll.name = "Roll"
	roll.position = Vector2(4, 66)
	roll.size = Vector2(90, 30)
	add_child(roll)
	_label("Rolls", "one\\ntwo\\nthree\\nfour\\nfive", Vector2.ZERO, roll)
	var image := Image.create(64, 24, false, Image.FORMAT_RGBA8)                       # two cells; the head reaches the upper edge of its cell
	image.fill_rect(Rect2i(8, 0, 12, 24), Color.ORANGE)
	image.fill_rect(Rect2i(40, 0, 12, 24), Color.ORANGE)
	var cut := Sprite2D.new()
	cut.name = "Cut"
	cut.texture = ImageTexture.create_from_image(image)
	cut.hframes = 2
	cut.position = Vector2(290, 140)
	add_child(cut)
func _label(called: String, text: String, at: Vector2, to: Node = self) -> Label:
	var l := Label.new()
	l.name = called
	l.text = text
	l.position = at
	l.add_theme_font_size_override("font_size", 14)
	to.add_child(l)
	return l
func _draw() -> void:
	_dice.seed = 4
	draw_rect(Rect2(0, 0, 320, 180), Color(0.16, 0.18, 0.28))
	for i in 420:
		draw_rect(Rect2(_dice.randf() * 320 - 10, _dice.randf() * 180, 5 + _dice.randf() * 14, 4 + _dice.randf() * 6), Color(0.16, 0.18, 0.28).lightened(_dice.randf() * 0.12))
class Hero extends Node2D:
	var dark := false
	func _draw() -> void:
		draw_circle(Vector2.ZERO, 36, Color(1, 0.9, 0.6, 0.12))
		draw_rect(Rect2(-10, -30, 20, 60), Color(0.335, 0.34, 0.33) if dark else Color(0.9, 0.45, 0.15))
`;
const HALL = `extends Node3D
@export var kind: String = ""
func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for i in 90:
		_box(Vector3(dice.randf_range(-8, 8), dice.randf_range(0, 4), -3), Vector3(1, 0.6, 1), Color(0.3, 0.33, 0.4).darkened(dice.randf() * 0.5))
	_box(Vector3(0, -0.5, 0), Vector3(40, 1, 40), Color(0.45, 0.5, 0.35))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 50, 0)
	sun.light_energy = 0.3
	add_child(sun)
	var hero := Node3D.new()
	hero.name = "Hero"
	add_child(hero)
	var body := _box(Vector3(0, 1, 0), Vector3(0.7, 2, 0.5), Color(0.85, 0.25, 0.15))
	body.reparent(hero)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.8, 1.4, 1)
	lamp.omni_range = 9
	lamp.light_energy = 2.0
	hero.add_child(lamp)
	var eye := Camera3D.new()
	eye.position = Vector3(0, 2, 7)
	add_child(eye)
func _box(at: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = BoxMesh.new()
	(out.mesh as BoxMesh).size = size
	out.position = at
	out.material_override = StandardMaterial3D.new()
	(out.material_override as StandardMaterial3D).albedo_color = colour
	add_child(out)
	return out
`;
// Pale marks that look like letters: in a picture nobody knows better, but this scene has a Label for each of its words.
const SIGNS = `extends Node2D
@export var kind: String = ""
func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(640, 360)
	if kind == "coins":                                                                  # a small picture shown twice as large: a smooth font comes out in soft dots
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		get_window().content_scale_size = Vector2i(320, 180)
		var hard := (ThemeDB.fallback_font as FontFile).duplicate() as FontFile
		hard.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		for i in 2:
			var word := Label.new()
			word.name = ["Smooth", "Hard"][i]
			word.text = "COINS 07"
			word.position = Vector2(10 + i * 100, 10)
			word.add_theme_font_size_override("font_size", 16)
			if i == 1:
				word.add_theme_font_override("font", hard)
			add_child(word)
func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("181a2c"))
	if kind == "coins":
		for i in 500:
			draw_rect(Rect2(i * 37 % 315, 40 + i * 23 % 138, 4 + i % 9, 2 + i % 5), Color("343850").lightened(fmod(i * 0.07, 0.3)))
		return
	for i in 10:
		var rows: String = ["25755", "65656", "74647", "55755", "34553", "44447", "65557", "25552", "71717", "55222"][i]
		for y in 5:
			for x in 3:
				if int(rows[y]) & (4 >> x):
					draw_rect(Rect2(20 + i * 8 + x * 2, 40 + y * 2, 2, 2), Color("343850"))
	for i in 900:
		draw_rect(Rect2(i * 37 % 315 * 2, 80 + i * 23 % 138 * 2, 4 + i % 9 * 2, 2 + i % 5 * 2), Color("343850").lightened(fmod(i * 0.07, 0.3)))
`;
const line = (text, what) => text.split('\n').find((l) => l.includes(what)) ?? '';
const box = (text) => (text.match(/: (\d+), (\d+), (\d+), (\d+)\]/) ?? []).slice(1).map(Number);

test('a hero is judged by his body, not by the light that he carries; words that are cut, or lie over each other, are found', async () => {
  const root = await toy({ 'shots/.gdignore': '', 'room2D.gd': ROOM, 'room3D.gd': HALL, 'words.tscn': scene('words'), 'dark.tscn': scene('dark'), 'night.tscn': scene('', '3D'), 'roomS.gd': SIGNS, 'signs.tscn': scene('').replace('room2D', 'roomS'), 'coins.tscn': scene('coins').replace('room2D', 'roomS') });
  const a = await app('old'), ask = async (file, hero = 'Hero') => (await a.call('look', { op: 'judge', project: root, scene: file, to: 'shots/last.png', ...(hero && { hero }) })).text;
  try {
    const s = await ask('words.tscn');
    assert.match(s, /Hero: (\d|1\d) % of his outline is lost/); assert.doesNotMatch(s, /gets lost|Hero is cut off/);
    for (const name of ['Clip', 'Dots', 'Inner']) assert.match(line(s, `${name})`), /"The gate opens .* does not fit into its field/, name);
    for (const name of ['Fine', 'Rolls', 'Boss', 'Shade', 'Lid']) assert.equal(line(s, `${name})`), '', name);
    assert.match(line(s, 'over each other'), /"SCORE 004210".*"LIVES 3 OF 5"|"LIVES 3 OF 5".*"SCORE 004210"/);
    assert.equal(s.match(/over each other/g).length, 1, 'a shadow of the same word and a word under a lid are none');
    const [x, y, w, h] = box(line(s, 'Cut ends straight')); assert.ok(x >= 270 && x + w <= 306 && y >= 114 && y + h <= 142, `the box lies on the head: ${[x, y, w, h]}`);
    assert.doesNotMatch(s, /A line of text/);
    assert.match(await ask('dark.tscn'), /FAULT.*Hero gets lost/, 'a glow does not save him whose body has the colour of the lit wall');
    const night = await ask('night.tscn'); assert.match(night, /Hero: (\d|1\d) % of his outline is lost/); assert.doesNotMatch(night, /Hero is cut off/);
    assert.match(await ask('signs.tscn', ''), /hint.*A line of text is hard to read/); assert.match((await a.call('look', { op: 'judge', project: root, picture: 'shots/last.png' })).text, /FAULT.*A line of text is hard to read/);
    const coins = await ask('coins.tscn', ''); assert.match(line(coins, 'soft edges'), /FAULT.*"COINS 07" \(Smooth\)/, coins); assert.doesNotMatch(coins, /\(Hard\)/);
  } finally { await a.end(); }
});
