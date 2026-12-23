extends RefCounted
## Is everything here to make a game? For tools/studio.gd:
##   godot --headless -s tools/studio.gd -- ready      each program and part: is it there, what is it for, how does one get it
## It installs nothing. What is needed: the right Godot, a picture that can really be drawn, Node for the tools of an AI app.
## The rest is good to have. Exit code: 0 all that is needed is there, 1 something needed is missing.

const GODOT: Array[int] = [4, 7]                 # the version this studio was made and tested with
const NODE: int = 18                             # the oldest that the tools run with
const PATIENCE: int = 40 * 1000                  # ms one program may take to answer
const FOR: Dictionary[String, String] = {"windows_release": "Windows", "macos": "macOS", "linux_release": "Linux", "web_": "the web", "android_release": "Android", "ios": "iPhone"}
const DRAW: String = """extends SceneTree
var n: int = 0
func _initialize() -> void:
	RenderingServer.set_default_clear_color(Color(0.2, 0.6, 0.4))
func _process(_delta: float) -> bool:
	n += 1
	if n < 4:
		return false
	var seen := root.get_texture().get_image().get_pixel(8, 8)
	print("DRAWN BY ", RenderingServer.get_video_adapter_name() if absf(seen.g - 0.6) < 0.1 else "")
	return true
"""


func run() -> int:
	var found := look()
	var missing := 0
	var later := 0
	for line in told(found):
		print("%s %s" % [line[0].rpad(8), line[1]])
		missing += int(line[0] == "MISSING")
		later += int(line[0] == "not here")
	print("READY: %s%s" % ["yes" if missing == 0 else "NO, %d needed %s missing" % [missing, "thing is" if missing == 1 else "things are"], ". Good to have, but not here: %d" % later if later > 0 else ". Everything is here"])
	return mini(missing, 1)


## What is there: {godot, program, drawn, by, screen, node, python, parts, ffmpeg, folder, templates}; "" or [] is not there.
func look() -> Dictionary:
	var v := Engine.get_version_info()
	var out := {"godot": [v.major, v.minor, v.patch, v.status], "program": OS.get_executable_path(), "system": OS.get_name()}
	out.merge(_draws())
	out["node"] = _ask(_where(["node"]), ["--version"]).strip_edges().trim_prefix("v")
	out["python"] = ""
	out["parts"] = []
	for name: String in ["python3", "python", "py"]:
		var said := _ask(_where([name]), ["-c", "import sys\nprint('PY', sys.version.split()[0])\nfor n in ('PIL', 'numpy'):\n    try: print(n, __import__(n).__version__)\n    except Exception: pass"])
		if said.begins_with("PY 3"):
			var lines := said.strip_edges().split("\n")
			out["python"] = lines[0].get_slice(" ", 1).strip_edges()
			out["parts"] = Array(lines.slice(1)).map(func(l: String) -> String: return l.get_slice(" ", 0))
			break
	out["ffmpeg"] = _where([OS.get_environment("FFMPEG"), "ffmpeg"])
	var number := "%d.%d%s.%s" % [v.major, v.minor, ".%d" % v.patch if v.patch > 0 else "", v.status]
	out["folder"] = OS.get_data_dir().path_join("godot" if OS.get_name() in ["Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"] else "Godot").path_join("export_templates").path_join(number)
	out["templates"] = Array(DirAccess.get_files_at(out.folder)) if DirAccess.dir_exists_absolute(out.folder) else []
	return out


## [[ok | MISSING | not here, words]]: MISSING is needed, "not here" is good to have and says what does not work without it.
static func told(f: Dictionary) -> Array:
	var out := []
	var number := "%d.%d.%d" % [f.godot[0], f.godot[1], f.godot[2]]
	if f.godot[0] == GODOT[0] and f.godot[1] == GODOT[1]:
		out.append(["ok", "Godot %s: %s" % [number, f.program]])
	elif f.godot[0] == GODOT[0] and f.godot[1] > GODOT[1]:
		out.append(["ok", "Godot %s, newer than the %d.%d all this was tested with: run `check` once and look what is red" % [number, GODOT[0], GODOT[1]]])
	else:
		out.append(["MISSING", "Godot %d.%d. This is %s, too old for the kits. Get it: godotengine.org/download" % [GODOT[0], GODOT[1], number]])
	if f.drawn:
		var slow: bool = f.by.to_lower().contains("llvmpipe") or f.by.to_lower().contains("swiftshader")
		out.append(["ok", "Pictures can be drawn%s: %s" % [" without a screen (xvfb-run)" if not f.screen else "", f.by + (". That is the processor, no graphics card: films and large 3D scenes take long" if slow else "")]])
	elif f.system == "Linux" and not f.screen and not f.xvfb:
		out.append(["MISSING", "Pictures: there is no screen here and no xvfb-run. Without it nobody can look at the game or film a move. Get it: apt install xvfb"])
	else:
		out.append(["MISSING", "Pictures: Godot started but drew nothing. Without them nobody can look at the game. Is there a driver for OpenGL 3.3? (Linux without a graphics card: apt install libgl1-mesa-dri)"])
	if f.node != "" and int(f.node) >= NODE:
		out.append(["ok", "Node %s: the Godot tools for AI apps (tools/godot)" % f.node])
	else:
		out.append(["MISSING", "Node %d or newer%s. Without it an AI app has no Godot tools: it can not play, press and look by itself. Get it: nodejs.org" % [NODE, ", this is %s" % f.node if f.node != "" else ""]])
	var gone: Array = ["PIL", "numpy"].filter(func(n: String) -> bool: return not n in f.parts).map(func(n: String) -> String: return "Pillow" if n == "PIL" else n)
	if f.python != "" and gone.is_empty():
		out.append(["ok", "Python %s with Pillow and numpy: a hero made from a picture (chapter 43)" % f.python])
	else:
		out.append(["not here", "%s: no hero can be cut out of a picture (chapter 43). All else works. Get it: %s" % ["Python 3" if f.python == "" else "%s for Python %s" % [" and ".join(gone), f.python], "python.org, then python3 -m pip install Pillow numpy" if f.python == "" else "python3 -m pip install " + " ".join(gone)]])
	if f.ffmpeg != "":
		out.append(["ok", "ffmpeg: films as mp4"])
	else:
		out.append(["not here", "ffmpeg: no mp4 of the game and no clip of a move; the pictures of films work. Get it: ffmpeg.org, or apt install ffmpeg"])
	var ends: Array = FOR.keys().filter(func(k: String) -> bool: return f.templates.any(func(t: String) -> bool: return t.begins_with(k)))
	var not_there: Array = FOR.keys().filter(func(k: String) -> bool: return not k in ends)
	var names := func(keys: Array) -> String: return ", ".join(keys.map(func(k: String) -> String: return FOR[k]))
	if not ends.is_empty():
		out.append(["ok", "Export templates: a game for %s can be made%s" % [names.call(ends), ", not yet for %s" % names.call(not_there) if not not_there.is_empty() else ""]])
	else:
		out.append(["not here", "Export templates: no program and no web page can be made to give away, only play here. Get them: Godot editor > Editor > Manage Export Templates; they belong in %s" % f.folder])
	return out


## Starts Godot as the tools do and looks whether the colour of an empty scene arrives.
func _draws() -> Dictionary:
	var box := DirAccess.create_temp("ready")
	var here := box.get_current_dir()
	for file: Array in [["project.godot", "config_version=5\n\n[rendering]\n\nrenderer/rendering_method=\"gl_compatibility\"\n"], ["draw.gd", DRAW]]:
		var out := FileAccess.open(here.path_join(file[0]), FileAccess.WRITE)
		out.store_string(file[1])
		out.close()
	var args := ["--path", here, "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--resolution", "64x64", "-s", "res://draw.gd"]
	var screen := OS.get_name() != "Linux" or OS.get_environment("DISPLAY") + OS.get_environment("WAYLAND_DISPLAY") != ""
	var xvfb := _where(["xvfb-run"]) if not screen else ""
	var said := _ask(OS.get_executable_path(), args) if screen else _ask(xvfb, ["-a", OS.get_executable_path()] + args)
	var hit := RegEx.create_from_string("DRAWN BY (.+)").search(said)
	return {"drawn": hit != null, "by": hit.get_string(1).strip_edges() if hit != null else "", "screen": screen, "xvfb": xvfb}


## The whole path of the first of these programs that is there, or "".
func _where(names: Array) -> String:
	var windows := OS.get_name() == "Windows"
	for name: String in names:
		if name.is_absolute_path() and FileAccess.file_exists(name):
			return name
		for folder in OS.get_environment("PATH").split(";" if windows else ":", false):
			for end: String in [".exe", ".cmd", ".bat"] if windows else [""]:
				if name != "" and FileAccess.file_exists(folder.path_join(name + end)):
					return folder.path_join(name + end)
	return ""


## What a program prints, "" when it is not there, fails or takes too long.
func _ask(program: String, args: Array) -> String:
	if program == "":
		return ""
	var job := OS.execute_with_pipe(program, args, false)
	if job.is_empty():
		return ""
	var said := PackedByteArray()
	var from := Time.get_ticks_msec()
	while true:
		var going := OS.is_process_running(job.pid)
		said.append_array((job.stdio as FileAccess).get_buffer(65536))
		(job.stderr as FileAccess).get_buffer(65536)
		if not going:
			break
		if Time.get_ticks_msec() - from > PATIENCE:
			OS.kill(job.pid)
			return ""
		OS.delay_msec(20)
	return said.get_string_from_utf8() if OS.get_process_exit_code(job.pid) == 0 else ""
