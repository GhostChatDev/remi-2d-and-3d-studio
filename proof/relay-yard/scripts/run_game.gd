class_name RunGame
extends Node3D
## The rules of the Relay Yard game: take the key, open the exit, avoid the sliding hazard.
## States: PLAYING, WON, LOST. Pause is a flag on top of PLAYING. Units: metres, seconds.

signal run_started
signal won
signal lost
signal key_taken

enum State { PLAYING, WON, LOST }

const SAVE_VERSION: int = 1
const PICKUP_POS: Vector3 = Vector3(4.0, 0.0, -4.0)   # m, on the floor
const EXIT_POS: Vector3 = Vector3(-4.5, 0.0, 4.5)     # m
const PICKUP_RADIUS: float = 0.8   # m, flat distance that collects the key
const EXIT_RADIUS: float = 0.9     # m, flat distance that touches the exit
const HAZARD_Z: float = -2.9       # m, the hazard slides along x at this z
const HAZARD_X_MIN: float = 1.4    # m, the hazard guards the key
const HAZARD_X_MAX: float = 5.4    # m
const HAZARD_SPEED: float = 2.5    # m/s
const HAZARD_HALF: float = 0.3     # m, half width of the hazard box
const HAZARD_HEIGHT: float = 0.6   # m, a jump of 1.2 m clears it

var player: YardPlayer
var state: State = State.PLAYING
var has_pickup: bool = false
var paused: bool = false
var talking: bool = false          # a conversation holds the clock and the hazard
var hazard_time: float = 0.0       # s, only runs while playing and not paused
var run_time: float = 0.0          # s of the current run
var message: String = "Take the key, then reach the exit."
var wins: int = 0
var best_time: float = -1.0        # s, -1 = no finished run yet
var save_path: String = "user://relay_yard_save.json"
var save_was_damaged: bool = false
var hazard_node: MeshInstance3D
var pickup_node: MeshInstance3D
var exit_node: MeshInstance3D
var label: Label


func _init(p_player: YardPlayer) -> void:
	player = p_player


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps listening for pause and retry while paused
	hazard_node = _make_box(Vector3(HAZARD_HALF * 2.0, HAZARD_HEIGHT, HAZARD_HALF * 2.0), Color("#d83a3a"))
	pickup_node = _make_box(Vector3(0.4, 0.4, 0.4), Color("#f2d230"))
	exit_node = _make_box(Vector3(1.2, 2.0, 0.3), Color("#7a7a7a"))
	exit_node.position = EXIT_POS + Vector3(0.0, 1.0, 0.0)
	var layer := CanvasLayer.new()
	label = Label.new()
	style_label(label, 20)
	label.position = Vector2(16.0, 48.0)
	layer.add_child(label)
	add_child(layer)
	load_save()
	_refresh()


## HUD text that stays readable on any background: light letters, dark outline.
static func style_label(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("#fff4dc"))
	l.add_theme_color_override("font_outline_color", Color("#1a1420"))
	l.add_theme_constant_override("outline_size", 7)


func _make_box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	add_child(mesh)
	return mesh


## Where the hazard is after t seconds: it slides back and forth between the two x limits.
static func hazard_x_at(t: float) -> float:
	var span := HAZARD_X_MAX - HAZARD_X_MIN
	var d := fmod(t * HAZARD_SPEED, span * 2.0)
	return HAZARD_X_MIN + (d if d <= span else span * 2.0 - d)


func hazard_position() -> Vector3:
	return Vector3(hazard_x_at(hazard_time), HAZARD_HEIGHT * 0.5, HAZARD_Z)


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _feet_y() -> float:
	return player.global_position.y - YardPlayer.HEIGHT * 0.5


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("pause"):
		toggle_pause()
	if Input.is_action_just_pressed("retry") and not paused:
		retry()
	if state != State.PLAYING or paused or talking:
		return
	run_time += delta
	hazard_time += delta
	if not has_pickup and _flat_distance(player.global_position, PICKUP_POS) <= PICKUP_RADIUS:
		has_pickup = true
		message = "Key taken. Reach the exit."
		key_taken.emit()
	if _hit_hazard():
		lose()
	elif _flat_distance(player.global_position, EXIT_POS) <= EXIT_RADIUS:
		try_exit()
	_refresh()


func _hit_hazard() -> bool:
	var h := hazard_position()
	var close := absf(player.global_position.x - h.x) < YardPlayer.RADIUS + HAZARD_HALF \
		and absf(player.global_position.z - h.z) < YardPlayer.RADIUS + HAZARD_HALF
	return close and _feet_y() < HAZARD_HEIGHT


## The exit refuses without the key. Returns true only when the run is won.
func try_exit() -> bool:
	if state != State.PLAYING:
		return false
	if not has_pickup:
		message = "The exit is locked. Find the key."
		_refresh()
		return false
	win()
	return true


func win() -> void:
	state = State.WON
	wins += 1
	if best_time < 0.0 or run_time < best_time:
		best_time = run_time
	message = "You won in %.1f s. Press R to play again." % run_time
	player.controls_enabled = false
	save_game()
	_refresh()
	won.emit()


func lose() -> void:
	state = State.LOST
	message = "The hazard got you. Press R to retry."
	player.controls_enabled = false
	_refresh()
	lost.emit()


## Starts the run again: key back, hazard back, player at the start, controls on, unpaused.
func retry() -> void:
	paused = false
	talking = false
	if is_inside_tree():
		get_tree().paused = false
	state = State.PLAYING
	has_pickup = false
	hazard_time = 0.0
	run_time = 0.0
	message = "Take the key, then reach the exit."
	player.controls_enabled = true
	player.global_position = Yard.SPAWN
	player.velocity = Vector3.ZERO
	_refresh()
	run_started.emit()


func toggle_pause() -> void:
	if state != State.PLAYING:
		return
	paused = not paused
	if is_inside_tree():
		get_tree().paused = paused
	message = "Paused. Press P to resume." if paused else "Take the key, then reach the exit."
	_refresh()


# ---- Local save: one small JSON file, with a version number ----

func save_game() -> bool:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"version": SAVE_VERSION, "wins": wins, "best_time": best_time}))
	f.close()
	return true


## Reads the save. A missing, empty or damaged file never crashes: the defaults are used and
## save_was_damaged says so (a missing file is not damage).
func load_save() -> void:
	wins = 0
	best_time = -1.0
	save_was_damaged = false
	if not FileAccess.file_exists(save_path):
		return
	var text := FileAccess.get_file_as_string(save_path)
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		save_was_damaged = true
		return
	var d: Dictionary = json.data
	var w: Variant = d.get("wins")
	var b: Variant = d.get("best_time")
	if d.get("version") != SAVE_VERSION or not (w is float or w is int) or not (b is float or b is int) \
			or w < 0 or (b < 0.0 and b != -1.0):
		save_was_damaged = true
		return
	wins = int(w)
	best_time = float(b)


func _refresh() -> void:
	if hazard_node != null:
		hazard_node.position = hazard_position()
		pickup_node.visible = not has_pickup
		pickup_node.position = PICKUP_POS + Vector3(0.0, 0.5, 0.0)
		(exit_node.material_override as StandardMaterial3D).albedo_color = Color("#3fb860") if has_pickup else Color("#7a7a7a")
	if label != null:
		label.text = "%s   Wins: %d   Best: %s" % [message, wins, ("-" if best_time < 0.0 else "%.1f s" % best_time)]
