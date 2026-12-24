# Remi Studio for iPhone and iPad, and a small one for the Mac

A native app like the ones of Ghost Chat: Swift, one web view, and the page of `web/remi` inside. No internet is needed. Id `tech.ghostchat.remi` (the one for the Mac: `tech.ghostchat.remi.mac`, name "Remi Studio Small", so it lies beside the big one of `apps/desktop` with a shelf of its own), iOS 17 and newer, macOS 14 and newer.

**On the Mac:** unpack the zip, open the program Terminal, type `cd ` with a space, pull the folder into the window, press Enter. Then:

```
./install.sh          puts it on the iPhone or iPad that is plugged in
./install.sh mac      builds the small app for this Mac
```
It says in plain words what is missing (Xcode, xcodegen, an Apple account in Xcode, Developer Mode on the device). Several Apple teams on this Mac: it asks which one, or `TEAM=ABCDE12345 ./install.sh`. By hand instead: `xcodegen generate`, open `RemiStudio.xcodeproj`, pick your team under Signing & Capabilities, Run.

| File | What it does |
|---|---|
| `RemiStudio/RemiStudioApp.swift` | the window; sound also with the silent switch |
| `RemiStudio/Studio.swift` | the web view, saving through the share sheet, links outside, little memory |
| `RemiStudio/Pages.swift` | hands the page its files under `remi-studio://localhost/` |
| `RemiStudio/Bridge.js` | runs in the page first: saving in pieces, a second copy of the games in the app's own folder |
| `project.yml` | both apps, for xcodegen |
| `pack.js` (in the repository) | puts the built page beside it and makes the zip |

**Never compiled.** It was written on Linux, without Xcode, a Mac or an iPhone. Each Apple call was read against Apple's documentation, the grammar of the Swift files was checked with a parser, `Bridge.js` and `install.sh` were tried with pretended counterparts (`web/remi/tests/apps.test.js`). Whether it builds, and everything below, shows on the first try:
sound with the silent switch, a controller, turning the device, the keyboard over the box, sharing a file, opening one, coming back after a long time in the background.

For the App Store: a paid Apple developer account, then in Xcode Product, Archive, Distribute.
