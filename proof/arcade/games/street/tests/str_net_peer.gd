extends SceneTree
## The second program of test_street_online.gd: joins, plays two matches, and hangs up in the middle of the third.
##   godot --headless -s games/street/tests/str_net_peer.gd -- join=127.0.0.1:PORT name=BEA <file> <ms per step>

const Hand := preload("res://games/street/tests/str_net_hand.gd")


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	StrSave.place = "user://street_test_peer.json"
	_play(words[2], int(words[3].to_float() * 1000.0))


func _play(file: String, step_us: int) -> void:
	var main: StrMain = load("res://games/street/main.tscn").instantiate()   # it reads join= and name= itself
	root.add_child(main)
	while main.game == null or main.game.top() == null:
		await process_frame
	var hand := Hand.new(main.game, 2, 2)
	var began := Time.get_ticks_msec()
	var next := Time.get_ticks_usec()
	var third := 0
	while Time.get_ticks_msec() - began < 50000:
		await physics_frame
		next = maxi(next + step_us, Time.get_ticks_usec() - step_us * 4)
		OS.delay_usec(maxi(0, next - Time.get_ticks_usec()))
		hand.one()
		if hand.gone != "":
			break
		if hand.seen.size() == 2 and main.game.top() is StrFight:
			third += 1
			if third > 150:
				break
	hand.let_go()
	if hand.session != null and hand.gone == "":
		StrOnline.leave(main.game, hand.session)
	var out := FileAccess.open(file, FileAccess.WRITE)
	out.store_string(JSON.stringify({"seen": hand.seen, "gone": hand.gone, "choice": hand.choice, "ping": hand.most_ping}))
	out.close()
	quit()
