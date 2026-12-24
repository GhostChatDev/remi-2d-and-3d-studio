# Remi Studio for Mac, Windows and Linux

One window, and in it the page of `web/remi`, which lies inside the app. No internet is needed or used. `main.js` is all of it.

```
node web/remi/tools/build.js --out <page> --work <folder>          the page first
cd apps/desktop && npm ci --ignore-scripts                         once: the packer
RCODESIGN=<rcodesign> node make.js --page <page> --out <folder>    four zips; one alone: --only mac-arm64
```
Needs node 22, `curl` and `zip`. On a Mac Apple's own `codesign` signs. Elsewhere `rcodesign` does it: `cargo install apple-codesign --version 0.29.0 --locked --no-default-features` (a tool under MPL-2.0; nothing of it is in the app). Electron (MIT) comes from its own releases and is taken only with the sum that stands in `make.js`. A newer Electron: change `VERSION` and `SUMS` there, from `SHASUMS256.txt` of that release. Do it a few times a year: that is where mends of the browser inside come from.

**What the page may do:** nothing on the computer. No Node, closed sandbox, own address `remi://studio/`, every request to the net is stopped, links open in the browser, files go through the system's window for saving.

**Tests** (Linux): `python3 -I test/no_net.py xvfb-run -a -s "-screen 0 1440x900x24" node test/app.cjs "<app>/remi-studio" <pictures>` uses the finished app without any net. `python3 -I test/mac_signature.py "Remi Studio.app"` reckons every sum in the signature of the Mac app again.

**Not proven:** the Mac and Windows apps were built on Linux and never started: there was no Mac and no Windows. A real controller, a real sound card and the system's window for saving were not tried either.

**Linux and the locked room:** Ubuntu 23.10 and newer forbid ordinary programs the user namespaces that the sandbox is made of, and a zip can not carry the right that `chrome-sandbox` needs instead. The app then ends at once. Once in its folder: `sudo chown root chrome-sandbox && sudo chmod 4755 chrome-sandbox`. Never `--no-sandbox`. Tried here as an ordinary user without any user namespaces: it ends as described, and starts after that line. Not tried on a real Ubuntu of that kind.

## All of them at once
`node apps/all.js --out <folder>` builds the page once and makes every file from it: Mac, Windows, Linux, iPhone project, Android. At the end it opens each file and compares the page inside, file by file, by its sum. `--check <folder>` only compares. Nothing goes to a person before that says "One page in all of them".

## Signing
Now: *ad hoc*. An Apple chip starts the app, but the Mac says it does not know who made it, and the person allows it once in the settings. Windows says the same once.

With an Apple developer account, on the Mac: get a certificate "Developer ID Application" (Xcode, Settings, Accounts, Manage Certificates), then
```
codesign --force --deep --options runtime --timestamp --entitlements jit.plist --sign "Developer ID Application: <name>" "Remi Studio.app"
ditto -c -k --keepParent "Remi Studio.app" r.zip && xcrun notarytool submit r.zip --keychain-profile <profile> --wait && xcrun stapler staple "Remi Studio.app"
```
`jit.plist` holds one line that is true: `com.apple.security.cs.allow-jit`. After that it opens with a double click everywhere. Not tried. Windows has its own certificates, for money each year.
