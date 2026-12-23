---
name: ship-it
description: Gets a game ready to give away or sell, with exports, a web page that was really played, credits, licences and store pictures. Use when they say "export", "put it on itch.io", "Steam page", "let my friends play it".
---
# Give the game to people

Files that start on another machine, a web page you played in a browser, and nothing in it that is not yours to give.

Calls are written for a shell in the folder of the game. In an app with tools `node tools/godot/cli.mjs project exports` is the tool `project` with `op=exports`.

## Do this
1. **Ask who gets it:** friends (web, one link), a small shop, or a big store. Start with the web. Uploading, paying, signing and passwords are the person's own hands.
2. **Is it whole?** All must be green, or it does not go out:
```
node tools/godot/cli.mjs studio check
node tools/godot/cli.mjs project broken
node tools/godot/cli.mjs project search text=TODO
```
   Play it from the title to the end once with `game` (`play-and-look`), sound off and pause too.
3. **Name and number.** The line config/version in `project.godot`, higher each time. For the Mac your own name instead of `com.example` in `export_presets.cfg`. Search the name with "game" and in the stores (10 §1).
4. **What is not ours.** Each font, picture, sound and add-on has a line in `CREDITS.md` with its licence (10 §3, 10 §4). In the game a page ABOUT with these lines and `Engine.get_license_text()`.
5. **Export,** each into a folder of its own:
```
node tools/godot/cli.mjs project exports
node tools/godot/cli.mjs project export preset=Web to=build/web/index.html
node tools/godot/cli.mjs project export preset=Windows to=build/windows/<name>.exe
```
   macOS makes a `.zip`, Linux an `.x86_64`. Missing templates: the editor, Manage Export Templates, exactly the version of Godot.
6. **Play the web page, not the project.** In the studio folder, with the folder of the game:
```
node proof/web-play.cjs ../my-game/build/web ../my-game/shots desk wait:1500 shot:start key:Space hold:ArrowRight:900 shot:run sound
```
   Then `phone` instead of `desk`, with `tap:0.9,0.8`. It must end with `NO ERRORS`; open the pictures. 3D without a graphics card: `size:640x360`. Without node: `python3 -m http.server` in `build/web`, and a browser.
7. **Zip each folder,** with a `README.txt`: how to start it, the keys, "not signed, the system will warn", credits. `proof/build-notes.txt` in the studio has the words.
   **For a link,** give the person these ticks: [ ] sign in at itch.io, "Create new project"; [ ] kind of project: HTML; [ ] drop the zip (`index.html` lies at its top); [ ] tick "played in the browser"; [ ] 960 x 540, full screen button on; [ ] Save, "View page", play it once; [ ] only then Public.
8. **The page:** first the picture of the main thing you do, then 3 to 5 others from `game shot`; a film with `node tools/godot/cli.mjs look movie seconds=20 do="<hands>" to=shots/film.mp4`; the text as in 16 §4, only true numbers.
9. **Tell them** what was built, what was played and where, and what nobody tried.

## Good looks like
- A small 2D game: 47 MB of web files, 19 MB as a zip.
- The page starts in a browser, the hero moves, `sound` shows a peak above 0.
- A stranger knows from the first picture what one does in the game.

## Traps
- On a phone our start has no buttons. `studio kit_add touch`, then in `_ready()` of the game `TchPad.begin({"play": {"move": "cross", "buttons": [["A", "JUMP"], ["X", "CUT"]]}, "menu": {"move": "", "buttons": [["A", "YES"]]}})`; `TchPad.use("menu")` changes them. A fighter: `"shape": "square"` with X, Y, A, B as limbs and RT. While `TchPad.on()` hints name the button on the screen, not the key.
- `index.html` opened from the disk stays black. It needs a web address.
- "It exports" is not "it runs": say which file was started, and where.
- Keys and passwords never go into the project. Prices and rules of stores change: look them up on the day.

## Read more
- `handbook read "09 §1"`: the game itself, before any store
- `handbook read "08 §10"`: what each system needs
- `handbook read "16 §1"`: pictures for the store
- `handbook read "10 §4"`: which licences are fine
