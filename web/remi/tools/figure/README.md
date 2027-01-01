# A painted figure becomes a hero of the page

How Remi (`heroes/remi.*`) is made from his original: a painted 3D figure with bones that lies in another project of the owner. That project is not public, so this can only be run beside it.

1. `moves.py`: the list of all pictures (times and steps of every move, as the page plays them), and for the moves the original does not have, which of his key poses stand for them. Before it, copy `heroes/remi.*.json` to `$WORK/old/`.
2. `photograph.gd`: lets the original **play** each move with its own code, step by step, with floor, speed and air: he breathes and blinks, hops, leaps, rolls, winds up his blows and follows through, and is thrown on his back. Each picture is taken at three times the size, without his pencil (weapons lie in the hand as their own pictures). It writes where his near hand is and where the page's pencil turns (`shaft`), so that it lies on his own.
3. `dots.py`: one list of colours, his own; each dot is the colour that covers most of its nine points; eyes count more; no lonely dots.
4. `pack.py`: one sheet for each kind of game, the tones of skin, clothes and scarf as numbers, so that the page can dye them.

Run `photograph.gd` with the project of the original: `xvfb-run godot --rendering-driver opengl3 --path <project> -s <this>/photograph.gd -- kind=side-action part=0/4` (parts 0 to 3 side by side), `WORK` set for all three steps, `FIGURE` for `pack.py`.
