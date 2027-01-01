# The big workshop: Godot's own editor behind Remi Game Studio

Door 3 of [REMI-STUDIO-GODOT.md](../../REMI-STUDIO-GODOT.md). Keep, "Open in the big workshop": a tab of its own with the whole game in it. Saved there, it stays in that browser; "Take it home" gives the folder as a zip.

```
node tools/setup.mjs editor                                   Godot 4.7.2 for the browser, 54 MB, checked against Godot's own sum
node web/editor/tools/build.js --out web/remi/build           lays it into a built Remi Game Studio, in editor/
node web/editor/tests/browser.cjs web/remi/build shots game.zip
```

- **Off by default.** Without the second command Remi has no such button. Before it goes live, the owner asks the Godot Foundation whether serving its editor under its own name is fine (REMI-STUDIO-GODOT.md, "Name and licence").
- **Two headers** for `/editor/(.*)` and only there: `Cross-Origin-Opener-Policy: same-origin`, `Cross-Origin-Embedder-Policy: require-corp`. Without them it says so and does not start. A host that can not send them (an artifact, GitHub Pages) can not serve it.
- Not a letter of the editor is changed. `page/editor.js` starts it, `page/files.js` reads its folders out of the browser's store, also after the editor fell over.
- **What it can not do:** make downloads for other systems, C#, add-ons in machine code, its debugger. Making a change there does not change the simple game in Remi: the way goes in one direction.
- It is heavy: about 1.2 GB of memory with a small game open (measured in Chromium), where all of Remi's page takes under 0.6. With less than 8 GB it says so first. For phones Remi says kindly that it needs a computer.
- Looked at: Chromium. Not checked: Firefox, Safari, Windows and Mac machines, a file of 54 MB on Vercel.
