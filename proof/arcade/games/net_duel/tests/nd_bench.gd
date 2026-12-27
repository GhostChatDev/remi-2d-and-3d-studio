class_name NdBench
extends TestKit
## Plays the game through real keys: presses for menus, held keys for the hands of a bot.

var game: NdGame


func open_game() -> void:
	var me: String = (get_script() as Script).resource_path.get_file().get_basename()      # files of its own for each test: they run side by side
	NdSave.path = "user://%s.cfg" % me
	NetReplay.last = "user://%s.rep" % me
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NdSave.path))
	NdSave.tour_steps = 0
	NdSave.haul_steps = 0
	NdSave.name = "Tester"
	seed(4)
	game = (load("res://games/net_duel/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	await steps(5)


func close_game() -> void:
	SndBox.stop_music(0.0)
	game.free()
	await steps(3)


func steps(n: int) -> void:
	await frames(n)
	await process_frame


func send_key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func key(code: Key) -> void:
	send_key(code, true)
	await steps(2)
	send_key(code, false)
	await steps(2)


## Goes down the page with the arrow key until the focus is on a button with these words, then presses Enter.
func press(words: String) -> bool:
	for i in 30:
		var on := root.gui_get_focus_owner() as Button
		if on != null and on.text.contains(words):
			await key(KEY_ENTER)
			return true
		await key(KEY_DOWN)
	return false


## Hands of a computer player on the real keys of player 1, until the match has an end.
func play_match(cpu: FightCpu, most: int = 9000) -> void:
	var held: int = 0
	for i in most:
		var bits: int = cpu.think(game.bout.sim, 0) if game.bout.ended == "" else 0
		for k in 10:
			if (bits ^ held) >> k & 1:
				send_key(NdPad.KEYS[0][k], bits >> k & 1)
		held = bits
		await physics_frame
		if game.showed_end or game.mode != NdGame.Mode.FIGHT:
			break
	for k in 10:
		send_key(NdPad.KEYS[0][k], false)
	await steps(3)
