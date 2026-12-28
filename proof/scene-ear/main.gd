extends Control
## A visible proof, not the finished Remi workbench.

const Ear := preload("res://scene_ear.gd")
const MOVE_2D := 25.0
const MOVE_3D := 0.5
var ear := Ear.new()
var stage: SubViewport
var message: Label
var dimension := "2d"
var buttons := {}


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
		buttons[item[0]] = button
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
	if OS.has_feature("web"):
		var window := JavaScriptBridge.get_interface("window")
		window.RemiEarCommand = JavaScriptBridge.create_callback(_on_page_command)
		await get_tree().process_frame
		await get_tree().process_frame
		_set_status(message.text)


func _on_page_command(args: Array) -> void:
	if args.is_empty():
		return
	var words := str(args[0]).split(" ")
	match words[0]:
		"2d", "3d": _switch(words[0])
		"choose": _choose()
		"left": _move(Vector2.LEFT)
		"right": _move(Vector2.RIGHT)
		"up": _move(Vector2.UP)
		"down": _move(Vector2.DOWN)
		"save": _save()
		"open": _open()


func _switch(next: String) -> void:
	dimension = next
	ear.fresh(dimension)
	_show_scene()
	_set_status(dimension.to_upper() + ": choose the object, then move it.")


func _show_scene() -> void:
	if is_instance_valid(ear.scene.get_parent()):
		ear.scene.get_parent().remove_child(ear.scene)
	stage.add_child(ear.scene)
	if dimension == "2d":
		ear.scene.position = Vector2(480, 240)


func _choose() -> void:
	_set_status("Object chosen. Use the arrows to move it." if ear.choose() else "Could not find the object.")


func _move(direction: Vector2) -> void:
	if ear.move_by(direction * (MOVE_2D if dimension == "2d" else MOVE_3D)):
		_set_status("Moved. Save it to keep the new place.")
	else:
		_set_status("Choose the object first.")


func _save() -> void:
	var error: Error = ear.save_scene()
	_set_status("Saved on this device. Browser storage can still be cleared." if error == OK else "Could not save (error %d)." % error, error)


func _open() -> void:
	var error: Error = ear.open_scene(dimension)
	if error == OK:
		_show_scene()
		_set_status("Opened the saved " + dimension.to_upper() + " scene.", OK)
	else:
		_set_status("Could not open a saved scene (error %d). Save one first." % error, error)


func object_position() -> Vector2:
	if not is_instance_valid(ear.scene):
		return Vector2.ZERO
	var object := ear.scene.get_node("Object")
	return object.position if object is Node2D else Vector2(object.position.x, object.position.z)


func _set_status(text: String, error: Error = OK) -> void:
	message.text = text
	if OS.has_feature("web"):
		var pos := object_position()
		var rects := {}
		for key in buttons:
			var b: Button = buttons[key]
			rects[key] = [b.global_position.x + b.size.x * 0.5, b.global_position.y + b.size.y * 0.5]
		var state := JSON.stringify({"ready": true, "dimension": dimension, "selected": ear.selected, "x": pos.x, "y": pos.y, "error": int(error), "message": text, "buttons": rects})
		JavaScriptBridge.eval("window.__earState = " + state + "; if (window.__onEarState) window.__onEarState(window.__earState);", true)
