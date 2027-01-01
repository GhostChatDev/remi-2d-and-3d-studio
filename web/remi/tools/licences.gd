extends SceneTree
## Who made what, as the licences ask for: the engine tells its own and those of everything inside it. Called by build.js:
##   godot --headless -s <this file> -- out=<licences.txt>


func _initialize() -> void:
	var out := PackedStringArray(["Made in Remi Game Studio. Remi the frog, the heroes, the places and the tunes are our own work.", "",
		"MADE WITH GODOT ENGINE", "Remi Game Studio is not made or approved by the Godot project. The engine stands under this licence:", "", Engine.get_license_text(), "",
		"INSIDE THE ENGINE is work of others:", ""])
	for part: Dictionary in Engine.get_copyright_info():
		for piece: Dictionary in part.parts:
			out.append("%s: %s. Licence: %s" % [part.name, "; ".join(PackedStringArray(piece.copyright)), piece.license])
	out.append("\nTHE TEXTS OF THESE LICENCES\n")
	var texts := Engine.get_license_info()
	for name: String in texts:
		out.append("--- %s ---\n%s\n" % [name, texts[name]])
	FileAccess.open(OS.get_cmdline_user_args()[0].trim_prefix("out="), FileAccess.WRITE).store_string("\n".join(out))
	quit()
