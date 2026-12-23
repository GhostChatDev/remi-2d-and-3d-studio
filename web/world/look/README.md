# The look trial of Remi Studio 3D
Trial code, not a kit: one street corner that shows where the picture goes. The plan is in [../README.md](../README.md).

Copy this folder and `proof/arcade/kit/rig` (as `kit/rig`) into an empty Godot 4.7 project, then `mkdir -p city shots`, `python3 bake.py` (needs numpy and Pillow; paints the surfaces), `godot --headless --import`, and
`godot --rendering-driver opengl3 --resolution 1280x720 -s shot.gd -- city2 1280 - fine street`. The picture is `shots/street.png`.
