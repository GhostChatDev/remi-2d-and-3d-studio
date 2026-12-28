# Remi scene proof

This is a separate experiment, not the finished Remi Studio. It uses Godot 4.7.2 and the repository's own 3D web template. It creates a 2D or 3D scene with one object: choose it, use the arrows, save it locally, and open it again. It is not connected to the Remi page yet.

Open `project.godot` in Godot or run `godot --path proof/scene-ear`. Web export: create a new empty output folder, then run `godot --headless --path proof/scene-ear --import` and `godot --headless --path proof/scene-ear --export-release Web /absolute/path/to/output/index.html`. Serve that output over HTTP to try it in a browser. The local save is separate for 2D and 3D. Browser storage may be disabled or cleared; a successful save here is not a promise that the browser has finished writing it to disk.

To run the tests on Linux without touching real saved scenes, make a new empty temporary folder and use its absolute path in `XDG_DATA_HOME`:

```sh
REMI_SCENE_EAR_TEST=isolated XDG_DATA_HOME=/absolute/path/to/empty/test-folder godot --headless --path proof/scene-ear -s test_scene_ear.gd
```

The test writes files in that folder. Do not point it at your normal data folder. Browser persistence, a full browser reload, real phones and the page-to-game bridge still need their own tests.
