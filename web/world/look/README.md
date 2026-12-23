# The look trial of Remi Studio 3D
Trial code, not a kit: one street corner that shows where the picture goes. The plan is in [../README.md](../README.md).

Copy this folder and `proof/arcade/kit/rig` (as `kit/rig`) into an empty Godot 4.7 project (without `.gdignore`). There:
1. `mkdir -p city shots`, `python3 bake.py` (numpy, Pillow): what we paint ourselves, windows, shops, wheels, leaves.
2. `python3 get.py`: photographed surfaces, a sky and street things, about 250 MB. All from polyhaven.com, all CC0 (free for any use, no naming needed). We name them anyway: Poly Haven and its authors.
3. `godot --headless --import`, then `godot --rendering-driver opengl3 --resolution 1600x900 -s shot.gd -- city3 1600 - fine street`: `shots/street.png`. `city2` is the same street without photographs.

Measured on a machine without a graphics card, 1600 x 900: 244,000 triangles, 451 calls to draw, 360 MB of pictures, nothing packed. That is far over the budget in the plan; step 7 there brings it down. Speed on a real graphics card is not measured.
