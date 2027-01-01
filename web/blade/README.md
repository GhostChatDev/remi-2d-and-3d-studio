# Ice Blade: a blade action game in the browser

A small side-view action game in plain HTML and JavaScript. No Godot, no build step, no library. You run, jump, dash and cut through a frozen canal city at night and fight the Lock Heron, a clockwork bird that keeps the city's gates. Below the game is a panel that changes it: element, time, weather, speed, jump, health, foes and the order of the rooms.

<img src="cut.webp" width="640" alt="The hero cuts with a blade of ice in a snowy city at night">

It is not part of the live Remi Game Studio site. A ZIP of the studio ("Download ZIP") leaves out `hero.webp` and the picture above, to stay small: get it with `git clone`.

## Open it

The page loads files, so it needs a web server. Opening `index.html` from the disk does not work. In the studio's folder:

```
python3 -m http.server 8000 --directory web/blade
```

Then open `http://localhost:8000` in a browser. Any other small web server does too.

The lettering comes from Google Fonts. Without a line to it, the browser uses its own.

## Controls

| Do | Keys | Gamepad | Touch |
|---|---|---|---|
| Run | A, D or arrows | left stick, cross | the two arrows |
| Jump, kick off a wall | Space or Z | A | Jump |
| Blade: three cuts. Hold and let go: great cut | J or X | X | Blade |
| Cut upwards | W or up, with blade | up, with X | Up, with Blade |
| Dash; low over water it freezes a bridge | L, C or Shift | B, RB, RT | Dash |
| Needle of the element | K or V | Y | Shot |
| Pause | Esc or P | Start | the pause button |

## Change it

| File | What is in it |
|---|---|
| `engine.js` | the rules: rooms, foes, the boss, every cut as numbers (`CUTS`), elements, the check of a loaded game (`clean`). No drawing, so tests run it without a screen |
| `art.js` | everything you see, drawn by code, except the hero |
| `sound.js` | sounds and music, made by code |
| `page.js`, `index.html` | the clock, keys, touch, gamepad, the panel |
| `hero.json`, `hero.webp` | the hero |

A room is a few lines in `build()`: ground, boards, foes, lamps. A new room needs an entry in `ROOMS` too.

The bot and the rules are tested with node (no screen, about 10 seconds):

```
node --test web/blade/tests/*.test.js
```

To look at it in a real browser, on a desktop and on a phone's size (needs Playwright with Chromium):

```
node web/blade/tools/phone.cjs /tmp/pictures
```

## Another hero

The hero is a pack of two files. Put another `hero.webp` and `hero.json` here and the page shows that hero, with its name. No code changes.

`hero.json` holds `name`, `height` (sole to crown, in pixels of the sheet) and `clips`. A clip is a list of pictures: `x, y, w, h` in `hero.webp`; `ox, oy` the point between the feet; `hand` where the blade starts, counted from that point; `dir` which way the weapon points (not used yet). The hero looks to the right. The blade is not in the pictures: the game draws it.

Clips: `idle run jump apex fall land dash wall slash1 slash2 slash3 air up great shoot hurt ko win`.

### Bake one from the studio's painted figures

`tools/bake.gd` puts a figure of `proof/arcade/kit/paint` into every pose, and `tools/pack.py` makes the two files. It needs Godot 4.7, Python with Pillow and numpy, and a screen (on a server: put `xvfb-run -a` before `godot`). From the studio's folder:

```
mkdir -p /tmp/bake/kit
cp -r proof/arcade/kit/paint proof/arcade/kit/action proof/arcade/kit/test /tmp/bake/kit/
printf '[rendering]\nrenderer/rendering_method="gl_compatibility"\nanti_aliasing/quality/msaa_3d=2\n' > /tmp/bake/project.godot
godot --headless --path /tmp/bake --import
godot --path /tmp/bake --rendering-driver opengl3 -s "$PWD/web/blade/tools/bake.gd" -- figure=res://kit/paint/cast/kesra out=/tmp/bake/frames
python3 web/blade/tools/pack.py /tmp/bake/frames web/blade --name Kesra --sheet /tmp/bake/sheet.png
```

Look at `sheet.png` and `sheet-shape.png` (black shapes) before you keep it. `only=idle,run` bakes some clips again.

The sheet here was baked with two changes in the copy, so that less of the black outline shows through where cloth folds. They are not in the kit:

```
sed -i 's/unshaded, cull_back,/unshaded, cull_disabled,/' /tmp/bake/kit/paint/pnt_skin.gdshader
sed -i 's/VERTEX += normalize(VERTEX - eye) \* UV2.x/VERTEX += normalize(VERTEX - eye) * 0.014 + normalize(VERTEX - eye) * UV2.x/' /tmp/bake/kit/paint/pnt_line.gdshader
```

Your own figure: make it with `tools/pictures/pnt_make.py` and give its folder as `figure=`. Its own weapon is hidden. The poses are those of the kit's long-blade hero, so a very different body may need its own.

## Not proven

- No real phone: the touch buttons were tried in a desktop browser that acts like one.
- Nobody has heard the sounds or the music.
- No person has played it with this hero. A bot finishes every room and the whole game; that does not say it feels good.
- No real gamepad.
