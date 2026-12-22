extends SceneTree
## Makes the effects, the parts of the layers and the tunes: kit/sound/wav, kit/sound/parts.res, kit/sound/songs. From proof/arcade:
##   godot --headless -s kit/sound/tools/make_sounds.gd -- [names]      no names = everything, about 15 s; "parts" = the parts
## Run "godot --headless --import" after it. levels.json says how much SndBox turns each effect down.


func _initialize() -> void:
	var wanted := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(SndFx.FOLDER)
	var levels := {}
	for id in SndFx.names():
		var s := SndFx.render(id)
		var loud := SndChip.loudness(s, SndFx.RATE)
		levels[id] = snappedf(minf(0.0, linear_to_db(SndFx.ALL[id].loud / loud)), 0.1)
		if wanted.is_empty() or wanted.has(id):
			SndChip.save(SndChip.stream(s, SndFx.RATE), SndFx.path(id))
			print("%-10s %.2f s  peak %.2f  loudness %.3f  played at %.1f dB" % [id, float(s.size()) / SndFx.RATE, SndChip.peak(s), loud, levels[id]])
	var f := FileAccess.open(SndFx.FOLDER + "levels.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(levels, "\t") + "\n")
	if wanted.is_empty() or wanted.has("parts"):
		_parts()
	for file in DirAccess.get_files_at(SndSong.FOLDER):
		if file.get_extension() != "txt":
			continue
		var id := file.get_basename()
		if not (wanted.is_empty() or wanted.has(id)):
			continue
		var song := SndSong.from_file(SndSong.FOLDER + file)
		if not song.problems.is_empty():
			printerr("%s: %s" % [file, "\n  ".join(song.problems)])
			continue
		var start := Time.get_ticks_msec()
		var s := song.render()
		SndChip.save(SndChip.stream(s, SndSong.RATE, 8, true), SndSong.path(id))
		print("song %-10s %.1f s  peak %.2f  made in %d ms" % [id, song.seconds(), SndChip.peak(s), Time.get_ticks_msec() - start])
	quit()


func _parts() -> void:
	var bank := SndBank.new()
	bank.made_from = hash(SndParts.ALL)
	for id: String in SndParts.ALL:
		var brothers: Array[PackedFloat32Array] = []
		for i in SndParts.kin(id):
			brothers.append(SndParts.render(id, i))
		bank.add(id, brothers, SndParts.RATE, SndParts.ALL[id].loud)
	print("parts: %d with their brothers, %s" % [bank.sounds.size(), error_string(ResourceSaver.save(bank, SndParts.FILE, ResourceSaver.FLAG_COMPRESS))])
