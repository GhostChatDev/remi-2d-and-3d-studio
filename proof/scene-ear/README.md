# Remi scene proof

This is a separate experiment, not the finished Remi Studio. It uses Godot 4.7.2 and the repository's own 3D web template. It creates a 2D or 3D scene with one object: choose it, use the arrows, save it locally, and open it again. Its HTML page is connected to the running Godot proof: the page receives `window.__earState` after every action and can call `window.RemiEarCommand(word)` to run any button's action. Embedding this proof inside the main Remi Studio app (`web/remi`) is later work.

Open `project.godot` in Godot or run `godot --path proof/scene-ear`. Web export: create a new empty output folder, then run `godot --headless --path proof/scene-ear --import` and `godot --headless --path proof/scene-ear --export-release Web /absolute/path/to/output/index.html`. Serve that output over HTTP to try it in a browser. The local save is separate for 2D and 3D. Browser storage may be disabled or cleared; a successful save here is not a promise that the browser has finished writing it to disk.

To run the tests, run `proof/run-tests.sh scene-ear` or `godot --headless --path proof/scene-ear -s test_scene_ear.gd`. The test writes in its own temporary `user://` subfolder and deletes those files at the end, so it never touches real saved scenes.

## Browser check (23 December, Chromium in Linux with SwiftShader)

Exported with `tools/web/web_3d.zip` and served over local HTTP. Real mouse clicks on the page's buttons (positions read from Godot after layout): in 2D, choose, Right twice, Down three times gave position (50, 75) and saved; in 3D the same gave (1, 1.5) and saved. After a full browser reload, Open saved brought back (50, 75) in 2D and (1, 1.5) in 3D, with selection cleared and 0 page errors. So proof 1 of REMI-STUDIO-GODOT.md is a **yes on desktop Chromium with software graphics**.

Still not checked: a real phone, Safari, moving the proof into the main Remi page (`web/remi`), or browser storage when the browser clears it. On the page, `window.__earState` holds the latest state and `window.RemiEarCommand(word)` runs a button's action for tests.
