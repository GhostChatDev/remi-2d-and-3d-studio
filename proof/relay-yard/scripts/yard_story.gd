class_name YardStory
extends Node3D
## Puts the story in the yard: Odrun stands by the hazard, the player can talk to him, the key and
## the ending are story events. The game can be won without ever talking to him.

signal ending_started(which: String)   # "send", "keep" or "quiet"

const STORY: String = "res://story/lamp_key.json"
const STRINGS: String = "res://story/strings.csv"
const ODRUN_POS: Vector3 = Vector3(3.2, 0.0, -0.4)   # m
const TALK_DISTANCE: float = 1.8                      # m, flat distance

var player: YardPlayer
var game: RunGame
var runner: DialogueRunner = DialogueRunner.new()
var box: DialogueBox
var prompt: Button
var quest: Label


func _init(p_player: YardPlayer, p_game: RunGame) -> void:
	player = p_player
	game = p_game


## Reads the text table: { "en": { key: text }, "fr": { ... } }
static func read_strings(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	var langs := f.get_csv_line().slice(1)
	var out: Dictionary = {}
	for l in langs:
		out[l] = {}
	while not f.eof_reached():
		var row := f.get_csv_line()
		for i in range(1, mini(row.size(), langs.size() + 1)):
			out[langs[i - 1]][row[0]] = row[i]
	return out


func _ready() -> void:
	runner.load_file(STORY)
	var texts := read_strings(STRINGS)
	for lang: String in texts:
		var t := Translation.new()
		t.locale = lang
		for key: String in texts[lang]:
			t.add_message(key, texts[lang][key])
		TranslationServer.add_translation(t)
	box = DialogueBox.new(runner)
	add_child(box)
	box.finished.connect(_end_talk)
	var layer := CanvasLayer.new()
	add_child(layer)
	quest = Label.new()
	RunGame.style_label(quest, 24)
	quest.position = Vector2(16.0, 80.0)
	layer.add_child(quest)
	prompt = Button.new()
	prompt.text = tr("prompt_talk")
	prompt.focus_mode = Control.FOCUS_NONE
	prompt.custom_minimum_size = Vector2(260.0, 64.0)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 40)
	prompt.pressed.connect(talk)
	layer.add_child(prompt)
	game.run_started.connect(_reset)
	game.won.connect(_play_ending)
	var body := StaticBody3D.new()  # so nobody walks through him
	body.position = ODRUN_POS + Vector3(0.0, 0.8, 0.0)
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.35
	cylinder.height = 1.6
	shape.shape = cylinder
	body.add_child(shape)
	var stand_in := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.35
	mesh.height = 1.6
	stand_in.mesh = mesh
	body.add_child(stand_in)
	add_child(body)


func _play_ending() -> void:
	box.open("endings")
	ending_started.emit("send" if runner.flags.has("send") else "keep" if runner.flags.has("keep") else "quiet")


func can_talk() -> bool:
	var d := player.global_position - ODRUN_POS
	return game.state == RunGame.State.PLAYING and not game.talking and not game.paused \
		and Vector2(d.x, d.z).length() <= TALK_DISTANCE


func talk() -> void:
	if not can_talk():
		return
	game.talking = true
	player.controls_enabled = false
	box.open("entry")


func _end_talk() -> void:
	if game.state != RunGame.State.PLAYING:
		return
	# Two steps later, so the press that closed the box is not also a jump.
	await get_tree().physics_frame
	await get_tree().physics_frame
	game.talking = false
	player.controls_enabled = game.state == RunGame.State.PLAYING


func _reset() -> void:
	box.close()
	runner.flags.clear()


func _physics_process(_delta: float) -> void:
	if game.has_pickup:
		runner.flags["key"] = true
	prompt.visible = can_talk()
	quest.text = tr(runner.quest_text())
	if prompt.visible and Input.is_action_just_pressed("interact"):
		talk()
