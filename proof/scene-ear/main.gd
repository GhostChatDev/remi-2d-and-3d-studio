extends Control
## A visible proof, not the finished Remi workbench.

const Ear := preload("res://scene_ear.gd")
const MOVE_2D := 25.0
const MOVE_3D := 0.5
var ear := Ear.new()
var stage: SubViewport
var message: Label
var dimension := "2d"


func _ready() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(column)
	var title := Label.new()
	title.text = "Remi scene proof: choose, move, save and reopen"
	column.add_child(title)
	var note := Label.new()
	note.text = "A small test, not the finished studio. Save stays in this browser when storage is available."
	column.add_child(note)
	var row := HFlowContainer.new()
	column.add_child(row)
	for item in [["2D", _switch.bind("2d")], ["3D", _switch.bind("3d")], ["Choose object", _choose], ["Left", _move.bind(Vector2.LEFT)], ["Right", _move.bind(Vector2.RIGHT)], ["Up", _move.bind(Vector2.UP)], ["Down", _move.bind(Vector2.DOWN)], ["Save", _save], ["Open saved", _open]]:
		var button := Button.new()
		button.text = item[0]
		button.custom_minimum_size = Vector2(72, 48)
		button.pressed.connect(item[1])
		row.add_child(button)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(message)
	var viewport_container := SubViewportContainer.new()
	viewport_container.stretch = true
	viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	viewport_container.custom_minimum_size = Vector2(300, 300)
	column.add_child(viewport_container)
	stage = SubViewport.new()
	stage.size = Vector2i(960, 480)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.own_world_3d = true
	viewport_container.add_child(stage)
	_switch("2d")


func _switch(next: String) -> void:
	dimension = next
	ear.fresh(dimension)
	_show_scene()
	message.text = dimension.to_upper() + ": choose the object, then move it."


func _show_scene() -> void:
	stage.add_child(ear.scene)
	if dimension == "2d":
		ear.scene.position = Vector2(480, 240)


func _choose() -> void:
	message.text = "Object chosen. Use the arrows to move it." if ear.choose() else "Could not find the object."


func _move(direction: Vector2) -> void:
	if ear.move_by(direction * (MOVE_2D if dimension == "2d" else MOVE_3D)):
		message.text = "Moved. Save it to keep the new place."
	else:
		message.text = "Choose the object first."


func _save() -> void:
	var error: Error = ear.save_scene()
	message.text = "Saved on this device. Browser storage can still be cleared." if error == OK else "Could not save (error %d)." % error


func _open() -> void:
	var error: Error = ear.open_scene(dimension)
	if error == OK:
		_show_scene()
		message.text = "Opened the saved " + dimension.to_upper() + " scene."
	else:
		message.text = "Could not open a saved scene (error %d). Save one first." % error
