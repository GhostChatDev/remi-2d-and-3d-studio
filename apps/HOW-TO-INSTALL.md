# Remi Studio on your devices

Everything works without internet afterwards. Your games stay on the device where you made them. To take one along: **Keep, Save the file**, and on the other device **Keep, Open a file**.

| Device | What you take |
|---|---|
| Mac with an Apple chip (M1 and newer) | `Remi-Studio-Mac-Apple-chip.zip` |
| Mac with an Intel chip | `Remi-Studio-Mac-Intel.zip` |
| Windows | `Remi-Studio-Windows.zip` |
| Linux | `Remi-Studio-Linux.zip` |
| iPhone, iPad | `Remi-Studio-iPhone-project.zip`, or nothing at all (see below) |
| Android phone | `Remi-Studio.apk` |

Which chip has my Mac? Apple menu at the top left, "About This Mac". It needs macOS 13 or newer.

## Mac
1. Double click the zip. Pull **Remi Studio** into the folder Applications.
2. Double click it there. The Mac says it can not check who made it. Click **Done**. (Not "Move to Bin".)
3. Open **System Settings, Privacy & Security**, all the way down. Beside "Remi Studio was blocked" click **Open Anyway**, then your password.
4. From now on it opens with a double click.

The Mac asks because the app is not signed with a paid Apple developer account yet. With one, steps 2 and 3 fall away.

Says it "is damaged"? Then open the program Terminal and type `xattr -dr com.apple.quarantine "/Applications/Remi Studio.app"`, and tell us.

## Windows
1. Right click the zip, **Extract All**. Put the folder where it may stay, for example in Documents.
2. Open the folder and double click **Remi Studio**. (Another file in it alone does not work: they belong together.)
3. Windows says "Windows protected your PC". Click **More info**, then **Run anyway**. Only the first time.
4. For the desktop: right click Remi Studio, Show more options, Send to, Desktop.

## Linux
1. Unpack the zip and start `remi-studio` in the folder.
2. Nothing happens? Newer Ubuntu (23.10 and later) wants one thing done first. Open a terminal in that folder and type:
   `sudo chown root chrome-sandbox && sudo chmod 4755 chrome-sandbox`
   Then start it again. This gives the locked room, in which the page runs, the right it needs. After unpacking a newer one: once more.

## iPhone and iPad, the easy way (no Mac, no account)
This needs Remi Studio on a website.
1. Open the page in Safari. Tap the **Share** button, a square with an arrow. If you see none, tap the three dots first.
2. **Add to Home Screen**, then **Add**.
3. Open Remi from there once while you have internet, and leave him open for a minute. He brings everything along, about 40 MB.

## iPhone and iPad, as an app of its own
You need your Mac with Xcode and xcodegen, and an Apple account.
1. Unpack the zip on the Mac. Plug the iPhone or iPad in, unlock it, tap Trust.
2. Open the program **Terminal**. Type `cd ` (with a space), pull the unpacked folder into the window, press Enter.
3. Type `./install.sh` and press Enter. If something is missing, it says what, and where to click. If your Mac knows two Apple teams (a free one and a paid one), it asks which: take the paid one.
4. The first time on the device: Settings, General, VPN & Device Management, tap your account, **Trust**.

With a free account it works for 7 days, then do step 3 again. With a developer account it lasts a year, and it can go into the App Store. Honest: this app was never compiled, for there was no Mac here. If `install.sh` stops with an error, send us the file `build.log`.

## Android phone
1. On the computer put `Remi-Studio.apk` into Google Drive (drive.google.com, **New, File upload**) or another cloud folder. Mail does not work: the file is too big, and Gmail takes no apps.
2. On the phone open the app **Drive**, the same account, and tap the file. It asks whether this source may install apps: **Settings, Allow**, then go back.
3. **Install**. If Play Protect says it does not know the app: **More details, Install anyway**.
4. Open Remi Studio.

It is signed with a test key, which is good for your own phone. For Google Play it needs a key of your own (`tools/apps/android/make.mjs` says how). With another key the phone wants the old app deleted first: save your games as files before that.

## In the browser of a computer or an Android phone
Open the page, then the menu, **Put Remi on this device**. The browser asks once. If the button is not there, this browser can not do it: take the app above.

## When something is wrong
- The page on your Home Screen does not open any more: open its address with `?fresh` behind it, then start again. Your games stay.
- It is slow: close other programs. Remi needs a computer or phone of the last six years or so.
- No picture on an old computer: get the newest driver of the graphics card.

Remi Studio is made with Godot Engine (MIT), the computer apps also with Electron (MIT). All licences: menu Help in the app, and Credits in the page.
