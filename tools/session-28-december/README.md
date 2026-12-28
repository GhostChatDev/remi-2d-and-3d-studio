# Helpers of 28 December 2026

Written for one desk: the folder in `S=` at their top is gone, put your own there. None of it belongs into main.

| File | What it does |
|---|---|
| `filmK.gd`, `filmP.gd`, `filmDu.gd` | the test player plays, pictures of chosen steps (`FROM`, `TO`, `EVERY`); drawn only when kept |
| `hearK.gd`, `hear.py` | 20 seconds of a game's sound, measured: clipping, gaps, loudness |
| `load3.gd`, `count3.gd`, `look3.gd` | the start `adventure`: draw calls and triangles, who has them, the same pictures before and after |
| `three_build.cjs`, `see3.cjs`, `entry.cjs` | only the 3D page built in 20 s; seen on desk and phone; the way in from the main page |
| `seeC.cjs` | the page /connect in light, dark and on a phone |
| `thumbs2.cjs` | thumb buttons of all kinds on three phones: over each other, outside |
| `g5.sh`, `g6.sh` | a start made and its tests run |
| `enter.py` | `tools/connect.js` at a real keyboard (Enter, and another key) |
| `crash/` | **Godot 4.7.2 crashes:** `godot --headless -s r2.gd -- loose 25000` (some runs end with signal 11), `typed` and `warm` never did. Untyped sums that several threads run for the first time at the same moment |
| `playtest_*.txt` | whole reports of `test playtest` |

Godot with pictures on a machine without a graphics card: `LP_NATIVE_VECTOR_WIDTH=128 GALLIUM_OVERRIDE_CPU_CAPS=sse4.1`, or it ended with "Illegal instruction" here.
