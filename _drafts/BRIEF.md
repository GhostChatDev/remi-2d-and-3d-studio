# Brief for every artist (read all of it)

You draw pictures for a private 2D game-making handbook ("2D Game Studio" for Godot). Every picture is drawn with CODE
(HTML canvas, no image files, no downloads, no AI image tools), then rendered to a 1920x1080 PNG.

## The toolkit (folder design/source)
- lib.js: shared helpers (RNG, colours, a pixel buffer `PB` for pixel art with no anti-aliasing, a tiny pixel font,
  HD helpers: paths, cel shading, outlines, grain, text, posterize). READ IT FIRST.
- index.html loads lib.js and then `gNN.js` (genre) or `sNN.js` (style). Each file registers `GENRES['NN'] = { draw(ctx) {...}, posterize?: step }`
  (style files use the same `GENRES` object and key, e.g. `GENRES['05']` inside s05.js).
- render.js: `node render.js g 15 16` renders genres; `node render.js s 01 02` renders styles. It prints PAGEERROR/ERROR lines: fix them.
  Output goes to design/genres or /design/styles. Run it from design/source (needs Node and Playwright with Chromium).
- Good examples to match in quality: g01.js (16-bit pixel), g14.js (HD cartoon), g06.js (neon), g10.js (pixel horror), g13.js (32-bit pixel), g12.js (cut-out vector).
  Look at their PNGs in design/genres (01, 06, 10, 13, 14) before you start.

## Rules
1. **Do NOT edit lib.js, render.js, index.html, or any file that is not yours.** Other artists work in the same folder at the same time.
   If you need a helper, put it inside your own file.
2. **Original only.** Our own characters, names, creatures, places, logos and HUD words. Never a character, level, logo, name,
   UI or look copied from a real game, film or brand. "Inspired by a genre" is fine; "looks like game X" is not.
   No real brands, no real people, no real text from games.
3. **The picture shows the genre (or style) at a glance**, like a real screenshot of a good indie game: the hero, the main action,
   the HUD that genre needs, a readable background. Clear silhouettes, strong contrast for the hero, nothing muddy.
4. **Pixel styles are honest pixel art**: draw into a PB at the base resolution and scale up by an integer (nearest neighbour),
   limited palette, no anti-aliasing, no smooth gradients (use dithering). HD styles use clean shapes and even line widths.
5. HUD text: short, invented, readable. Use the pixel font in pixel styles and `htext` (Inter) in HD styles.
6. PNG size: keep each under about 1.2 MB (use `posterize` for painterly ones).
7. **Check every picture with your own eyes**: after rendering, open the PNG with the Read tool, look at it, and fix anything
   that looks wrong (overlaps, cut-off HUD, unreadable hero, empty areas, broken shapes). Render again. At least one fix pass each.
8. Work in small steps: one picture at a time, write its file in parts if it is long, render it, look, fix, then the next.
9. Do not commit or push anything. Do not touch the git repo except the PNG output folder.

## When you finish
Report: each picture's file name, the style you used, one line of what it shows, and anything you could not get right.
