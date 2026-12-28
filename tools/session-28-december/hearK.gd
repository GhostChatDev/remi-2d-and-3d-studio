extends SceneTree
# the bot plays, the sound of it is written down: OUT=x.wav N=900
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"; SndBox.always = true
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	for i in 20: await physics_frame
	g.start(); var B = load("res://tests/bot.gd"); var bot = B.new(g.room) if OS.get_environment("DUEL") == "" else B.new(g.room, 2); g.room.hero.control = bot.think
	var rec := AudioEffectRecord.new(); AudioServer.add_bus_effect(0, rec); rec.set_recording_active(true)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 22000: await process_frame
	rec.set_recording_active(false); rec.get_recording().save_to_wav(OS.get_environment("OUT")); quit()
